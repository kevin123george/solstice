import SwiftUI

enum AtmosphereID: String, CaseIterable, Identifiable, Codable, Sendable {
    case kyotoRain
    case alpineDawn
    case midnightCabin
    case nordicCoast
    case orbitalDrift

    var id: String { rawValue }
}

struct SoundMix: Equatable, Codable, Sendable {
    var rain: Double
    var wind: Double
    var ocean: Double
    var fire: Double
    var pad: Double
    var felt: Double
    var pulse: Double

    static let silent = SoundMix(rain: 0, wind: 0, ocean: 0, fire: 0, pad: 0, felt: 0, pulse: 0)

    init(
        rain: Double = 0,
        wind: Double = 0,
        ocean: Double = 0,
        fire: Double = 0,
        pad: Double = 0,
        felt: Double = 0,
        pulse: Double = 0
    ) {
        self.rain = rain
        self.wind = wind
        self.ocean = ocean
        self.fire = fire
        self.pad = pad
        self.felt = felt
        self.pulse = pulse
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        rain = try c.decodeIfPresent(Double.self, forKey: .rain) ?? 0
        wind = try c.decodeIfPresent(Double.self, forKey: .wind) ?? 0
        ocean = try c.decodeIfPresent(Double.self, forKey: .ocean) ?? 0
        fire = try c.decodeIfPresent(Double.self, forKey: .fire) ?? 0
        pad = try c.decodeIfPresent(Double.self, forKey: .pad) ?? 0
        felt = try c.decodeIfPresent(Double.self, forKey: .felt) ?? 0
        pulse = try c.decodeIfPresent(Double.self, forKey: .pulse) ?? 0
    }
}

enum SoundChannel: String, CaseIterable, Identifiable, Sendable {
    case rain
    case wind
    case ocean
    case fire
    case pad
    case felt
    case pulse

    var id: String { rawValue }

    var title: String {
        switch self {
        case .rain: "Rain"
        case .wind: "Wind"
        case .ocean: "Ocean"
        case .fire: "Hearth"
        case .pad: "Harmonic"
        case .felt: "Felt Notes"
        case .pulse: "Focus Pulse"
        }
    }

    var subtitle: String {
        switch self {
        case .rain: "Glass patter & drops"
        case .wind: "High alpine breeze"
        case .ocean: "Slow tidal swell"
        case .fire: "Warm cedar embers"
        case .pad: "Evolving ambient chord"
        case .felt: "Sparse felt piano"
        case .pulse: "Subtle 40Hz clarity"
        }
    }

    var icon: String {
        switch self {
        case .rain: "cloud.rain.fill"
        case .wind: "wind"
        case .ocean: "water.waves"
        case .fire: "flame.fill"
        case .pad: "waveform.path.ecg"
        case .felt: "pianokeys"
        case .pulse: "sparkles"
        }
    }
}

struct Atmosphere: Identifiable, Sendable {
    let id: AtmosphereID
    let name: String
    let tagline: String
    let icon: String
    let shortcutKey: KeyEquivalent
    let baseTop: Color
    let baseMid: Color
    let baseBottom: Color
    let accent: Color
    let secondaryAccent: Color
    let glowColor: Color
    /// 4-chord ambient progression (each chord has 4 voices in Hz) that evolves smoothly over time.
    let chordProgression: [[Double]]
    /// Pentatonic scale notes (Hz) for the sparse generative Felt Piano / Chimes channel.
    let feltScale: [Double]
    let defaultMix: SoundMix

    var chordFrequencies: [Double] {
        chordProgression.first ?? [146.83, 220.00, 329.63, 349.23]
    }

    static let all: [Atmosphere] = [
        Atmosphere(
            id: .kyotoRain,
            name: "Kyoto Rain",
            tagline: "Slate glass, warm lantern mist",
            icon: "cloud.rain.fill",
            shortcutKey: "1",
            baseTop: Color(red: 0.06, green: 0.09, blue: 0.14),
            baseMid: Color(red: 0.10, green: 0.15, blue: 0.22),
            baseBottom: Color(red: 0.05, green: 0.07, blue: 0.11),
            accent: Color(red: 0.56, green: 0.80, blue: 0.96),
            secondaryAccent: Color(red: 0.96, green: 0.74, blue: 0.44),
            glowColor: Color(red: 0.42, green: 0.68, blue: 0.92),
            // Dm9 → Bbmaj7 → Gm9 → Asus4
            chordProgression: [
                [146.83, 220.00, 329.63, 349.23],
                [116.54, 220.00, 293.66, 349.23],
                [196.00, 233.08, 293.66, 349.23],
                [110.00, 220.00, 293.66, 329.63]
            ],
            feltScale: [293.66, 349.23, 392.00, 440.00, 523.25, 587.33, 659.25, 880.00],
            defaultMix: SoundMix(rain: 0.68, wind: 0.20, ocean: 0.0, fire: 0.0, pad: 0.34, felt: 0.38, pulse: 0.0)
        ),
        Atmosphere(
            id: .alpineDawn,
            name: "Alpine Dawn",
            tagline: "Rose gold over glacier air",
            icon: "sunrise.fill",
            shortcutKey: "2",
            baseTop: Color(red: 0.13, green: 0.11, blue: 0.20),
            baseMid: Color(red: 0.24, green: 0.16, blue: 0.24),
            baseBottom: Color(red: 0.10, green: 0.09, blue: 0.15),
            accent: Color(red: 0.98, green: 0.75, blue: 0.58),
            secondaryAccent: Color(red: 0.76, green: 0.68, blue: 0.98),
            glowColor: Color(red: 0.97, green: 0.60, blue: 0.48),
            // Fmaj9 → Dm11 → Bbmaj9 → C6/9
            chordProgression: [
                [174.61, 261.63, 392.00, 440.00],
                [146.83, 261.63, 349.23, 440.00],
                [116.54, 261.63, 293.66, 349.23],
                [130.81, 220.00, 293.66, 392.00]
            ],
            feltScale: [349.23, 392.00, 440.00, 523.25, 587.33, 698.46, 783.99, 880.00],
            defaultMix: SoundMix(rain: 0.0, wind: 0.48, ocean: 0.0, fire: 0.0, pad: 0.46, felt: 0.44, pulse: 0.12)
        ),
        Atmosphere(
            id: .midnightCabin,
            name: "Midnight Cabin",
            tagline: "Smoked cedar & hearth embers",
            icon: "flame.fill",
            shortcutKey: "3",
            baseTop: Color(red: 0.11, green: 0.07, blue: 0.06),
            baseMid: Color(red: 0.19, green: 0.11, blue: 0.08),
            baseBottom: Color(red: 0.07, green: 0.05, blue: 0.04),
            accent: Color(red: 0.99, green: 0.64, blue: 0.34),
            secondaryAccent: Color(red: 0.96, green: 0.84, blue: 0.58),
            glowColor: Color(red: 0.95, green: 0.45, blue: 0.18),
            // Cmaj9 → Am9 → Fmaj7 → G6
            chordProgression: [
                [130.81, 196.00, 293.66, 329.63],
                [110.00, 196.00, 246.94, 329.63],
                [174.61, 220.00, 261.63, 329.63],
                [196.00, 246.94, 293.66, 329.63]
            ],
            feltScale: [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33, 659.25],
            defaultMix: SoundMix(rain: 0.22, wind: 0.10, ocean: 0.0, fire: 0.74, pad: 0.26, felt: 0.30, pulse: 0.0)
        ),
        Atmosphere(
            id: .nordicCoast,
            name: "Nordic Coast",
            tagline: "Deep fjord swell & sea mist",
            icon: "water.waves",
            shortcutKey: "4",
            baseTop: Color(red: 0.04, green: 0.11, blue: 0.14),
            baseMid: Color(red: 0.07, green: 0.19, blue: 0.22),
            baseBottom: Color(red: 0.03, green: 0.08, blue: 0.11),
            accent: Color(red: 0.45, green: 0.88, blue: 0.82),
            secondaryAccent: Color(red: 0.62, green: 0.84, blue: 0.96),
            glowColor: Color(red: 0.28, green: 0.74, blue: 0.72),
            // Em11 → Cmaj9 → Gmaj9 → Dsus2
            chordProgression: [
                [164.81, 246.94, 369.99, 440.00],
                [130.81, 246.94, 293.66, 392.00],
                [196.00, 246.94, 369.99, 440.00],
                [146.83, 220.00, 329.63, 369.99]
            ],
            feltScale: [329.63, 369.99, 392.00, 493.88, 587.33, 659.25, 739.99, 987.77],
            defaultMix: SoundMix(rain: 0.0, wind: 0.28, ocean: 0.76, fire: 0.0, pad: 0.32, felt: 0.26, pulse: 0.0)
        ),
        Atmosphere(
            id: .orbitalDrift,
            name: "Orbital Drift",
            tagline: "Starlight & aurora stillness",
            icon: "sparkles",
            shortcutKey: "5",
            baseTop: Color(red: 0.05, green: 0.05, blue: 0.12),
            baseMid: Color(red: 0.10, green: 0.08, blue: 0.22),
            baseBottom: Color(red: 0.04, green: 0.04, blue: 0.09),
            accent: Color(red: 0.68, green: 0.60, blue: 1.00),
            secondaryAccent: Color(red: 0.36, green: 0.92, blue: 0.86),
            glowColor: Color(red: 0.56, green: 0.44, blue: 0.98),
            // Aadd9 → F#m11 → Dmaj9 → E6sus4
            chordProgression: [
                [110.00, 164.81, 246.94, 277.18],
                [185.00, 220.00, 246.94, 329.63],
                [146.83, 220.00, 277.18, 329.63],
                [164.81, 220.00, 246.94, 329.63]
            ],
            feltScale: [277.18, 329.63, 369.99, 440.00, 493.88, 554.37, 659.25, 880.00],
            defaultMix: SoundMix(rain: 0.0, wind: 0.16, ocean: 0.0, fire: 0.0, pad: 0.62, felt: 0.48, pulse: 0.32)
        )
    ]

    static func forID(_ id: AtmosphereID) -> Atmosphere {
        all.first { $0.id == id } ?? all[0]
    }
}
