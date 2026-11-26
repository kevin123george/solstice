import AVFoundation
import Foundation
import os

/// Thread-safe parameter snapshot shared from MainActor to the real-time audio render thread.
private struct AudioTargets: Sendable {
    var mix: SoundMix = .silent
    var masterVolume: Double = 0.72
    var isMuted: Bool = false
    /// 4-chord ambient progression (4 chords x 4 voices)
    var chord0: (Double, Double, Double, Double) = (146.83, 220.00, 329.63, 349.23)
    var chord1: (Double, Double, Double, Double) = (116.54, 220.00, 293.66, 349.23)
    var chord2: (Double, Double, Double, Double) = (196.00, 233.08, 293.66, 349.23)
    var chord3: (Double, Double, Double, Double) = (110.00, 220.00, 293.66, 329.63)
    /// 8-note pentatonic scale for sparse felt piano notes
    var feltScale: (Double, Double, Double, Double, Double, Double, Double, Double) = (
        293.66, 349.23, 392.00, 440.00, 523.25, 587.33, 659.25, 880.00
    )
    /// 0.0 when inactive, or 0.3...1.0 live breathing swell factor
    var breathModulation: Double = 0.0
    var chimeTriggerCount: UInt64 = 0
}

/// Real-time audio telemetry published back to the UI thread for reactive visuals.
private struct AudioTelemetry: Sendable {
    var rmsLevel: Float = 0
    var bandLevels: (Float, Float, Float, Float, Float, Float, Float) = (0, 0, 0, 0, 0, 0, 0)
}

/// Fast lock-free xorshift64* PRNG for zero-allocation audio synthesis.
private struct FastRNG {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    @inline(__always)
    mutating func nextUniform() -> Double {
        state ^= state >> 12
        state ^= state << 25
        state ^= state >> 27
        let val = state &* 0x2545_F491_4F6C_DD1D
        return Double(Int64(bitPattern: val)) / Double(Int64.max)
    }

    @inline(__always)
    mutating func nextUnit() -> Double {
        (nextUniform() + 1.0) * 0.5
    }

    @inline(__always)
    mutating func nextIndex(upperBound: Int) -> Int {
        Int(nextUnit() * Double(upperBound)) % max(1, upperBound)
    }
}

/// Paul Kellet's stereo-ready pink noise filter.
private struct PinkNoiseFilter {
    private var b0 = 0.0
    private var b1 = 0.0
    private var b2 = 0.0
    private var b3 = 0.0
    private var b4 = 0.0
    private var b5 = 0.0
    private var b6 = 0.0

    @inline(__always)
    mutating func process(_ white: Double) -> Double {
        b0 = 0.99886 * b0 + white * 0.0555179
        b1 = 0.99332 * b1 + white * 0.0750759
        b2 = 0.96900 * b2 + white * 0.1538520
        b3 = 0.86650 * b3 + white * 0.3104856
        b4 = 0.55000 * b4 + white * 0.5329522
        b5 = -0.7616 * b5 - white * 0.0168980
        let out = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362) * 0.11
        b6 = white * 0.115926
        return out
    }
}

/// Resonant 2-pole state-variable filter (lowpass / bandpass / highpass).
private struct SVFilter {
    private var low = 0.0
    private var band = 0.0

    @inline(__always)
    mutating func process(input: Double, cutoffHz: Double, q: Double, sampleRate: Double) -> (lp: Double, bp: Double, hp: Double) {
        let f = min(0.85, 2.0 * sin(.pi * min(cutoffHz, sampleRate * 0.35) / sampleRate))
        let damp = max(0.08, 1.0 / max(0.5, q))
        let hp = input - low - damp * band
        band += f * hp
        low += f * band
        return (low, band, hp)
    }
}

/// Lowpass-damped comb filter for algorithmic hall reverb (pre-allocated buffer, zero RT allocs).
private final class ReverbComb {
    private var buffer: [Double]
    private var idx = 0
    private var filterStore = 0.0

    init(size: Int) {
        self.buffer = Array(repeating: 0.0, count: max(16, size))
    }

    @inline(__always)
    func process(_ input: Double, feedback: Double, damp: Double) -> Double {
        let output = buffer[idx]
        filterStore = output * (1.0 - damp) + filterStore * damp
        buffer[idx] = input + filterStore * feedback
        idx += 1
        if idx >= buffer.count { idx = 0 }
        return output
    }
}

/// Allpass diffuser for smooth studio reverb tail.
private final class ReverbAllpass {
    private var buffer: [Double]
    private var idx = 0

    init(size: Int) {
        self.buffer = Array(repeating: 0.0, count: max(16, size))
    }

    @inline(__always)
    func process(_ input: Double) -> Double {
        let bufOut = buffer[idx]
        let output = -input + bufOut
        buffer[idx] = input + bufOut * 0.5
        idx += 1
        if idx >= buffer.count { idx = 0 }
        return output
    }
}

/// Lush stereo Freeverb-style algorithmic studio hall reverb (zero allocations during rendering).
private final class StereoHallReverb {
    private let combsL: [ReverbComb]
    private let combsR: [ReverbComb]
    private let allpassL: [ReverbAllpass]
    private let allpassR: [ReverbAllpass]

    init(sampleRate: Double) {
        let scale = max(0.5, sampleRate / 44_100.0)
        let spread = 29
        let baseCombs = [1116, 1188, 1277, 1356, 1422, 1491]
        let baseAllpass = [556, 441, 341]

        combsL = baseCombs.map { ReverbComb(size: Int(Double($0) * scale)) }
        combsR = baseCombs.map { ReverbComb(size: Int(Double($0 + spread) * scale)) }
        allpassL = baseAllpass.map { ReverbAllpass(size: Int(Double($0) * scale)) }
        allpassR = baseAllpass.map { ReverbAllpass(size: Int(Double($0 + spread) * scale)) }
    }

    @inline(__always)
    func process(inL: Double, inR: Double) -> (Double, Double) {
        let monoSend = (inL + inR) * 0.5 * 0.22
        let feedback = 0.84
        let damp = 0.36

        var accL = 0.0
        var accR = 0.0
        for i in 0..<combsL.count {
            accL += combsL[i].process(monoSend + inL * 0.05, feedback: feedback, damp: damp)
            accR += combsR[i].process(monoSend + inR * 0.05, feedback: feedback, damp: damp)
        }
        for i in 0..<allpassL.count {
            accL = allpassL[i].process(accL)
            accR = allpassR[i].process(accR)
        }
        return (accL, accR)
    }
}

/// Resonant droplet voice for subtle rain-on-glass texture.
private struct DropletVoice {
    var phase = 0.0
    var freq = 1400.0
    var env = 0.0
    var decay = 0.9985
    var pan = 0.5

    @inline(__always)
    mutating func trigger(freq: Double, pan: Double, sampleRate: Double) {
        self.freq = freq
        self.phase = 0
        self.env = 0.14
        self.decay = exp(-1.0 / (sampleRate * 0.030))
        self.pan = pan
    }

    @inline(__always)
    mutating func step(sampleRate: Double) -> (Double, Double) {
        guard env > 0.0002 else { return (0, 0) }
        phase += 2.0 * .pi * freq / sampleRate
        if phase > 2.0 * .pi { phase -= 2.0 * .pi }
        let s = sin(phase) * env
        env *= decay
        return (s * (1.0 - pan), s * pan)
    }
}

/// Warm muted felt-piano / celesta voice that blooms softly into the stereo reverb.
private struct FeltNoteVoice {
    var active = false
    var freq = 440.0
    var phase1 = 0.0
    var phase2 = 0.0
    var phase3 = 0.0
    var attack = 0.0
    var env = 0.0
    var overtoneEnv = 0.0
    var decay1 = 0.9999
    var decay2 = 0.9995
    var pan = 0.5

    @inline(__always)
    mutating func trigger(freq: Double, velocity: Double, pan: Double, sampleRate: Double) {
        self.active = true
        self.freq = freq
        self.phase1 = 0
        self.phase2 = 0
        self.phase3 = 0
        self.attack = 0
        self.env = 0.24 * velocity
        self.overtoneEnv = 0.09 * velocity
        self.decay1 = exp(-1.0 / (sampleRate * 2.9))
        self.decay2 = exp(-1.0 / (sampleRate * 0.65))
        self.pan = pan
    }

    @inline(__always)
    mutating func step(sampleRate: Double) -> (Double, Double) {
        guard active else { return (0, 0) }
        attack = min(1.0, attack + 1.0 / (sampleRate * 0.032))
        let twoPi = 2.0 * Double.pi
        phase1 += twoPi * freq / sampleRate
        phase2 += twoPi * (freq * 2.0) / sampleRate
        phase3 += twoPi * (freq * 3.0) / sampleRate
        if phase1 > twoPi { phase1 -= twoPi }
        if phase2 > twoPi { phase2 -= twoPi }
        if phase3 > twoPi { phase3 -= twoPi }

        // Soft felt hammer warmth: fundamental + fast-damped 2nd & subtle 3rd harmonic
        let sample = (sin(phase1) * env + sin(phase2) * overtoneEnv + sin(phase3) * overtoneEnv * 0.22) * attack
        env *= decay1
        overtoneEnv *= decay2

        if env < 0.00015 {
            active = false
        }
        return (sample * (1.0 - pan), sample * pan)
    }
}

/// Resonant Tibetan singing bowl / warm bell chime synthesizer.
private struct ChimeSynth {
    private var active = false
    private var env1 = 0.0
    private var env2 = 0.0
    private var env3 = 0.0
    private var p1 = 0.0
    private var p2 = 0.0
    private var p3 = 0.0
    private var p1b = 0.0
    private var attack = 0.0

    mutating func trigger() {
        active = true
        env1 = 0.34
        env2 = 0.16
        env3 = 0.08
        attack = 0.0
        p1 = 0; p1b = 0; p2 = 0; p3 = 0
    }

    @inline(__always)
    mutating func step(sampleRate: Double) -> (Double, Double) {
        guard active else { return (0, 0) }
        attack = min(1.0, attack + 1.0 / (sampleRate * 0.025))

        let d1 = 2.0 * .pi * 396.0 / sampleRate
        let d1b = 2.0 * .pi * 397.4 / sampleRate
        let d2 = 2.0 * .pi * (396.0 * 2.0) / sampleRate
        let d3 = 2.0 * .pi * (396.0 * 2.996) / sampleRate

        p1 += d1; p1b += d1b; p2 += d2; p3 += d3
        if p1 > 2.0 * .pi { p1 -= 2.0 * .pi }
        if p1b > 2.0 * .pi { p1b -= 2.0 * .pi }
        if p2 > 2.0 * .pi { p2 -= 2.0 * .pi }
        if p3 > 2.0 * .pi { p3 -= 2.0 * .pi }

        let l = (sin(p1) * env1 + sin(p2) * env2 + sin(p3) * env3) * attack
        let r = (sin(p1b) * env1 + sin(p2 + 0.4) * env2 + sin(p3 + 0.8) * env3) * attack

        env1 *= exp(-1.0 / (sampleRate * 4.2))
        env2 *= exp(-1.0 / (sampleRate * 2.4))
        env3 *= exp(-1.0 / (sampleRate * 1.2))

        if env1 < 0.0001 {
            active = false
        }
        return (l, r)
    }
}

/// Complete mutable DSP state owned exclusively by the real-time audio render thread.
private final class DSPState: @unchecked Sendable {
    var rngL = FastRNG(seed: 0x1234_5678_9ABC_DEF0)
    var rngR = FastRNG(seed: 0x0FED_CBA9_8765_4321)

    var pinkL = PinkNoiseFilter()
    var pinkR = PinkNoiseFilter()

    // Filters
    var rainLpL = SVFilter()
    var rainLpR = SVFilter()
    var windBpL = SVFilter()
    var windBpR = SVFilter()
    var oceanLpL = SVFilter()
    var oceanLpR = SVFilter()
    var fireLpL = SVFilter()
    var fireLpR = SVFilter()
    var crackleHpL = SVFilter()
    var crackleHpR = SVFilter()
    var padLpL = SVFilter()
    var padLpR = SVFilter()

    // Studio stereo hall reverb
    var reverb: StereoHallReverb

    // Smoothed parameters
    var curRain = 0.0
    var curWind = 0.0
    var curOcean = 0.0
    var curFire = 0.0
    var curPad = 0.0
    var curFelt = 0.0
    var curPulse = 0.0
    var curMaster = 0.0
    var curBreath = 0.0

    var curFreqs: (Double, Double, Double, Double) = (146.83, 220.00, 329.63, 349.23)

    // Oscillator phases & evolving chord clock
    var padPhaseL: (Double, Double, Double, Double) = (0, 0.7, 1.4, 2.1)
    var padPhaseR: (Double, Double, Double, Double) = (0.3, 1.1, 1.8, 2.5)
    var lfoTime = 0.0
    var chordClock = 0.0
    var activeChordIndex = 0
    var pulseCarrierPhase = 0.0
    var pulseModPhase = 0.0

    // Stochastic droplet, felt piano & ember states
    var drop1 = DropletVoice()
    var drop2 = DropletVoice()
    var drop3 = DropletVoice()
    var felt1 = FeltNoteVoice()
    var felt2 = FeltNoteVoice()
    var felt3 = FeltNoteVoice()
    var felt4 = FeltNoteVoice()
    var feltCooldown = 1.4
    var emberBurstL = 0.0
    var emberBurstR = 0.0

    // Chime
    var lastChimeCount: UInt64 = 0
    var chime = ChimeSynth()

    init(sampleRate: Double) {
        self.reverb = StereoHallReverb(sampleRate: sampleRate)
    }

    @inline(__always)
    private func scaleNote(from scale: (Double, Double, Double, Double, Double, Double, Double, Double), index: Int) -> Double {
        switch index & 7 {
        case 0: scale.0
        case 1: scale.1
        case 2: scale.2
        case 3: scale.3
        case 4: scale.4
        case 5: scale.5
        case 6: scale.6
        default: scale.7
        }
    }

    @inline(__always)
    func renderStereo(
        frameCount: Int,
        leftPtr: UnsafeMutablePointer<Float>,
        rightPtr: UnsafeMutablePointer<Float>,
        sampleRate: Double,
        targets: AudioTargets
    ) -> AudioTelemetry {
        let smoothCoeff = 1.0 - exp(-1.0 / (sampleRate * 0.08))
        let freqSmooth = 1.0 - exp(-1.0 / (sampleRate * 1.45)) // Silky slow harmonic chord glide
        let breathSmooth = 1.0 - exp(-1.0 / (sampleRate * 0.18))
        let targetMaster = targets.isMuted ? 0.0 : targets.masterVolume
        let invSampleRate = 1.0 / sampleRate

        if targets.chimeTriggerCount != lastChimeCount {
            lastChimeCount = targets.chimeTriggerCount
            chime.trigger()
        }

        // Advance evolving 4-chord progression every 18 seconds
        chordClock += Double(frameCount) * invSampleRate
        if chordClock >= 18.0 {
            chordClock -= 18.0
            activeChordIndex = (activeChordIndex + 1) % 4
        }

        let targetChord: (Double, Double, Double, Double) = switch activeChordIndex {
        case 0: targets.chord0
        case 1: targets.chord1
        case 2: targets.chord2
        default: targets.chord3
        }

        let twoPi = 2.0 * Double.pi
        var sumSq = 0.0
        var bRain = 0.0
        var bWind = 0.0
        var bOcean = 0.0
        var bFire = 0.0
        var bPad = 0.0
        var bFelt = 0.0
        var bPulse = 0.0

        for i in 0..<frameCount {
            curRain += (targets.mix.rain - curRain) * smoothCoeff
            curWind += (targets.mix.wind - curWind) * smoothCoeff
            curOcean += (targets.mix.ocean - curOcean) * smoothCoeff
            curFire += (targets.mix.fire - curFire) * smoothCoeff
            curPad += (targets.mix.pad - curPad) * smoothCoeff
            curFelt += (targets.mix.felt - curFelt) * smoothCoeff
            curPulse += (targets.mix.pulse - curPulse) * smoothCoeff
            curMaster += (targetMaster - curMaster) * smoothCoeff
            curBreath += (targets.breathModulation - curBreath) * breathSmooth

            curFreqs.0 += (targetChord.0 - curFreqs.0) * freqSmooth
            curFreqs.1 += (targetChord.1 - curFreqs.1) * freqSmooth
            curFreqs.2 += (targetChord.2 - curFreqs.2) * freqSmooth
            curFreqs.3 += (targetChord.3 - curFreqs.3) * freqSmooth

            lfoTime += invSampleRate

            let wL = rngL.nextUniform()
            let wR = rngR.nextUniform()
            let pL = pinkL.process(wL)
            let pR = pinkR.process(wR)

            var dryL = 0.0
            var dryR = 0.0
            var revSendL = 0.0
            var revSendR = 0.0

            // 1. RAIN: gentle filtered stereo pink noise + reverberant glass droplets
            if curRain > 0.0005 {
                let rL = rainLpL.process(input: pL * 0.72 + wL * 0.08, cutoffHz: 3300, q: 0.7, sampleRate: sampleRate).lp
                let rR = rainLpR.process(input: pR * 0.72 + wR * 0.08, cutoffHz: 3450, q: 0.7, sampleRate: sampleRate).lp

                let prob = 0.00018 * (0.4 + curRain)
                if rngL.nextUnit() < prob {
                    let f = 920.0 + rngR.nextUnit() * 1650.0
                    let pan = 0.15 + rngL.nextUnit() * 0.7
                    if drop1.env < 0.001 {
                        drop1.trigger(freq: f, pan: pan, sampleRate: sampleRate)
                    } else if drop2.env < 0.001 {
                        drop2.trigger(freq: f, pan: pan, sampleRate: sampleRate)
                    } else if drop3.env < 0.001 {
                        drop3.trigger(freq: f, pan: pan, sampleRate: sampleRate)
                    }
                }
                let d1 = drop1.step(sampleRate: sampleRate)
                let d2 = drop2.step(sampleRate: sampleRate)
                let d3 = drop3.step(sampleRate: sampleRate)
                let dropsL = (d1.0 + d2.0 + d3.0) * 0.42
                let dropsR = (d1.1 + d2.1 + d3.1) * 0.42

                let gain = curRain * 0.54
                let sL = (rL + dropsL) * gain
                let sR = (rR + dropsR) * gain
                dryL += sL
                dryR += sR
                revSendL += dropsL * gain * 0.75
                revSendR += dropsR * gain * 0.75
                bRain += abs(sL) + abs(sR)
            }

            // 2. WIND: slowly drifting stereo resonant bandpass gusts
            if curWind > 0.0005 {
                let gustL = 0.5 + 0.5 * sin(lfoTime * 0.21 + 0.3 * sin(lfoTime * 0.07))
                let gustR = 0.5 + 0.5 * sin(lfoTime * 0.19 + 1.2 + 0.3 * sin(lfoTime * 0.06))
                let cutL = 230.0 + gustL * 420.0
                let cutR = 250.0 + gustR * 440.0
                let wOutL = windBpL.process(input: pL, cutoffHz: cutL, q: 3.4, sampleRate: sampleRate).bp
                let wOutR = windBpR.process(input: pR, cutoffHz: cutR, q: 3.4, sampleRate: sampleRate).bp
                let gain = curWind * 0.52
                let sL = wOutL * (0.45 + 0.55 * gustL) * gain
                let sR = wOutR * (0.45 + 0.55 * gustR) * gain
                dryL += sL
                dryR += sR
                revSendL += sL * 0.25
                revSendR += sR * 0.25
                bWind += abs(sL) + abs(sR)
            }

            // 3. OCEAN: slow rolling tidal swells with foam crest
            if curOcean > 0.0005 {
                let swellA = 0.5 + 0.5 * sin(lfoTime * 0.52)
                let swellB = 0.5 + 0.5 * sin(lfoTime * 0.31 + 2.1)
                let wave = pow(0.65 * swellA + 0.35 * swellB, 1.55)
                let cut = 180.0 + wave * 1250.0
                let oL = oceanLpL.process(input: pL, cutoffHz: cut, q: 0.8, sampleRate: sampleRate).lp
                let oR = oceanLpR.process(input: pR, cutoffHz: cut * 1.04, q: 0.8, sampleRate: sampleRate).lp
                let gain = curOcean * (0.28 + 0.62 * wave) * 0.72
                let sL = oL * gain
                let sR = oR * gain
                dryL += sL
                dryR += sR
                bOcean += abs(sL) + abs(sR)
            }

            // 4. HEARTH: warm low rumble + cedar spark crackles
            if curFire > 0.0005 {
                let rumbleL = fireLpL.process(input: pL, cutoffHz: 145.0, q: 0.85, sampleRate: sampleRate).lp
                let rumbleR = fireLpR.process(input: pR, cutoffHz: 155.0, q: 0.85, sampleRate: sampleRate).lp

                if rngL.nextUnit() < 0.00042 {
                    emberBurstL = 0.45 + rngL.nextUnit() * 0.85
                }
                if rngR.nextUnit() < 0.00042 {
                    emberBurstR = 0.45 + rngR.nextUnit() * 0.85
                }
                emberBurstL *= 0.992
                emberBurstR *= 0.992

                let crackL = crackleHpL.process(input: wL * emberBurstL, cutoffHz: 2400, q: 1.6, sampleRate: sampleRate).hp
                let crackR = crackleHpR.process(input: wR * emberBurstR, cutoffHz: 2600, q: 1.6, sampleRate: sampleRate).hp

                let flicker = 0.82 + 0.18 * sin(lfoTime * 2.9 + sin(lfoTime * 6.3))
                let gain = curFire * 0.68
                let sL = (rumbleL * 1.15 * flicker + crackL * 0.28) * gain
                let sR = (rumbleR * 1.15 * flicker + crackR * 0.28) * gain
                dryL += sL
                dryR += sR
                bFire += abs(sL) + abs(sR)
            }

            // 5. EVOLVING HARMONIC PAD: stereo-detuned 4-voice chord with optional breath-synced filter swell
            if curPad > 0.0005 {
                let f0 = curFreqs.0
                let f1 = curFreqs.1
                let f2 = curFreqs.2
                let f3 = curFreqs.3

                padPhaseL.0 += twoPi * f0 * invSampleRate
                padPhaseL.1 += twoPi * f1 * invSampleRate
                padPhaseL.2 += twoPi * f2 * invSampleRate
                padPhaseL.3 += twoPi * f3 * invSampleRate

                padPhaseR.0 += twoPi * (f0 + 0.35) * invSampleRate
                padPhaseR.1 += twoPi * (f1 - 0.42) * invSampleRate
                padPhaseR.2 += twoPi * (f2 + 0.51) * invSampleRate
                padPhaseR.3 += twoPi * (f3 - 0.38) * invSampleRate

                if padPhaseL.0 > twoPi { padPhaseL.0 -= twoPi }
                if padPhaseL.1 > twoPi { padPhaseL.1 -= twoPi }
                if padPhaseL.2 > twoPi { padPhaseL.2 -= twoPi }
                if padPhaseL.3 > twoPi { padPhaseL.3 -= twoPi }
                if padPhaseR.0 > twoPi { padPhaseR.0 -= twoPi }
                if padPhaseR.1 > twoPi { padPhaseR.1 -= twoPi }
                if padPhaseR.2 > twoPi { padPhaseR.2 -= twoPi }
                if padPhaseR.3 > twoPi { padPhaseR.3 -= twoPi }

                let breath0 = 0.65 + 0.35 * sin(lfoTime * 0.17)
                let breath1 = 0.65 + 0.35 * sin(lfoTime * 0.23 + 1.5)
                let breath2 = 0.60 + 0.40 * sin(lfoTime * 0.19 + 3.1)
                let breath3 = 0.55 + 0.45 * sin(lfoTime * 0.13 + 4.4)

                let rawL = (sin(padPhaseL.0) + 0.14 * sin(padPhaseL.0 * 2.0)) * breath0
                    + sin(padPhaseL.1) * 0.80 * breath1
                    + sin(padPhaseL.2) * 0.58 * breath2
                    + sin(padPhaseL.3) * 0.48 * breath3

                let rawR = (sin(padPhaseR.0) + 0.14 * sin(padPhaseR.0 * 2.0)) * breath0
                    + sin(padPhaseR.1) * 0.80 * breath1
                    + sin(padPhaseR.2) * 0.58 * breath2
                    + sin(padPhaseR.3) * 0.48 * breath3

                // Breath-synced lowpass bloom (opens softly on inhale when Breathe mode is active)
                let padCutoff = curBreath > 0.01 ? (420.0 + curBreath * 1450.0) : 1350.0
                let filtL = padLpL.process(input: rawL, cutoffHz: padCutoff, q: 0.75, sampleRate: sampleRate).lp
                let filtR = padLpR.process(input: rawR, cutoffHz: padCutoff, q: 0.75, sampleRate: sampleRate).lp

                let breathGain = curBreath > 0.01 ? (0.72 + 0.42 * curBreath) : 1.0
                let gain = curPad * 0.105 * breathGain
                let sL = filtL * gain
                let sR = filtR * gain
                dryL += sL * 0.72
                dryR += sR * 0.72
                revSendL += sL * 0.88
                revSendR += sR * 0.88
                bPad += abs(sL) + abs(sR)
            }

            // 6. GENERATIVE FELT NOTES: sparse pentatonic soft-hammer notes blooming in stereo hall reverb
            if curFelt > 0.0005 {
                feltCooldown -= invSampleRate
                if feltCooldown <= 0 {
                    // Calm spacing: 2.2s to 5.4s between notes
                    feltCooldown = (2.1 + rngL.nextUnit() * 3.2) * (1.25 - 0.45 * curFelt)
                    let idx = rngR.nextIndex(upperBound: 8)
                    let freq = scaleNote(from: targets.feltScale, index: idx)
                    let vel = 0.55 + rngL.nextUnit() * 0.45
                    let pan = 0.20 + rngR.nextUnit() * 0.60

                    if !felt1.active {
                        felt1.trigger(freq: freq, velocity: vel, pan: pan, sampleRate: sampleRate)
                    } else if !felt2.active {
                        felt2.trigger(freq: freq, velocity: vel, pan: pan, sampleRate: sampleRate)
                    } else if !felt3.active {
                        felt3.trigger(freq: freq, velocity: vel, pan: pan, sampleRate: sampleRate)
                    } else if !felt4.active {
                        felt4.trigger(freq: freq, velocity: vel, pan: pan, sampleRate: sampleRate)
                    }
                }
            }
            let fn1 = felt1.step(sampleRate: sampleRate)
            let fn2 = felt2.step(sampleRate: sampleRate)
            let fn3 = felt3.step(sampleRate: sampleRate)
            let fn4 = felt4.step(sampleRate: sampleRate)
            if curFelt > 0.0005 || felt1.active || felt2.active || felt3.active || felt4.active {
                let feltGain = max(curFelt, 0.02) * 0.78
                let fL = (fn1.0 + fn2.0 + fn3.0 + fn4.0) * feltGain
                let fR = (fn1.1 + fn2.1 + fn3.1 + fn4.1) * feltGain
                dryL += fL * 0.55
                dryR += fR * 0.55
                revSendL += fL * 1.15
                revSendR += fR * 1.15
                bFelt += abs(fL) + abs(fR)
            }

            // 7. FOCUS PULSE: gentle velvet-soft 40Hz clarity modulation
            if curPulse > 0.0005 {
                let carrierHz = curFreqs.0 * 1.5
                pulseCarrierPhase += twoPi * carrierHz * invSampleRate
                pulseModPhase += twoPi * 40.0 * invSampleRate
                if pulseCarrierPhase > twoPi { pulseCarrierPhase -= twoPi }
                if pulseModPhase > twoPi { pulseModPhase -= twoPi }

                let modEnv = 0.65 + 0.35 * sin(pulseModPhase)
                let slowBreath = 0.78 + 0.22 * sin(lfoTime * 0.35)
                let tone = sin(pulseCarrierPhase) * modEnv * slowBreath * curPulse * 0.082
                dryL += tone
                dryR += tone
                bPulse += abs(tone) * 2.0
            }

            // Singing bowl chime (fed into lush hall reverb too)
            let chimeSample = chime.step(sampleRate: sampleRate)
            let chimeGain = max(0.40, curMaster)
            let cL = chimeSample.0 * chimeGain
            let cR = chimeSample.1 * chimeGain

            // Stereo Hall Reverb bus
            let wet = reverb.process(
                inL: revSendL * curMaster + cL * 0.85,
                inR: revSendR * curMaster + cR * 0.85
            )

            let mixL = dryL * curMaster + cL * 0.75 + wet.0 * 0.52
            let mixR = dryR * curMaster + cR * 0.75 + wet.1 * 0.52

            // Warm analog-style tanh limiter
            let finalL = tanh(mixL * 1.12) * 0.88
            let finalR = tanh(mixR * 1.12) * 0.88

            leftPtr[i] = Float(finalL)
            rightPtr[i] = Float(finalR)
            sumSq += (finalL * finalL + finalR * finalR) * 0.5
        }

        let invN = 1.0 / Double(max(1, frameCount))
        let rms = Float(min(1.0, sqrt(sumSq * invN) * 3.2))
        let scale = invN * 2.4 * curMaster
        return AudioTelemetry(
            rmsLevel: rms,
            bandLevels: (
                Float(min(1.0, bRain * scale)),
                Float(min(1.0, bWind * scale)),
                Float(min(1.0, bOcean * scale)),
                Float(min(1.0, bFire * scale)),
                Float(min(1.0, bPad * scale * 1.8)),
                Float(min(1.0, bFelt * scale * 3.2)),
                Float(min(1.0, bPulse * scale * 2.5))
            )
        )
    }
}

/// Manages the native AVAudioEngine procedural soundscape graph.
final class SoundscapeEngine: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let targetLock = OSAllocatedUnfairLock(initialState: AudioTargets())
    private let telemetryLock = OSAllocatedUnfairLock(initialState: AudioTelemetry())
    private var dspState: DSPState?
    private var sourceNode: AVAudioSourceNode?
    private var isStarted = false

    init() {
        setupEngine()
    }

    private func setupEngine() {
        let outputFormat = engine.outputNode.outputFormat(forBus: 0)
        let sampleRate = outputFormat.sampleRate > 8000 ? outputFormat.sampleRate : 44_100
        guard let renderFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else {
            return
        }

        let dsp = DSPState(sampleRate: sampleRate)
        self.dspState = dsp
        let targetLock = self.targetLock
        let telemetryLock = self.telemetryLock

        let node = AVAudioSourceNode(format: renderFormat) { _, _, frameCount, audioBufferList -> OSStatus in
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard abl.count >= 2,
                  let leftData = abl[0].mData?.assumingMemoryBound(to: Float.self),
                  let rightData = abl[1].mData?.assumingMemoryBound(to: Float.self)
            else {
                return noErr
            }

            let targets = targetLock.withLock { $0 }
            let telemetry = dsp.renderStereo(
                frameCount: Int(frameCount),
                leftPtr: leftData,
                rightPtr: rightData,
                sampleRate: sampleRate,
                targets: targets
            )
            telemetryLock.withLock { $0 = telemetry }
            return noErr
        }

        self.sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: renderFormat)
    }

    func startIfNeeded() {
        guard !isStarted else { return }
        do {
            try engine.start()
            isStarted = true
        } catch {
            isStarted = false
        }
    }

    func update(
        mix: SoundMix,
        masterVolume: Double,
        isMuted: Bool,
        atmosphere: Atmosphere,
        breathModulation: Double
    ) {
        startIfNeeded()
        func chordTuple(_ arr: [Double]) -> (Double, Double, Double, Double) {
            (
                arr.indices.contains(0) ? arr[0] : 146.83,
                arr.indices.contains(1) ? arr[1] : 220.00,
                arr.indices.contains(2) ? arr[2] : 329.63,
                arr.indices.contains(3) ? arr[3] : 349.23
            )
        }
        let prog = atmosphere.chordProgression
        let c0 = chordTuple(prog.indices.contains(0) ? prog[0] : atmosphere.chordFrequencies)
        let c1 = chordTuple(prog.indices.contains(1) ? prog[1] : atmosphere.chordFrequencies)
        let c2 = chordTuple(prog.indices.contains(2) ? prog[2] : atmosphere.chordFrequencies)
        let c3 = chordTuple(prog.indices.contains(3) ? prog[3] : atmosphere.chordFrequencies)

        let sc = atmosphere.feltScale
        let feltTuple = (
            sc.indices.contains(0) ? sc[0] : 293.66,
            sc.indices.contains(1) ? sc[1] : 349.23,
            sc.indices.contains(2) ? sc[2] : 392.00,
            sc.indices.contains(3) ? sc[3] : 440.00,
            sc.indices.contains(4) ? sc[4] : 523.25,
            sc.indices.contains(5) ? sc[5] : 587.33,
            sc.indices.contains(6) ? sc[6] : 659.25,
            sc.indices.contains(7) ? sc[7] : 880.00
        )

        targetLock.withLock { state in
            state.mix = mix
            state.masterVolume = masterVolume
            state.isMuted = isMuted
            state.chord0 = c0
            state.chord1 = c1
            state.chord2 = c2
            state.chord3 = c3
            state.feltScale = feltTuple
            state.breathModulation = breathModulation
        }
    }

    func playChime() {
        startIfNeeded()
        targetLock.withLock { state in
            state.chimeTriggerCount &+= 1
        }
    }

    func currentAudioLevels() -> (rms: Double, channels: [Double]) {
        let t = telemetryLock.withLock { $0 }
        return (
            Double(t.rmsLevel),
            [
                Double(t.bandLevels.0),
                Double(t.bandLevels.1),
                Double(t.bandLevels.2),
                Double(t.bandLevels.3),
                Double(t.bandLevels.4),
                Double(t.bandLevels.5),
                Double(t.bandLevels.6)
            ]
        )
    }
}
