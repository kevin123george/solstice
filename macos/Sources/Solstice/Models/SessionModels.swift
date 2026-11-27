import Foundation

enum StudioTab: String, CaseIterable, Identifiable, Sendable {
    case focus
    case sound
    case breathe
    case journal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: "Focus"
        case .sound: "Soundscape"
        case .breathe: "Breathe"
        case .journal: "Rhythm"
        }
    }

    var icon: String {
        switch self {
        case .focus: "timer"
        case .sound: "slider.vertical.3"
        case .breathe: "wind"
        case .journal: "chart.bar.fill"
        }
    }
}

enum CompactCorner: String, CaseIterable, Identifiable, Codable, Sendable {
    case topLeft
    case topCenter
    case topRight
    case bottomLeft
    case bottomCenter
    case bottomRight

    var id: String { rawValue }

    var title: String {
        switch self {
        case .topLeft: "Top Left"
        case .topCenter: "Top Center"
        case .topRight: "Top Right"
        case .bottomLeft: "Bottom Left"
        case .bottomCenter: "Bottom Center"
        case .bottomRight: "Bottom Right"
        }
    }

    var shortLabel: String {
        switch self {
        case .topLeft: "TL"
        case .topCenter: "TC"
        case .topRight: "TR"
        case .bottomLeft: "BL"
        case .bottomCenter: "BC"
        case .bottomRight: "BR"
        }
    }
}

enum FocusPreset: String, CaseIterable, Identifiable, Sendable {
    case pomodoro
    case deepWork
    case shortBreak
    case openFlow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pomodoro: "Focus"
        case .deepWork: "Deep Work"
        case .shortBreak: "Rest"
        case .openFlow: "Open Flow"
        }
    }

    var defaultMinutes: Int {
        switch self {
        case .pomodoro: 25
        case .deepWork: 50
        case .shortBreak: 5
        case .openFlow: 0
        }
    }

    var isStopwatch: Bool {
        self == .openFlow
    }
}

enum BreathingPattern: String, CaseIterable, Identifiable, Sendable {
    case calm478
    case box4444
    case resonant55

    var id: String { rawValue }

    var title: String {
        switch self {
        case .calm478: "Calm 4 · 7 · 8"
        case .box4444: "Box 4 · 4 · 4 · 4"
        case .resonant55: "Resonant 5 · 5"
        }
    }

    var subtitle: String {
        switch self {
        case .calm478: "Unwind nervous system"
        case .box4444: "Steady tactical clarity"
        case .resonant55: "Balanced heart coherence"
        }
    }

    struct Phase: Sendable {
        let label: String
        let duration: Double
        let targetScale: Double
    }

    var phases: [Phase] {
        switch self {
        case .calm478:
            [
                Phase(label: "Inhale softly", duration: 4.0, targetScale: 1.0),
                Phase(label: "Hold gently", duration: 7.0, targetScale: 1.0),
                Phase(label: "Exhale completely", duration: 8.0, targetScale: 0.34)
            ]
        case .box4444:
            [
                Phase(label: "Inhale", duration: 4.0, targetScale: 1.0),
                Phase(label: "Hold", duration: 4.0, targetScale: 1.0),
                Phase(label: "Exhale", duration: 4.0, targetScale: 0.34),
                Phase(label: "Rest empty", duration: 4.0, targetScale: 0.34)
            ]
        case .resonant55:
            [
                Phase(label: "Breathe in", duration: 5.5, targetScale: 1.0),
                Phase(label: "Breathe out", duration: 5.5, targetScale: 0.34)
            ]
        }
    }

    var cycleDuration: Double {
        phases.reduce(0) { $0 + $1.duration }
    }
}

struct FocusSessionRecord: Identifiable, Codable, Sendable {
    let id: UUID
    let intention: String
    let durationSeconds: Int
    let atmosphereID: AtmosphereID
    let presetTitle: String
    let completedAt: Date
    var isSample: Bool

    init(
        id: UUID = UUID(),
        intention: String,
        durationSeconds: Int,
        atmosphereID: AtmosphereID,
        presetTitle: String,
        completedAt: Date = Date(),
        isSample: Bool = false
    ) {
        self.id = id
        self.intention = intention
        self.durationSeconds = durationSeconds
        self.atmosphereID = atmosphereID
        self.presetTitle = presetTitle
        self.completedAt = completedAt
        self.isSample = isSample
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        intention = try c.decode(String.self, forKey: .intention)
        durationSeconds = try c.decode(Int.self, forKey: .durationSeconds)
        atmosphereID = try c.decode(AtmosphereID.self, forKey: .atmosphereID)
        presetTitle = try c.decode(String.self, forKey: .presetTitle)
        completedAt = try c.decode(Date.self, forKey: .completedAt)
        isSample = try c.decodeIfPresent(Bool.self, forKey: .isSample) ?? false
    }

    var durationMinutes: Int {
        max(1, Int((Double(durationSeconds) / 60.0).rounded()))
    }
}

enum ThoughtTag: String, CaseIterable, Identifiable, Codable, Sendable {
    case note
    case idea
    case task
    case later

    var id: String { rawValue }

    var title: String {
        switch self {
        case .note: "Note"
        case .idea: "Idea"
        case .task: "Task"
        case .later: "Later"
        }
    }

    var icon: String {
        switch self {
        case .note: "note.text"
        case .idea: "lightbulb"
        case .task: "checkmark.circle"
        case .later: "clock"
        }
    }
}

struct ParkedThought: Identifiable, Codable, Sendable {
    let id: UUID
    var text: String
    var isResolved: Bool
    var tag: ThoughtTag
    let createdAt: Date

    init(
        id: UUID = UUID(),
        text: String,
        isResolved: Bool = false,
        tag: ThoughtTag = .note,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.text = text
        self.isResolved = isResolved
        self.tag = tag
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        text = try c.decode(String.self, forKey: .text)
        isResolved = try c.decodeIfPresent(Bool.self, forKey: .isResolved) ?? false
        tag = try c.decodeIfPresent(ThoughtTag.self, forKey: .tag) ?? .note
        createdAt = try c.decode(Date.self, forKey: .createdAt)
    }
}

struct SavedMixPreset: Identifiable, Codable, Sendable {
    let id: UUID
    var name: String
    var atmosphereID: AtmosphereID
    var mix: SoundMix

    init(id: UUID = UUID(), name: String, atmosphereID: AtmosphereID, mix: SoundMix) {
        self.id = id
        self.name = name
        self.atmosphereID = atmosphereID
        self.mix = mix
    }
}

struct SolsticePreferences: Codable, Sendable {
    var atmosphereID: AtmosphereID = .kyotoRain
    var mix: SoundMix = Atmosphere.forID(.kyotoRain).defaultMix
    var masterVolume: Double = 0.72
    var isSoundPlaying: Bool = true
    var isTranslucentGlass: Bool = false
    var backdropOpacity: Double = 0.52
    var desktopBlurEnabled: Bool = true
    var atmosphereIntensity: Double = 1.0
    var autoBreakEnabled: Bool = true
    var pauseSoundWithTimer: Bool = true
    var zenAutoFadeEnabled: Bool = true
    var autoCompactEnabled: Bool = true
    var autoCompactOnlyWhileRunning: Bool = false
    var autoCompactDelaySeconds: Double = 10.0
    var compactCorner: CompactCorner = .bottomRight
    var compactCornerPadding: Double = 36.0
    var compactAlwaysOnTop: Bool = true
    var compactAllSpaces: Bool = true
    var compactOpaqueMode: Bool = true
    var showAmbientClock: Bool = true
    var weatherEnabled: Bool = false
    var weatherCityOverride: String = ""
    var weatherUseFahrenheit: Bool = false
    var syncAtmosphereToWeather: Bool = false
    var savedMixPresets: [SavedMixPreset] = []
    var parkedThoughts: [ParkedThought] = []

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        atmosphereID = try c.decodeIfPresent(AtmosphereID.self, forKey: .atmosphereID) ?? .kyotoRain
        mix = try c.decodeIfPresent(SoundMix.self, forKey: .mix) ?? Atmosphere.forID(atmosphereID).defaultMix
        masterVolume = try c.decodeIfPresent(Double.self, forKey: .masterVolume) ?? 0.72
        isSoundPlaying = try c.decodeIfPresent(Bool.self, forKey: .isSoundPlaying) ?? true
        isTranslucentGlass = try c.decodeIfPresent(Bool.self, forKey: .isTranslucentGlass) ?? false
        backdropOpacity = try c.decodeIfPresent(Double.self, forKey: .backdropOpacity) ?? 0.52
        desktopBlurEnabled = try c.decodeIfPresent(Bool.self, forKey: .desktopBlurEnabled) ?? true
        atmosphereIntensity = try c.decodeIfPresent(Double.self, forKey: .atmosphereIntensity) ?? 1.0
        autoBreakEnabled = try c.decodeIfPresent(Bool.self, forKey: .autoBreakEnabled) ?? true
        pauseSoundWithTimer = try c.decodeIfPresent(Bool.self, forKey: .pauseSoundWithTimer) ?? true
        zenAutoFadeEnabled = try c.decodeIfPresent(Bool.self, forKey: .zenAutoFadeEnabled) ?? true
        autoCompactEnabled = try c.decodeIfPresent(Bool.self, forKey: .autoCompactEnabled) ?? true
        autoCompactOnlyWhileRunning = try c.decodeIfPresent(Bool.self, forKey: .autoCompactOnlyWhileRunning) ?? false
        autoCompactDelaySeconds = try c.decodeIfPresent(Double.self, forKey: .autoCompactDelaySeconds) ?? 10.0
        compactCorner = try c.decodeIfPresent(CompactCorner.self, forKey: .compactCorner) ?? .bottomRight
        compactCornerPadding = try c.decodeIfPresent(Double.self, forKey: .compactCornerPadding) ?? 36.0
        compactAlwaysOnTop = try c.decodeIfPresent(Bool.self, forKey: .compactAlwaysOnTop) ?? true
        compactAllSpaces = try c.decodeIfPresent(Bool.self, forKey: .compactAllSpaces) ?? true
        compactOpaqueMode = try c.decodeIfPresent(Bool.self, forKey: .compactOpaqueMode) ?? true
        showAmbientClock = try c.decodeIfPresent(Bool.self, forKey: .showAmbientClock) ?? true
        weatherEnabled = try c.decodeIfPresent(Bool.self, forKey: .weatherEnabled) ?? false
        weatherCityOverride = try c.decodeIfPresent(String.self, forKey: .weatherCityOverride) ?? ""
        weatherUseFahrenheit = try c.decodeIfPresent(Bool.self, forKey: .weatherUseFahrenheit) ?? false
        syncAtmosphereToWeather = try c.decodeIfPresent(Bool.self, forKey: .syncAtmosphereToWeather) ?? false
        savedMixPresets = try c.decodeIfPresent([SavedMixPreset].self, forKey: .savedMixPresets) ?? []
        parkedThoughts = try c.decodeIfPresent([ParkedThought].self, forKey: .parkedThoughts) ?? []
    }
}

final class SessionPersistence: Sendable {
    private let sessionsURL: URL
    private let prefsURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let folder = appSupport.appendingPathComponent("Solstice", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        self.sessionsURL = folder.appendingPathComponent("sessions.json")
        self.prefsURL = folder.appendingPathComponent("preferences.json")
    }

    func loadSessions() -> [FocusSessionRecord] {
        guard let data = try? Data(contentsOf: sessionsURL) else {
            return Self.seedWelcomeSessions()
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([FocusSessionRecord].self, from: data)) ?? []
    }

    func saveSessions(_ records: [FocusSessionRecord]) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(records) else { return }
        try? data.write(to: sessionsURL, options: .atomic)
    }

    func loadPreferences() -> SolsticePreferences {
        guard let data = try? Data(contentsOf: prefsURL) else {
            return SolsticePreferences()
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(SolsticePreferences.self, from: data)) ?? SolsticePreferences()
    }

    func savePreferences(_ prefs: SolsticePreferences) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(prefs) else { return }
        try? data.write(to: prefsURL, options: .atomic)
    }

    private static func seedWelcomeSessions() -> [FocusSessionRecord] {
        let now = Date()
        let cal = Calendar.current
        func daysAgo(_ d: Int, hour: Int) -> Date {
            let base = cal.date(byAdding: .day, value: -d, to: now) ?? now
            return cal.date(bySettingHour: hour, minute: 20, second: 0, of: base) ?? base
        }
        return [
            FocusSessionRecord(
                intention: "Morning creative deep dive",
                durationSeconds: 25 * 60,
                atmosphereID: .alpineDawn,
                presetTitle: "Focus",
                completedAt: daysAgo(0, hour: 9),
                isSample: true
            ),
            FocusSessionRecord(
                intention: "System architecture notes",
                durationSeconds: 50 * 60,
                atmosphereID: .kyotoRain,
                presetTitle: "Deep Work",
                completedAt: daysAgo(1, hour: 14),
                isSample: true
            ),
            FocusSessionRecord(
                intention: "Reading & synthesis",
                durationSeconds: 30 * 60,
                atmosphereID: .midnightCabin,
                presetTitle: "Focus",
                completedAt: daysAgo(2, hour: 20),
                isSample: true
            ),
            FocusSessionRecord(
                intention: "Interface polish pass",
                durationSeconds: 45 * 60,
                atmosphereID: .nordicCoast,
                presetTitle: "Deep Work",
                completedAt: daysAgo(3, hour: 11),
                isSample: true
            )
        ]
    }
}
