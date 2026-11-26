package com.solstice.studio.solstice_mobile

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Process
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.tanh

/**
 * Real-time procedural stereo soundscape DSP engine for Android (44.1kHz stereo float PCM).
 * Features 7 live channels, stereo Freeverb hall reverb, evolving 4-chord ambient progressions,
 * sparse felt piano notes, breath-synced filter modulation, and a Tibetan singing bowl chime.
 */
class SolsticeAudioEngine {
    private val sampleRate = 44100.0
    private val lock = Any()
    private val running = AtomicBoolean(false)
    private var audioThread: Thread? = null
    private var audioTrack: AudioTrack? = null

    // Shared targets
    private var tRain = 0.0
    private var tWind = 0.0
    private var tOcean = 0.0
    private var tFire = 0.0
    private var tPad = 0.0
    private var tFelt = 0.0
    private var tPulse = 0.0
    private var tMaster = 0.72
    private var tMuted = false
    private var tBreath = 0.0
    private var tChimeCounter = 0L

    private var tChords = arrayOf(
        doubleArrayOf(146.83, 220.00, 329.63, 349.23),
        doubleArrayOf(116.54, 220.00, 293.66, 349.23),
        doubleArrayOf(196.00, 233.08, 293.66, 349.23),
        doubleArrayOf(110.00, 220.00, 293.66, 329.63)
    )
    private var tFeltScale = doubleArrayOf(
        293.66, 349.23, 392.00, 440.00, 523.25, 587.33, 659.25, 880.00
    )

    // Telemetry
    private var outRms = 0.0
    private var outBands = DoubleArray(7)

    fun update(args: Map<String, Any?>) {
        synchronized(lock) {
            (args["rain"] as? Number)?.let { tRain = it.toDouble() }
            (args["wind"] as? Number)?.let { tWind = it.toDouble() }
            (args["ocean"] as? Number)?.let { tOcean = it.toDouble() }
            (args["fire"] as? Number)?.let { tFire = it.toDouble() }
            (args["pad"] as? Number)?.let { tPad = it.toDouble() }
            (args["felt"] as? Number)?.let { tFelt = it.toDouble() }
            (args["pulse"] as? Number)?.let { tPulse = it.toDouble() }
            (args["masterVolume"] as? Number)?.let { tMaster = it.toDouble() }
            (args["isMuted"] as? Boolean)?.let { tMuted = it }
            (args["breathModulation"] as? Number)?.let { tBreath = it.toDouble() }

            @Suppress("UNCHECKED_CAST")
            val chords = args["chords"] as? List<List<Number>>
            if (chords != null && chords.size >= 4) {
                for (c in 0 until 4) {
                    val row = chords[c]
                    if (row.size >= 4) {
                        tChords[c] = doubleArrayOf(
                            row[0].toDouble(), row[1].toDouble(),
                            row[2].toDouble(), row[3].toDouble()
                        )
                    }
                }
            }
            @Suppress("UNCHECKED_CAST")
            val scale = args["feltScale"] as? List<Number>
            if (scale != null && scale.size >= 8) {
                tFeltScale = DoubleArray(8) { idx -> scale[idx].toDouble() }
            }
        }
        startIfNeeded()
    }

    fun playChime() {
        synchronized(lock) { tChimeCounter++ }
        startIfNeeded()
    }

    fun currentLevels(): Pair<Double, List<Double>> {
        synchronized(lock) {
            return Pair(outRms, outBands.toList())
        }
    }

    private fun startIfNeeded() {
        if (!running.compareAndSet(false, true)) return

        val srInt = sampleRate.toInt()
        val minBuf = AudioTrack.getMinBufferSize(
            srInt,
            AudioFormat.CHANNEL_OUT_STEREO,
            AudioFormat.ENCODING_PCM_FLOAT
        ).coerceAtLeast(4096)

        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_FLOAT)
                    .setSampleRate(srInt)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                    .build()
            )
            .setBufferSizeInBytes(minBuf * 2)
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()

        audioTrack = track
        track.play()

        audioThread = Thread({
            Process.setThreadPriority(Process.THREAD_PRIORITY_AUDIO)
            renderLoop(track)
        }, "SolsticeAudioDSP").apply {
            isDaemon = true
            start()
        }
    }

    fun stop() {
        running.set(false)
        audioThread?.join(300)
        audioThread = null
        try {
            audioTrack?.pause()
            audioTrack?.flush()
            audioTrack?.release()
        } catch (_: Throwable) {
        }
        audioTrack = null
    }

    private class FastRng(private var state: Long) {
        fun nextUniform(): Double {
            state = state xor (state ushr 12)
            state = state xor (state shl 25)
            state = state xor (state ushr 27)
            val v = state * 2685821657736338717L
            return v.toDouble() / Long.MAX_VALUE.toDouble()
        }
        fun nextUnit(): Double = (nextUniform() + 1.0) * 0.5
        fun nextIndex(bound: Int): Int = ((nextUnit() * bound).toInt() and 0x7fffffff) % bound
    }

    private class PinkNoise {
        private var b0 = 0.0; private var b1 = 0.0; private var b2 = 0.0
        private var b3 = 0.0; private var b4 = 0.0; private var b5 = 0.0; private var b6 = 0.0
        fun process(w: Double): Double {
            b0 = 0.99886 * b0 + w * 0.0555179
            b1 = 0.99332 * b1 + w * 0.0750759
            b2 = 0.96900 * b2 + w * 0.1538520
            b3 = 0.86650 * b3 + w * 0.3104856
            b4 = 0.55000 * b4 + w * 0.5329522
            b5 = -0.7616 * b5 - w * 0.0168980
            val out = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.11
            b6 = w * 0.115926
            return out
        }
    }

    private class SVFilter {
        var lp = 0.0; var bp = 0.0; var hp = 0.0
        fun process(input: Double, cutoff: Double, q: Double, sr: Double) {
            val f = min(0.85, 2.0 * sin(PI * min(cutoff, sr * 0.35) / sr))
            val damp = max(0.08, 1.0 / max(0.5, q))
            hp = input - lp - damp * bp
            bp += f * hp
            lp += f * bp
        }
    }

    private class Comb(size: Int) {
        private val buf = DoubleArray(size)
        private var idx = 0
        private var store = 0.0
        fun process(input: Double, fb: Double, damp: Double): Double {
            val out = buf[idx]
            store = out * (1.0 - damp) + store * damp
            buf[idx] = input + store * fb
            idx++
            if (idx >= buf.size) idx = 0
            return out
        }
    }

    private class Allpass(size: Int) {
        private val buf = DoubleArray(size)
        private var idx = 0
        fun process(input: Double): Double {
            val b = buf[idx]
            val out = -input + b
            buf[idx] = input + b * 0.5
            idx++
            if (idx >= buf.size) idx = 0
            return out
        }
    }

    private class Droplet {
        var phase = 0.0; var freq = 1400.0; var env = 0.0; var decay = 0.9985; var pan = 0.5
        var outL = 0.0; var outR = 0.0
        fun trigger(f: Double, p: Double, sr: Double) {
            freq = f; phase = 0.0; env = 0.14; decay = exp(-1.0 / (sr * 0.030)); pan = p
        }
        fun step(sr: Double) {
            if (env <= 0.0002) { outL = 0.0; outR = 0.0; return }
            phase += 2.0 * PI * freq / sr
            if (phase > 2.0 * PI) phase -= 2.0 * PI
            val s = sin(phase) * env
            env *= decay
            outL = s * (1.0 - pan); outR = s * pan
        }
    }

    private class FeltNote {
        var active = false; var freq = 440.0; var p1 = 0.0; var p2 = 0.0; var p3 = 0.0
        var atk = 0.0; var env = 0.0; var ov = 0.0; var d1 = 0.9999; var d2 = 0.9995; var pan = 0.5
        var outL = 0.0; var outR = 0.0
        fun trigger(f: Double, vel: Double, p: Double, sr: Double) {
            active = true; freq = f; p1 = 0.0; p2 = 0.0; p3 = 0.0; atk = 0.0
            env = 0.24 * vel; ov = 0.09 * vel
            d1 = exp(-1.0 / (sr * 2.9)); d2 = exp(-1.0 / (sr * 0.65)); pan = p
        }
        fun step(sr: Double) {
            if (!active) { outL = 0.0; outR = 0.0; return }
            atk = min(1.0, atk + 1.0 / (sr * 0.032))
            val twoPi = 2.0 * PI
            p1 += twoPi * freq / sr; p2 += twoPi * freq * 2.0 / sr; p3 += twoPi * freq * 3.0 / sr
            if (p1 > twoPi) p1 -= twoPi; if (p2 > twoPi) p2 -= twoPi; if (p3 > twoPi) p3 -= twoPi
            val s = (sin(p1) * env + sin(p2) * ov + sin(p3) * ov * 0.22) * atk
            env *= d1; ov *= d2
            if (env < 0.00015) active = false
            outL = s * (1.0 - pan); outR = s * pan
        }
    }

    private fun renderLoop(track: AudioTrack) {
        val sr = sampleRate
        val invSR = 1.0 / sr
        val twoPi = 2.0 * PI
        val frames = 512
        val interleaved = FloatArray(frames * 2)

        val rngL = FastRng(0x123456789ABCDEF0L)
        val rngR = FastRng(0x0FEDCBA987654321L)
        val pinkL = PinkNoise(); val pinkR = PinkNoise()
        val rainLpL = SVFilter(); val rainLpR = SVFilter()
        val windBpL = SVFilter(); val windBpR = SVFilter()
        val oceanLpL = SVFilter(); val oceanLpR = SVFilter()
        val fireLpL = SVFilter(); val fireLpR = SVFilter()
        val crackleHpL = SVFilter(); val crackleHpR = SVFilter()
        val padLpL = SVFilter(); val padLpR = SVFilter()

        val combsL = arrayOf(Comb(1116), Comb(1188), Comb(1277), Comb(1356), Comb(1422), Comb(1491))
        val combsR = arrayOf(Comb(1145), Comb(1217), Comb(1306), Comb(1385), Comb(1451), Comb(1520))
        val apL = arrayOf(Allpass(556), Allpass(441), Allpass(341))
        val apR = arrayOf(Allpass(585), Allpass(470), Allpass(370))

        val d1 = Droplet(); val d2 = Droplet(); val d3 = Droplet()
        val fn1 = FeltNote(); val fn2 = FeltNote(); val fn3 = FeltNote(); val fn4 = FeltNote()

        var curRain = 0.0; var curWind = 0.0; var curOcean = 0.0; var curFire = 0.0
        var curPad = 0.0; var curFelt = 0.0; var curPulse = 0.0; var curMaster = 0.0; var curBreath = 0.0
        val curF = doubleArrayOf(146.83, 220.00, 329.63, 349.23)
        val padPL = doubleArrayOf(0.0, 0.7, 1.4, 2.1)
        val padPR = doubleArrayOf(0.3, 1.1, 1.8, 2.5)
        var lfoTime = 0.0; var chordClock = 0.0; var chordIdx = 0
        var pulseCar = 0.0; var pulseMod = 0.0; var feltCd = 1.4
        var emberL = 0.0; var emberR = 0.0

        var lastChime = 0L
        var chActive = false; var chE1 = 0.0; var chE2 = 0.0; var chE3 = 0.0
        var chP1 = 0.0; var chP1b = 0.0; var chP2 = 0.0; var chP3 = 0.0; var chAtk = 0.0

        val smooth = 1.0 - exp(-1.0 / (sr * 0.08))
        val fSmooth = 1.0 - exp(-1.0 / (sr * 1.45))
        val bSmooth = 1.0 - exp(-1.0 / (sr * 0.18))
        val chDec1 = exp(-1.0 / (sr * 4.2)); val chDec2 = exp(-1.0 / (sr * 2.4)); val chDec3 = exp(-1.0 / (sr * 1.2))

        val localChords = Array(4) { DoubleArray(4) }
        val localScale = DoubleArray(8)

        while (running.get()) {
            var rT: Double; var wT: Double; var oT: Double; var fT: Double
            var pT: Double; var flT: Double; var puT: Double; var mT: Double; var brT: Double
            var chCnt: Long
            synchronized(lock) {
                rT = tRain; wT = tWind; oT = tOcean; fT = tFire
                pT = tPad; flT = tFelt; puT = tPulse
                mT = if (tMuted) 0.0 else tMaster
                brT = tBreath; chCnt = tChimeCounter
                for (c in 0 until 4) tChords[c].copyInto(localChords[c])
                tFeltScale.copyInto(localScale)
            }

            if (chCnt != lastChime) {
                lastChime = chCnt
                chActive = true; chE1 = 0.34; chE2 = 0.16; chE3 = 0.08; chAtk = 0.0
                chP1 = 0.0; chP1b = 0.0; chP2 = 0.0; chP3 = 0.0
            }

            chordClock += frames * invSR
            if (chordClock >= 18.0) {
                chordClock -= 18.0
                chordIdx = (chordIdx + 1) % 4
            }
            val tc = localChords[chordIdx]

            var sumSq = 0.0
            var bRain = 0.0; var bWind = 0.0; var bOcean = 0.0; var bFire = 0.0
            var bPad = 0.0; var bFelt = 0.0; var bPulse = 0.0

            for (i in 0 until frames) {
                curRain += (rT - curRain) * smooth
                curWind += (wT - curWind) * smooth
                curOcean += (oT - curOcean) * smooth
                curFire += (fT - curFire) * smooth
                curPad += (pT - curPad) * smooth
                curFelt += (flT - curFelt) * smooth
                curPulse += (puT - curPulse) * smooth
                curMaster += (mT - curMaster) * smooth
                curBreath += (brT - curBreath) * bSmooth
                for (v in 0 until 4) curF[v] += (tc[v] - curF[v]) * fSmooth

                lfoTime += invSR
                val wL = rngL.nextUniform(); val wR = rngR.nextUniform()
                val pL = pinkL.process(wL); val pR = pinkR.process(wR)
                var dryL = 0.0; var dryR = 0.0; var revL = 0.0; var revR = 0.0

                if (curRain > 0.0005) {
                    rainLpL.process(pL * 0.72 + wL * 0.08, 3300.0, 0.7, sr)
                    rainLpR.process(pR * 0.72 + wR * 0.08, 3450.0, 0.7, sr)
                    if (rngL.nextUnit() < 0.00018 * (0.4 + curRain)) {
                        val freq = 920.0 + rngR.nextUnit() * 1650.0
                        val pan = 0.15 + rngL.nextUnit() * 0.7
                        when {
                            d1.env < 0.001 -> d1.trigger(freq, pan, sr)
                            d2.env < 0.001 -> d2.trigger(freq, pan, sr)
                            d3.env < 0.001 -> d3.trigger(freq, pan, sr)
                        }
                    }
                    d1.step(sr); d2.step(sr); d3.step(sr)
                    val drL = (d1.outL + d2.outL + d3.outL) * 0.42
                    val drR = (d1.outR + d2.outR + d3.outR) * 0.42
                    val g = curRain * 0.54
                    val sL = (rainLpL.lp + drL) * g; val sR = (rainLpR.lp + drR) * g
                    dryL += sL; dryR += sR; revL += drL * g * 0.75; revR += drR * g * 0.75
                    bRain += abs(sL) + abs(sR)
                }

                if (curWind > 0.0005) {
                    val gL = 0.5 + 0.5 * sin(lfoTime * 0.21 + 0.3 * sin(lfoTime * 0.07))
                    val gR = 0.5 + 0.5 * sin(lfoTime * 0.19 + 1.2 + 0.3 * sin(lfoTime * 0.06))
                    windBpL.process(pL, 230.0 + gL * 420.0, 3.4, sr)
                    windBpR.process(pR, 250.0 + gR * 440.0, 3.4, sr)
                    val sL = windBpL.bp * (0.45 + 0.55 * gL) * curWind * 0.52
                    val sR = windBpR.bp * (0.45 + 0.55 * gR) * curWind * 0.52
                    dryL += sL; dryR += sR; revL += sL * 0.25; revR += sR * 0.25
                    bWind += abs(sL) + abs(sR)
                }

                if (curOcean > 0.0005) {
                    val wave = (0.65 * (0.5 + 0.5 * sin(lfoTime * 0.52)) + 0.35 * (0.5 + 0.5 * sin(lfoTime * 0.31 + 2.1))).pow(1.55)
                    val cut = 180.0 + wave * 1250.0
                    oceanLpL.process(pL, cut, 0.8, sr); oceanLpR.process(pR, cut * 1.04, 0.8, sr)
                    val g = curOcean * (0.28 + 0.62 * wave) * 0.72
                    val sL = oceanLpL.lp * g; val sR = oceanLpR.lp * g
                    dryL += sL; dryR += sR; bOcean += abs(sL) + abs(sR)
                }

                if (curFire > 0.0005) {
                    fireLpL.process(pL, 145.0, 0.85, sr); fireLpR.process(pR, 155.0, 0.85, sr)
                    if (rngL.nextUnit() < 0.00042) emberL = 0.45 + rngL.nextUnit() * 0.85
                    if (rngR.nextUnit() < 0.00042) emberR = 0.45 + rngR.nextUnit() * 0.85
                    emberL *= 0.992; emberR *= 0.992
                    crackleHpL.process(wL * emberL, 2400.0, 1.6, sr)
                    crackleHpR.process(wR * emberR, 2600.0, 1.6, sr)
                    val fl = 0.82 + 0.18 * sin(lfoTime * 2.9 + sin(lfoTime * 6.3))
                    val g = curFire * 0.68
                    val sL = (fireLpL.lp * 1.15 * fl + crackleHpL.hp * 0.28) * g
                    val sR = (fireLpR.lp * 1.15 * fl + crackleHpR.hp * 0.28) * g
                    dryL += sL; dryR += sR; bFire += abs(sL) + abs(sR)
                }

                if (curPad > 0.0005) {
                    val detR = doubleArrayOf(0.35, -0.42, 0.51, -0.38)
                    for (v in 0 until 4) {
                        padPL[v] += twoPi * curF[v] * invSR
                        padPR[v] += twoPi * (curF[v] + detR[v]) * invSR
                        if (padPL[v] > twoPi) padPL[v] -= twoPi
                        if (padPR[v] > twoPi) padPR[v] -= twoPi
                    }
                    val br0 = 0.65 + 0.35 * sin(lfoTime * 0.17); val br1 = 0.65 + 0.35 * sin(lfoTime * 0.23 + 1.5)
                    val br2 = 0.60 + 0.40 * sin(lfoTime * 0.19 + 3.1); val br3 = 0.55 + 0.45 * sin(lfoTime * 0.13 + 4.4)
                    val rawL = (sin(padPL[0]) + 0.14 * sin(padPL[0] * 2.0)) * br0 + sin(padPL[1]) * 0.80 * br1 + sin(padPL[2]) * 0.58 * br2 + sin(padPL[3]) * 0.48 * br3
                    val rawR = (sin(padPR[0]) + 0.14 * sin(padPR[0] * 2.0)) * br0 + sin(padPR[1]) * 0.80 * br1 + sin(padPR[2]) * 0.58 * br2 + sin(padPR[3]) * 0.48 * br3
                    val cut = if (curBreath > 0.01) (420.0 + curBreath * 1450.0) else 1350.0
                    padLpL.process(rawL, cut, 0.75, sr); padLpR.process(rawR, cut, 0.75, sr)
                    val g = curPad * 0.105 * (if (curBreath > 0.01) (0.72 + 0.42 * curBreath) else 1.0)
                    val sL = padLpL.lp * g; val sR = padLpR.lp * g
                    dryL += sL * 0.72; dryR += sR * 0.72; revL += sL * 0.88; revR += sR * 0.88
                    bPad += abs(sL) + abs(sR)
                }

                if (curFelt > 0.0005) {
                    feltCd -= invSR
                    if (feltCd <= 0.0) {
                        feltCd = (2.1 + rngL.nextUnit() * 3.2) * (1.25 - 0.45 * curFelt)
                        val freq = localScale[rngR.nextIndex(8)]
                        val vel = 0.55 + rngL.nextUnit() * 0.45
                        val pan = 0.20 + rngR.nextUnit() * 0.60
                        when {
                            !fn1.active -> fn1.trigger(freq, vel, pan, sr)
                            !fn2.active -> fn2.trigger(freq, vel, pan, sr)
                            !fn3.active -> fn3.trigger(freq, vel, pan, sr)
                            !fn4.active -> fn4.trigger(freq, vel, pan, sr)
                        }
                    }
                }
                fn1.step(sr); fn2.step(sr); fn3.step(sr); fn4.step(sr)
                if (curFelt > 0.0005 || fn1.active || fn2.active || fn3.active || fn4.active) {
                    val fg = max(curFelt, 0.02) * 0.78
                    val fL = (fn1.outL + fn2.outL + fn3.outL + fn4.outL) * fg
                    val fR = (fn1.outR + fn2.outR + fn3.outR + fn4.outR) * fg
                    dryL += fL * 0.55; dryR += fR * 0.55; revL += fL * 1.15; revR += fR * 1.15
                    bFelt += abs(fL) + abs(fR)
                }

                if (curPulse > 0.0005) {
                    pulseCar += twoPi * (curF[0] * 1.5) * invSR
                    pulseMod += twoPi * 40.0 * invSR
                    if (pulseCar > twoPi) pulseCar -= twoPi; if (pulseMod > twoPi) pulseMod -= twoPi
                    val t = sin(pulseCar) * (0.65 + 0.35 * sin(pulseMod)) * (0.78 + 0.22 * sin(lfoTime * 0.35)) * curPulse * 0.082
                    dryL += t; dryR += t; bPulse += abs(t) * 2.0
                }

                var cL = 0.0; var cR = 0.0
                if (chActive) {
                    chAtk = min(1.0, chAtk + 1.0 / (sr * 0.025))
                    chP1 += twoPi * 396.0 * invSR; chP1b += twoPi * 397.4 * invSR
                    chP2 += twoPi * 792.0 * invSR; chP3 += twoPi * (396.0 * 2.996) * invSR
                    if (chP1 > twoPi) chP1 -= twoPi; if (chP1b > twoPi) chP1b -= twoPi
                    if (chP2 > twoPi) chP2 -= twoPi; if (chP3 > twoPi) chP3 -= twoPi
                    val cg = max(0.40, curMaster)
                    cL = (sin(chP1) * chE1 + sin(chP2) * chE2 + sin(chP3) * chE3) * chAtk * cg
                    cR = (sin(chP1b) * chE1 + sin(chP2 + 0.4) * chE2 + sin(chP3 + 0.8) * chE3) * chAtk * cg
                    chE1 *= chDec1; chE2 *= chDec2; chE3 *= chDec3
                    if (chE1 < 0.0001) chActive = false
                }

                val inRevL = revL * curMaster + cL * 0.85
                val inRevR = revR * curMaster + cR * 0.85
                val send = (inRevL + inRevR) * 0.11
                var wAccL = 0.0; var wAccR = 0.0
                for (k in 0 until combsL.size) {
                    wAccL += combsL[k].process(send + inRevL * 0.05, 0.84, 0.36)
                    wAccR += combsR[k].process(send + inRevR * 0.05, 0.84, 0.36)
                }
                for (k in 0 until apL.size) {
                    wAccL = apL[k].process(wAccL)
                    wAccR = apR[k].process(wAccR)
                }

                val outL = tanh((dryL * curMaster + cL * 0.75 + wAccL * 0.52) * 1.12) * 0.88
                val outR = tanh((dryR * curMaster + cR * 0.75 + wAccR * 0.52) * 1.12) * 0.88

                interleaved[i * 2] = outL.toFloat()
                interleaved[i * 2 + 1] = outR.toFloat()
                sumSq += (outL * outL + outR * outR) * 0.5
            }

            val invN = 1.0 / frames
            val rms = min(1.0, sqrt(sumSq * invN) * 3.2)
            val sc = invN * 2.4 * curMaster
            synchronized(lock) {
                outRms = rms
                outBands[0] = min(1.0, bRain * sc)
                outBands[1] = min(1.0, bWind * sc)
                outBands[2] = min(1.0, bOcean * sc)
                outBands[3] = min(1.0, bFire * sc)
                outBands[4] = min(1.0, bPad * sc * 1.8)
                outBands[5] = min(1.0, bFelt * sc * 3.2)
                outBands[6] = min(1.0, bPulse * sc * 2.5)
            }

            track.write(interleaved, 0, interleaved.size, AudioTrack.WRITE_BLOCKING)
        }
    }
}
