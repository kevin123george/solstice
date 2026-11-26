import AVFoundation
import Flutter
import UIKit
import os

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var audioEngine: SolsticeIOSAudioEngine?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    let engine = SolsticeIOSAudioEngine()
    self.audioEngine = engine

    if let registrar = self.registrar(forPlugin: "SolsticeAudioPlugin") {
      let channel = FlutterMethodChannel(
        name: "com.solstice.studio/native",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard let self else {
          result(nil)
          return
        }
        switch call.method {
        case "updateAudio":
          if let args = call.arguments as? [String: Any] {
            self.audioEngine?.update(args: args)
          }
          result(nil)
        case "playChime":
          self.audioEngine?.playChime()
          result(nil)
        case "getLevels":
          let levels = self.audioEngine?.currentLevels() ?? (0.0, Array(repeating: 0.0, count: 7))
          result([
            "rms": levels.0,
            "channels": levels.1
          ])
        case "getStoragePath":
          let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
          let dir = base.appendingPathComponent("Solstice", isDirectory: true)
          try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
          result(dir.path)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

// MARK: - Native Real-Time Procedural Stereo Soundscape Engine (iOS AVAudioEngine)

private struct IOSAudioTargets {
  var rain = 0.0
  var wind = 0.0
  var ocean = 0.0
  var fire = 0.0
  var pad = 0.0
  var felt = 0.0
  var pulse = 0.0
  var masterVolume = 0.72
  var isMuted = false
  var chord0: (Double, Double, Double, Double) = (146.83, 220.00, 329.63, 349.23)
  var chord1: (Double, Double, Double, Double) = (116.54, 220.00, 293.66, 349.23)
  var chord2: (Double, Double, Double, Double) = (196.00, 233.08, 293.66, 349.23)
  var chord3: (Double, Double, Double, Double) = (110.00, 220.00, 293.66, 329.63)
  var feltScale: (Double, Double, Double, Double, Double, Double, Double, Double) = (
    293.66, 349.23, 392.00, 440.00, 523.25, 587.33, 659.25, 880.00
  )
  var breathModulation = 0.0
  var chimeTriggerCount: UInt64 = 0
}

private struct IOSAudioTelemetry {
  var rms: Double = 0.0
  var bands: (Double, Double, Double, Double, Double, Double, Double) = (0, 0, 0, 0, 0, 0, 0)
}

private struct IOSFastRNG {
  private var state: UInt64
  init(seed: UInt64) { self.state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed }
  @inline(__always) mutating func nextUniform() -> Double {
    state ^= state >> 12
    state ^= state << 25
    state ^= state >> 27
    let val = state &* 0x2545_F491_4F6C_DD1D
    return Double(Int64(bitPattern: val)) / Double(Int64.max)
  }
  @inline(__always) mutating func nextUnit() -> Double { (nextUniform() + 1.0) * 0.5 }
  @inline(__always) mutating func nextIndex(_ upper: Int) -> Int { Int(nextUnit() * Double(upper)) % max(1, upper) }
}

private struct IOSPinkNoise {
  private var b0 = 0.0, b1 = 0.0, b2 = 0.0, b3 = 0.0, b4 = 0.0, b5 = 0.0, b6 = 0.0
  @inline(__always) mutating func process(_ w: Double) -> Double {
    b0 = 0.99886 * b0 + w * 0.0555179
    b1 = 0.99332 * b1 + w * 0.0750759
    b2 = 0.96900 * b2 + w * 0.1538520
    b3 = 0.86650 * b3 + w * 0.3104856
    b4 = 0.55000 * b4 + w * 0.5329522
    b5 = -0.7616 * b5 - w * 0.0168980
    let out = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.11
    b6 = w * 0.115926
    return out
  }
}

private struct IOSSVFilter {
  private var low = 0.0
  private var band = 0.0
  @inline(__always) mutating func process(input: Double, cutoffHz: Double, q: Double, sr: Double) -> (lp: Double, bp: Double, hp: Double) {
    let f = min(0.85, 2.0 * sin(.pi * min(cutoffHz, sr * 0.35) / sr))
    let damp = max(0.08, 1.0 / max(0.5, q))
    let hp = input - low - damp * band
    band += f * hp
    low += f * band
    return (low, band, hp)
  }
}

private final class IOSReverbComb {
  private var buf: [Double]
  private var idx = 0
  private var store = 0.0
  init(size: Int) { self.buf = Array(repeating: 0.0, count: max(16, size)) }
  @inline(__always) func process(_ input: Double, fb: Double, damp: Double) -> Double {
    let out = buf[idx]
    store = out * (1.0 - damp) + store * damp
    buf[idx] = input + store * fb
    idx += 1
    if idx >= buf.count { idx = 0 }
    return out
  }
}

private final class IOSReverbAllpass {
  private var buf: [Double]
  private var idx = 0
  init(size: Int) { self.buf = Array(repeating: 0.0, count: max(16, size)) }
  @inline(__always) func process(_ input: Double) -> Double {
    let b = buf[idx]
    let out = -input + b
    buf[idx] = input + b * 0.5
    idx += 1
    if idx >= buf.count { idx = 0 }
    return out
  }
}

private final class IOSStereoHallReverb {
  private let combsL: [IOSReverbComb]
  private let combsR: [IOSReverbComb]
  private let apL: [IOSReverbAllpass]
  private let apR: [IOSReverbAllpass]
  init(sampleRate: Double) {
    let s = max(0.5, sampleRate / 44_100.0)
    let spread = 29
    let baseC = [1116, 1188, 1277, 1356, 1422, 1491]
    let baseA = [556, 441, 341]
    combsL = baseC.map { IOSReverbComb(size: Int(Double($0) * s)) }
    combsR = baseC.map { IOSReverbComb(size: Int(Double($0 + spread) * s)) }
    apL = baseA.map { IOSReverbAllpass(size: Int(Double($0) * s)) }
    apR = baseA.map { IOSReverbAllpass(size: Int(Double($0 + spread) * s)) }
  }
  @inline(__always) func process(inL: Double, inR: Double) -> (Double, Double) {
    let send = (inL + inR) * 0.11
    var l = 0.0, r = 0.0
    for i in 0..<combsL.count {
      l += combsL[i].process(send + inL * 0.05, fb: 0.84, damp: 0.36)
      r += combsR[i].process(send + inR * 0.05, fb: 0.84, damp: 0.36)
    }
    for i in 0..<apL.count {
      l = apL[i].process(l)
      r = apR[i].process(r)
    }
    return (l, r)
  }
}

private struct IOSDroplet {
  var phase = 0.0, freq = 1400.0, env = 0.0, decay = 0.9985, pan = 0.5
  @inline(__always) mutating func trigger(freq: Double, pan: Double, sr: Double) {
    self.freq = freq; self.phase = 0; self.env = 0.14; self.decay = exp(-1.0 / (sr * 0.030)); self.pan = pan
  }
  @inline(__always) mutating func step(sr: Double) -> (Double, Double) {
    guard env > 0.0002 else { return (0, 0) }
    phase += 2.0 * .pi * freq / sr
    if phase > 2.0 * .pi { phase -= 2.0 * .pi }
    let s = sin(phase) * env
    env *= decay
    return (s * (1.0 - pan), s * pan)
  }
}

private struct IOSFeltNote {
  var active = false, freq = 440.0, p1 = 0.0, p2 = 0.0, p3 = 0.0, atk = 0.0, env = 0.0, ovEnv = 0.0, d1 = 0.9999, d2 = 0.9995, pan = 0.5
  @inline(__always) mutating func trigger(freq: Double, vel: Double, pan: Double, sr: Double) {
    active = true; self.freq = freq; p1 = 0; p2 = 0; p3 = 0; atk = 0
    env = 0.24 * vel; ovEnv = 0.09 * vel
    d1 = exp(-1.0 / (sr * 2.9)); d2 = exp(-1.0 / (sr * 0.65)); self.pan = pan
  }
  @inline(__always) mutating func step(sr: Double) -> (Double, Double) {
    guard active else { return (0, 0) }
    atk = min(1.0, atk + 1.0 / (sr * 0.032))
    let twoPi = 2.0 * Double.pi
    p1 += twoPi * freq / sr; p2 += twoPi * freq * 2.0 / sr; p3 += twoPi * freq * 3.0 / sr
    if p1 > twoPi { p1 -= twoPi }
    if p2 > twoPi { p2 -= twoPi }
    if p3 > twoPi { p3 -= twoPi }
    let s = (sin(p1) * env + sin(p2) * ovEnv + sin(p3) * ovEnv * 0.22) * atk
    env *= d1; ovEnv *= d2
    if env < 0.00015 { active = false }
    return (s * (1.0 - pan), s * pan)
  }
}

private struct IOSChime {
  var active = false, e1 = 0.0, e2 = 0.0, e3 = 0.0, p1 = 0.0, p1b = 0.0, p2 = 0.0, p3 = 0.0, atk = 0.0
  mutating func trigger() { active = true; e1 = 0.34; e2 = 0.16; e3 = 0.08; atk = 0; p1 = 0; p1b = 0; p2 = 0; p3 = 0 }
  @inline(__always) mutating func step(sr: Double) -> (Double, Double) {
    guard active else { return (0, 0) }
    atk = min(1.0, atk + 1.0 / (sr * 0.025))
    let twoPi = 2.0 * Double.pi
    p1 += twoPi * 396.0 / sr; p1b += twoPi * 397.4 / sr; p2 += twoPi * 792.0 / sr; p3 += twoPi * (396.0 * 2.996) / sr
    if p1 > twoPi { p1 -= twoPi }
    if p1b > twoPi { p1b -= twoPi }
    if p2 > twoPi { p2 -= twoPi }
    if p3 > twoPi { p3 -= twoPi }
    let l = (sin(p1) * e1 + sin(p2) * e2 + sin(p3) * e3) * atk
    let r = (sin(p1b) * e1 + sin(p2 + 0.4) * e2 + sin(p3 + 0.8) * e3) * atk
    e1 *= exp(-1.0 / (sr * 4.2)); e2 *= exp(-1.0 / (sr * 2.4)); e3 *= exp(-1.0 / (sr * 1.2))
    if e1 < 0.0001 { active = false }
    return (l, r)
  }
}

private final class IOSDSPState {
  var rngL = IOSFastRNG(seed: 0x1234_5678_9ABC_DEF0)
  var rngR = IOSFastRNG(seed: 0x0FED_CBA9_8765_4321)
  var pinkL = IOSPinkNoise(), pinkR = IOSPinkNoise()
  var rainLpL = IOSSVFilter(), rainLpR = IOSSVFilter()
  var windBpL = IOSSVFilter(), windBpR = IOSSVFilter()
  var oceanLpL = IOSSVFilter(), oceanLpR = IOSSVFilter()
  var fireLpL = IOSSVFilter(), fireLpR = IOSSVFilter()
  var crackleHpL = IOSSVFilter(), crackleHpR = IOSSVFilter()
  var padLpL = IOSSVFilter(), padLpR = IOSSVFilter()
  let reverb: IOSStereoHallReverb

  var curRain = 0.0, curWind = 0.0, curOcean = 0.0, curFire = 0.0, curPad = 0.0, curFelt = 0.0, curPulse = 0.0, curMaster = 0.0, curBreath = 0.0
  var curFreqs: (Double, Double, Double, Double) = (146.83, 220.00, 329.63, 349.23)
  var padPhaseL: (Double, Double, Double, Double) = (0, 0.7, 1.4, 2.1)
  var padPhaseR: (Double, Double, Double, Double) = (0.3, 1.1, 1.8, 2.5)
  var lfoTime = 0.0, chordClock = 0.0, activeChordIndex = 0
  var pulseCarrier = 0.0, pulseMod = 0.0
  var drop1 = IOSDroplet(), drop2 = IOSDroplet(), drop3 = IOSDroplet()
  var felt1 = IOSFeltNote(), felt2 = IOSFeltNote(), felt3 = IOSFeltNote(), felt4 = IOSFeltNote()
  var feltCooldown = 1.4, emberL = 0.0, emberR = 0.0
  var lastChime: UInt64 = 0
  var chime = IOSChime()

  init(sr: Double) { self.reverb = IOSStereoHallReverb(sampleRate: sr) }

  private func scaleNote(_ s: (Double, Double, Double, Double, Double, Double, Double, Double), _ idx: Int) -> Double {
    switch idx & 7 {
    case 0: return s.0
    case 1: return s.1
    case 2: return s.2
    case 3: return s.3
    case 4: return s.4
    case 5: return s.5
    case 6: return s.6
    default: return s.7
    }
  }

  func render(frameCount: Int, left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, sr: Double, targets: IOSAudioTargets) -> IOSAudioTelemetry {
    let smooth = 1.0 - exp(-1.0 / (sr * 0.08))
    let fSmooth = 1.0 - exp(-1.0 / (sr * 1.45))
    let bSmooth = 1.0 - exp(-1.0 / (sr * 0.18))
    let tMaster = targets.isMuted ? 0.0 : targets.masterVolume
    let invSR = 1.0 / sr

    if targets.chimeTriggerCount != lastChime {
      lastChime = targets.chimeTriggerCount
      chime.trigger()
    }

    chordClock += Double(frameCount) * invSR
    if chordClock >= 18.0 {
      chordClock -= 18.0
      activeChordIndex = (activeChordIndex + 1) % 4
    }
    let tc: (Double, Double, Double, Double)
    switch activeChordIndex {
    case 0: tc = targets.chord0
    case 1: tc = targets.chord1
    case 2: tc = targets.chord2
    default: tc = targets.chord3
    }

    let twoPi = 2.0 * Double.pi
    var sumSq = 0.0
    var bRain = 0.0, bWind = 0.0, bOcean = 0.0, bFire = 0.0, bPad = 0.0, bFelt = 0.0, bPulse = 0.0

    for i in 0..<frameCount {
      curRain += (targets.rain - curRain) * smooth
      curWind += (targets.wind - curWind) * smooth
      curOcean += (targets.ocean - curOcean) * smooth
      curFire += (targets.fire - curFire) * smooth
      curPad += (targets.pad - curPad) * smooth
      curFelt += (targets.felt - curFelt) * smooth
      curPulse += (targets.pulse - curPulse) * smooth
      curMaster += (tMaster - curMaster) * smooth
      curBreath += (targets.breathModulation - curBreath) * bSmooth

      curFreqs.0 += (tc.0 - curFreqs.0) * fSmooth
      curFreqs.1 += (tc.1 - curFreqs.1) * fSmooth
      curFreqs.2 += (tc.2 - curFreqs.2) * fSmooth
      curFreqs.3 += (tc.3 - curFreqs.3) * fSmooth

      lfoTime += invSR
      let wL = rngL.nextUniform(), wR = rngR.nextUniform()
      let pL = pinkL.process(wL), pR = pinkR.process(wR)
      var dryL = 0.0, dryR = 0.0, revL = 0.0, revR = 0.0

      if curRain > 0.0005 {
        let rL = rainLpL.process(input: pL * 0.72 + wL * 0.08, cutoffHz: 3300, q: 0.7, sr: sr).lp
        let rR = rainLpR.process(input: pR * 0.72 + wR * 0.08, cutoffHz: 3450, q: 0.7, sr: sr).lp
        if rngL.nextUnit() < 0.00018 * (0.4 + curRain) {
          let f = 920.0 + rngR.nextUnit() * 1650.0
          let pan = 0.15 + rngL.nextUnit() * 0.7
          if drop1.env < 0.001 { drop1.trigger(freq: f, pan: pan, sr: sr) }
          else if drop2.env < 0.001 { drop2.trigger(freq: f, pan: pan, sr: sr) }
          else if drop3.env < 0.001 { drop3.trigger(freq: f, pan: pan, sr: sr) }
        }
        let d1 = drop1.step(sr: sr), d2 = drop2.step(sr: sr), d3 = drop3.step(sr: sr)
        let drL = (d1.0 + d2.0 + d3.0) * 0.42, drR = (d1.1 + d2.1 + d3.1) * 0.42
        let g = curRain * 0.54
        let sL = (rL + drL) * g, sR = (rR + drR) * g
        dryL += sL; dryR += sR; revL += drL * g * 0.75; revR += drR * g * 0.75
        bRain += abs(sL) + abs(sR)
      }

      if curWind > 0.0005 {
        let gL = 0.5 + 0.5 * sin(lfoTime * 0.21 + 0.3 * sin(lfoTime * 0.07))
        let gR = 0.5 + 0.5 * sin(lfoTime * 0.19 + 1.2 + 0.3 * sin(lfoTime * 0.06))
        let sL = windBpL.process(input: pL, cutoffHz: 230 + gL * 420, q: 3.4, sr: sr).bp * (0.45 + 0.55 * gL) * curWind * 0.52
        let sR = windBpR.process(input: pR, cutoffHz: 250 + gR * 440, q: 3.4, sr: sr).bp * (0.45 + 0.55 * gR) * curWind * 0.52
        dryL += sL; dryR += sR; revL += sL * 0.25; revR += sR * 0.25
        bWind += abs(sL) + abs(sR)
      }

      if curOcean > 0.0005 {
        let wave = pow(0.65 * (0.5 + 0.5 * sin(lfoTime * 0.52)) + 0.35 * (0.5 + 0.5 * sin(lfoTime * 0.31 + 2.1)), 1.55)
        let cut = 180 + wave * 1250
        let g = curOcean * (0.28 + 0.62 * wave) * 0.72
        let sL = oceanLpL.process(input: pL, cutoffHz: cut, q: 0.8, sr: sr).lp * g
        let sR = oceanLpR.process(input: pR, cutoffHz: cut * 1.04, q: 0.8, sr: sr).lp * g
        dryL += sL; dryR += sR
        bOcean += abs(sL) + abs(sR)
      }

      if curFire > 0.0005 {
        let ruL = fireLpL.process(input: pL, cutoffHz: 145, q: 0.85, sr: sr).lp
        let ruR = fireLpR.process(input: pR, cutoffHz: 155, q: 0.85, sr: sr).lp
        if rngL.nextUnit() < 0.00042 { emberL = 0.45 + rngL.nextUnit() * 0.85 }
        if rngR.nextUnit() < 0.00042 { emberR = 0.45 + rngR.nextUnit() * 0.85 }
        emberL *= 0.992; emberR *= 0.992
        let crL = crackleHpL.process(input: wL * emberL, cutoffHz: 2400, q: 1.6, sr: sr).hp
        let crR = crackleHpR.process(input: wR * emberR, cutoffHz: 2600, q: 1.6, sr: sr).hp
        let fl = 0.82 + 0.18 * sin(lfoTime * 2.9 + sin(lfoTime * 6.3))
        let g = curFire * 0.68
        let sL = (ruL * 1.15 * fl + crL * 0.28) * g
        let sR = (ruR * 1.15 * fl + crR * 0.28) * g
        dryL += sL; dryR += sR
        bFire += abs(sL) + abs(sR)
      }

      if curPad > 0.0005 {
        padPhaseL.0 += twoPi * curFreqs.0 * invSR; padPhaseL.1 += twoPi * curFreqs.1 * invSR
        padPhaseL.2 += twoPi * curFreqs.2 * invSR; padPhaseL.3 += twoPi * curFreqs.3 * invSR
        padPhaseR.0 += twoPi * (curFreqs.0 + 0.35) * invSR; padPhaseR.1 += twoPi * (curFreqs.1 - 0.42) * invSR
        padPhaseR.2 += twoPi * (curFreqs.2 + 0.51) * invSR; padPhaseR.3 += twoPi * (curFreqs.3 - 0.38) * invSR
        if padPhaseL.0 > twoPi { padPhaseL.0 -= twoPi }; if padPhaseL.1 > twoPi { padPhaseL.1 -= twoPi }
        if padPhaseL.2 > twoPi { padPhaseL.2 -= twoPi }; if padPhaseL.3 > twoPi { padPhaseL.3 -= twoPi }
        if padPhaseR.0 > twoPi { padPhaseR.0 -= twoPi }; if padPhaseR.1 > twoPi { padPhaseR.1 -= twoPi }
        if padPhaseR.2 > twoPi { padPhaseR.2 -= twoPi }; if padPhaseR.3 > twoPi { padPhaseR.3 -= twoPi }

        let br0 = 0.65 + 0.35 * sin(lfoTime * 0.17), br1 = 0.65 + 0.35 * sin(lfoTime * 0.23 + 1.5)
        let br2 = 0.60 + 0.40 * sin(lfoTime * 0.19 + 3.1), br3 = 0.55 + 0.45 * sin(lfoTime * 0.13 + 4.4)
        let rawL = (sin(padPhaseL.0) + 0.14 * sin(padPhaseL.0 * 2.0)) * br0 + sin(padPhaseL.1) * 0.80 * br1 + sin(padPhaseL.2) * 0.58 * br2 + sin(padPhaseL.3) * 0.48 * br3
        let rawR = (sin(padPhaseR.0) + 0.14 * sin(padPhaseR.0 * 2.0)) * br0 + sin(padPhaseR.1) * 0.80 * br1 + sin(padPhaseR.2) * 0.58 * br2 + sin(padPhaseR.3) * 0.48 * br3
        let cut = curBreath > 0.01 ? (420 + curBreath * 1450) : 1350
        let fL = padLpL.process(input: rawL, cutoffHz: cut, q: 0.75, sr: sr).lp
        let fR = padLpR.process(input: rawR, cutoffHz: cut, q: 0.75, sr: sr).lp
        let g = curPad * 0.105 * (curBreath > 0.01 ? (0.72 + 0.42 * curBreath) : 1.0)
        let sL = fL * g, sR = fR * g
        dryL += sL * 0.72; dryR += sR * 0.72; revL += sL * 0.88; revR += sR * 0.88
        bPad += abs(sL) + abs(sR)
      }

      if curFelt > 0.0005 {
        feltCooldown -= invSR
        if feltCooldown <= 0 {
          feltCooldown = (2.1 + rngL.nextUnit() * 3.2) * (1.25 - 0.45 * curFelt)
          let freq = scaleNote(targets.feltScale, rngR.nextIndex(8))
          let vel = 0.55 + rngL.nextUnit() * 0.45
          let pan = 0.20 + rngR.nextUnit() * 0.60
          if !felt1.active { felt1.trigger(freq: freq, vel: vel, pan: pan, sr: sr) }
          else if !felt2.active { felt2.trigger(freq: freq, vel: vel, pan: pan, sr: sr) }
          else if !felt3.active { felt3.trigger(freq: freq, vel: vel, pan: pan, sr: sr) }
          else if !felt4.active { felt4.trigger(freq: freq, vel: vel, pan: pan, sr: sr) }
        }
      }
      let n1 = felt1.step(sr: sr), n2 = felt2.step(sr: sr), n3 = felt3.step(sr: sr), n4 = felt4.step(sr: sr)
      if curFelt > 0.0005 || felt1.active || felt2.active || felt3.active || felt4.active {
        let fg = max(curFelt, 0.02) * 0.78
        let fL = (n1.0 + n2.0 + n3.0 + n4.0) * fg, fR = (n1.1 + n2.1 + n3.1 + n4.1) * fg
        dryL += fL * 0.55; dryR += fR * 0.55; revL += fL * 1.15; revR += fR * 1.15
        bFelt += abs(fL) + abs(fR)
      }

      if curPulse > 0.0005 {
        pulseCarrier += twoPi * (curFreqs.0 * 1.5) * invSR
        pulseMod += twoPi * 40.0 * invSR
        if pulseCarrier > twoPi { pulseCarrier -= twoPi }
        if pulseMod > twoPi { pulseMod -= twoPi }
        let t = sin(pulseCarrier) * (0.65 + 0.35 * sin(pulseMod)) * (0.78 + 0.22 * sin(lfoTime * 0.35)) * curPulse * 0.082
        dryL += t; dryR += t; bPulse += abs(t) * 2.0
      }

      let ch = chime.step(sr: sr)
      let cGain = max(0.40, curMaster)
      let cL = ch.0 * cGain, cR = ch.1 * cGain
      let wet = reverb.process(inL: revL * curMaster + cL * 0.85, inR: revR * curMaster + cR * 0.85)
      let finalL = tanh((dryL * curMaster + cL * 0.75 + wet.0 * 0.52) * 1.12) * 0.88
      let finalR = tanh((dryR * curMaster + cR * 0.75 + wet.1 * 0.52) * 1.12) * 0.88

      left[i] = Float(finalL)
      right[i] = Float(finalR)
      sumSq += (finalL * finalL + finalR * finalR) * 0.5
    }

    let invN = 1.0 / Double(max(1, frameCount))
    let rms = min(1.0, sqrt(sumSq * invN) * 3.2)
    let sc = invN * 2.4 * curMaster
    return IOSAudioTelemetry(
      rms: rms,
      bands: (
        min(1.0, bRain * sc),
        min(1.0, bWind * sc),
        min(1.0, bOcean * sc),
        min(1.0, bFire * sc),
        min(1.0, bPad * sc * 1.8),
        min(1.0, bFelt * sc * 3.2),
        min(1.0, bPulse * sc * 2.5)
      )
    )
  }
}

private final class SolsticeIOSAudioEngine {
  private let engine = AVAudioEngine()
  private let lock = NSLock()
  private var targets = IOSAudioTargets()
  private var telemetry = IOSAudioTelemetry()
  private var dsp: IOSDSPState?
  private var sourceNode: AVAudioSourceNode?
  private var started = false

  init() {
    configureSession()
    setupGraph()
  }

  private func configureSession() {
    let session = AVAudioSession.sharedInstance()
    try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
    try? session.setActive(true)
  }

  private func setupGraph() {
    let sr = engine.outputNode.outputFormat(forBus: 0).sampleRate
    let sampleRate = sr > 8000 ? sr : 44_100
    guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else { return }
    let dsp = IOSDSPState(sr: sampleRate)
    self.dsp = dsp

    let node = AVAudioSourceNode(format: fmt) { [weak self] _, _, frameCount, ablPtr -> OSStatus in
      guard let self else { return noErr }
      let abl = UnsafeMutableAudioBufferListPointer(ablPtr)
      guard abl.count >= 2,
            let l = abl[0].mData?.assumingMemoryBound(to: Float.self),
            let r = abl[1].mData?.assumingMemoryBound(to: Float.self)
      else { return noErr }

      self.lock.lock()
      let snapshot = self.targets
      self.lock.unlock()

      let t = dsp.render(frameCount: Int(frameCount), left: l, right: r, sr: sampleRate, targets: snapshot)

      self.lock.lock()
      self.telemetry = t
      self.lock.unlock()
      return noErr
    }

    self.sourceNode = node
    engine.attach(node)
    engine.connect(node, to: engine.mainMixerNode, format: fmt)
  }

  private func startIfNeeded() {
    guard !started else { return }
    do {
      try engine.start()
      started = true
    } catch {
      started = false
    }
  }

  func update(args: [String: Any]) {
    startIfNeeded()
    lock.lock()
    if let v = args["rain"] as? Double { targets.rain = v }
    if let v = args["wind"] as? Double { targets.wind = v }
    if let v = args["ocean"] as? Double { targets.ocean = v }
    if let v = args["fire"] as? Double { targets.fire = v }
    if let v = args["pad"] as? Double { targets.pad = v }
    if let v = args["felt"] as? Double { targets.felt = v }
    if let v = args["pulse"] as? Double { targets.pulse = v }
    if let v = args["masterVolume"] as? Double { targets.masterVolume = v }
    if let v = args["isMuted"] as? Bool { targets.isMuted = v }
    if let v = args["breathModulation"] as? Double { targets.breathModulation = v }

    if let chords = args["chords"] as? [[Double]], chords.count >= 4 {
      func toTuple(_ a: [Double]) -> (Double, Double, Double, Double) {
        (a.count > 0 ? a[0] : 146.83, a.count > 1 ? a[1] : 220, a.count > 2 ? a[2] : 329.63, a.count > 3 ? a[3] : 349.23)
      }
      targets.chord0 = toTuple(chords[0])
      targets.chord1 = toTuple(chords[1])
      targets.chord2 = toTuple(chords[2])
      targets.chord3 = toTuple(chords[3])
    }
    if let sc = args["feltScale"] as? [Double], sc.count >= 8 {
      targets.feltScale = (sc[0], sc[1], sc[2], sc[3], sc[4], sc[5], sc[6], sc[7])
    }
    lock.unlock()
  }

  func playChime() {
    startIfNeeded()
    lock.lock()
    targets.chimeTriggerCount &+= 1
    lock.unlock()
  }

  func currentLevels() -> (Double, [Double]) {
    lock.lock()
    let t = telemetry
    lock.unlock()
    return (t.rms, [t.bands.0, t.bands.1, t.bands.2, t.bands.3, t.bands.4, t.bands.5, t.bands.6])
  }
}
