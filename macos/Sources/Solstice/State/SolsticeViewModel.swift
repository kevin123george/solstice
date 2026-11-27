import AppKit
import Foundation
import Observation
import SwiftUI
import UserNotifications

@Observable
@MainActor
final class SolsticeViewModel {
    // Navigation & Chrome
    var selectedTab: StudioTab = .focus {
        didSet {
            isShowingSettings = false
            if selectedTab != .focus {
                isZenChromeHidden = false
            }
        }
    }
    var isShowingSettings: Bool = false {
        didSet {
            if isShowingSettings {
                isZenChromeHidden = false
                autoCompactTask?.cancel()
            } else {
                scheduleAutoCompactIfEligible()
            }
        }
    }
    var isCompactFloatMode: Bool = false
    var isTranslucentGlass: Bool = false {
        didSet { persistPreferences() }
    }
    var backdropOpacity: Double = 0.52 {
        didSet { persistPreferences() }
    }
    var desktopBlurEnabled: Bool = true {
        didSet { persistPreferences() }
    }
    var atmosphereIntensity: Double = 1.0 {
        didSet { persistPreferences() }
    }
    var zenAutoFadeEnabled: Bool = true {
        didSet {
            if !zenAutoFadeEnabled { isZenChromeHidden = false }
            persistPreferences()
        }
    }
    var autoCompactEnabled: Bool = true {
        didSet {
            persistPreferences()
            if autoCompactEnabled {
                scheduleAutoCompactIfEligible()
            } else {
                autoCompactTask?.cancel()
            }
        }
    }
    var autoCompactOnlyWhileRunning: Bool = false {
        didSet {
            persistPreferences()
            scheduleAutoCompactIfEligible()
        }
    }
    var autoCompactDelaySeconds: Double = 10.0 {
        didSet {
            persistPreferences()
            scheduleAutoCompactIfEligible()
        }
    }
    var compactCorner: CompactCorner = .bottomRight {
        didSet {
            persistPreferences()
            if isCompactFloatMode {
                configureMainWindow(compact: true)
            }
        }
    }
    var compactCornerPadding: Double = 36.0 {
        didSet {
            persistPreferences()
            if isCompactFloatMode {
                configureMainWindow(compact: true)
            }
        }
    }
    var compactAlwaysOnTop: Bool = true {
        didSet {
            persistPreferences()
            if isCompactFloatMode {
                configureMainWindow(compact: true)
            }
        }
    }
    var compactAllSpaces: Bool = true {
        didSet {
            persistPreferences()
            if isCompactFloatMode {
                configureMainWindow(compact: true)
            }
        }
    }
    var compactOpaqueMode: Bool = true {
        didSet { persistPreferences() }
    }

    // Ambient Clock & Opt-In Live Weather
    var showAmbientClock: Bool = true {
        didSet { persistPreferences() }
    }
    var weatherEnabled: Bool = false {
        didSet {
            persistPreferences()
            if weatherEnabled {
                startWeatherLoop()
            } else {
                weatherLoopTask?.cancel()
                weatherLoopTask = nil
                weatherError = nil
            }
        }
    }
    var weatherCityOverride: String = "" {
        didSet { persistPreferences() }
    }
    var weatherUseFahrenheit: Bool = false {
        didSet { persistPreferences() }
    }
    var syncAtmosphereToWeather: Bool = false {
        didSet {
            persistPreferences()
            if syncAtmosphereToWeather, let snap = weatherSnapshot, snap.suggestedAtmosphereID != atmosphereID {
                selectAtmosphere(snap.suggestedAtmosphereID)
            }
        }
    }
    var weatherSnapshot: WeatherSnapshot?
    var isLoadingWeather: Bool = false
    var weatherError: String?
    var isZenChromeHidden: Bool = false
    var isParkThoughtOverlayVisible: Bool = false {
        didSet {
            if isParkThoughtOverlayVisible {
                isZenChromeHidden = false
                autoCompactTask?.cancel()
            } else {
                scheduleAutoCompactIfEligible()
            }
        }
    }
    var isPopoverOpen: Bool = false {
        didSet {
            if isPopoverOpen {
                autoCompactTask?.cancel()
            } else {
                scheduleAutoCompactIfEligible()
            }
        }
    }

    // Atmosphere & Sound
    var atmosphereID: AtmosphereID = .kyotoRain
    var mix: SoundMix = Atmosphere.forID(.kyotoRain).defaultMix
    var masterVolume: Double = 0.72
    var isSoundPlaying: Bool = true
    var liveAudioLevel: Double = 0.0
    var channelLevels: [Double] = Array(repeating: 0.0, count: 7)
    var savedMixPresets: [SavedMixPreset] = []

    // Focus Timer
    var preset: FocusPreset = .pomodoro
    var totalSeconds: Int = 25 * 60
    var remainingSeconds: Int = 25 * 60
    var elapsedOpenSeconds: Int = 0
    var isTimerRunning: Bool = false
    var autoBreakEnabled: Bool = true {
        didSet { persistPreferences() }
    }
    var pauseSoundWithTimer: Bool = true {
        didSet { persistPreferences() }
    }
    var intention: String = ""
    var showCompletionCelebration: Bool = false
    var lastCompletedIntention: String = ""
    var suggestedBreakReady: Bool = false

    // Parked Thoughts ("Park a Thought" ⌘K)
    var parkedThoughts: [ParkedThought] = []

    // Breathing Sanctuary
    var breathingPattern: BreathingPattern = .calm478
    var isBreathingActive: Bool = false
    var breathingStartDate: Date = Date()

    // Session History
    var sessions: [FocusSessionRecord] = []

    // Internals
    private let audioEngine = SoundscapeEngine()
    private let persistence = SessionPersistence()
    private var timerTask: Task<Void, Never>?
    private var meterTask: Task<Void, Never>?
    private var zenIdleTask: Task<Void, Never>?
    private var autoCompactTask: Task<Void, Never>?
    private var weatherLoopTask: Task<Void, Never>?
    private var savedExpandedFrame: NSRect?
    private var lastBreathAudioValue: Double = -1.0
    private var soundPausedByTimer: Bool = false

    var atmosphere: Atmosphere {
        Atmosphere.forID(atmosphereID)
    }

    var unresolvedThoughts: [ParkedThought] {
        parkedThoughts.filter { !$0.isResolved }
    }

    var hasOnlySampleSessions: Bool {
        !sessions.isEmpty && sessions.allSatisfy(\.isSample)
    }

    var progress: Double {
        if preset.isStopwatch {
            return Double(elapsedOpenSeconds % 3600) / 3600.0
        }
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - (Double(remainingSeconds) / Double(totalSeconds))
    }

    var displayTimeString: String {
        let secs = preset.isStopwatch ? elapsedOpenSeconds : remainingSeconds
        let mins = secs / 60
        let rem = secs % 60
        return String(format: "%02d:%02d", mins, rem)
    }

    var menuBarLabel: String {
        if isTimerRunning {
            return displayTimeString
        }
        return ""
    }

    var todayFocusedMinutes: Int {
        let cal = Calendar.current
        return sessions
            .filter { cal.isDateInToday($0.completedAt) }
            .reduce(0) { $0 + $1.durationMinutes }
    }

    var currentStreakDays: Int {
        let cal = Calendar.current
        let uniqueDays = Set(sessions.map { cal.startOfDay(for: $0.completedAt) })
        guard !uniqueDays.isEmpty else { return 0 }
        var streak = 0
        var checkDay = cal.startOfDay(for: Date())
        if !uniqueDays.contains(checkDay),
           let yesterday = cal.date(byAdding: .day, value: -1, to: checkDay),
           uniqueDays.contains(yesterday) {
            checkDay = yesterday
        }
        while uniqueDays.contains(checkDay) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: checkDay) else { break }
            checkDay = prev
        }
        return streak
    }

    struct DayStat: Identifiable {
        let id: Date
        let label: String
        let minutes: Int
        let isToday: Bool
    }

    var lastSevenDaysStats: [DayStat] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"

        return (0..<7).reversed().compactMap { offset in
            guard let day = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let mins = sessions
                .filter { cal.isDate($0.completedAt, inSameDayAs: day) }
                .reduce(0) { $0 + $1.durationMinutes }
            return DayStat(
                id: day,
                label: formatter.string(from: day),
                minutes: mins,
                isToday: offset == 0
            )
        }
    }

    struct HeatmapCell: Identifiable {
        let id: Date
        let minutes: Int
        let level: Int // 0...4
        let isToday: Bool
    }

    /// 12-week (84-day) calm consistency grid, ordered oldest to newest.
    var consistencyHeatmap: [HeatmapCell] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var minutesByDay: [Date: Int] = [:]
        for s in sessions {
            let d = cal.startOfDay(for: s.completedAt)
            minutesByDay[d, default: 0] += s.durationMinutes
        }

        return (0..<84).reversed().compactMap { offset in
            guard let day = cal.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let mins = minutesByDay[day] ?? 0
            let level: Int = switch mins {
            case 0: 0
            case 1..<25: 1
            case 25..<60: 2
            case 60..<110: 3
            default: 4
            }
            return HeatmapCell(id: day, minutes: mins, level: level, isToday: offset == 0)
        }
    }

    init() {
        let prefs = persistence.loadPreferences()
        self.atmosphereID = prefs.atmosphereID
        self.mix = prefs.mix
        self.masterVolume = prefs.masterVolume
        self.isSoundPlaying = prefs.isSoundPlaying
        self.isTranslucentGlass = prefs.isTranslucentGlass
        self.backdropOpacity = prefs.backdropOpacity
        self.desktopBlurEnabled = prefs.desktopBlurEnabled
        self.atmosphereIntensity = prefs.atmosphereIntensity
        self.autoBreakEnabled = prefs.autoBreakEnabled
        self.pauseSoundWithTimer = prefs.pauseSoundWithTimer
        self.zenAutoFadeEnabled = prefs.zenAutoFadeEnabled
        self.autoCompactEnabled = prefs.autoCompactEnabled
        self.autoCompactOnlyWhileRunning = prefs.autoCompactOnlyWhileRunning
        self.autoCompactDelaySeconds = prefs.autoCompactDelaySeconds
        self.compactCorner = prefs.compactCorner
        self.compactCornerPadding = prefs.compactCornerPadding
        self.compactAlwaysOnTop = prefs.compactAlwaysOnTop
        self.compactAllSpaces = prefs.compactAllSpaces
        self.compactOpaqueMode = prefs.compactOpaqueMode
        self.showAmbientClock = prefs.showAmbientClock
        self.weatherEnabled = prefs.weatherEnabled
        self.weatherCityOverride = prefs.weatherCityOverride
        self.weatherUseFahrenheit = prefs.weatherUseFahrenheit
        self.syncAtmosphereToWeather = prefs.syncAtmosphereToWeather
        self.savedMixPresets = prefs.savedMixPresets
        self.parkedThoughts = prefs.parkedThoughts
        self.sessions = persistence.loadSessions()

        syncAudio()
        startMeterLoop()
        requestNotificationPermissionIfBundled()
        scheduleAutoCompactIfEligible()
        if weatherEnabled && !CommandLine.arguments.contains("--export-screenshots") {
            startWeatherLoop()
        }
    }

    // MARK: - Persistence

    private func persistPreferences() {
        var prefs = SolsticePreferences()
        prefs.atmosphereID = atmosphereID
        prefs.mix = mix
        prefs.masterVolume = masterVolume
        prefs.isSoundPlaying = isSoundPlaying
        prefs.isTranslucentGlass = isTranslucentGlass
        prefs.backdropOpacity = backdropOpacity
        prefs.desktopBlurEnabled = desktopBlurEnabled
        prefs.atmosphereIntensity = atmosphereIntensity
        prefs.autoBreakEnabled = autoBreakEnabled
        prefs.pauseSoundWithTimer = pauseSoundWithTimer
        prefs.zenAutoFadeEnabled = zenAutoFadeEnabled
        prefs.autoCompactEnabled = autoCompactEnabled
        prefs.autoCompactOnlyWhileRunning = autoCompactOnlyWhileRunning
        prefs.autoCompactDelaySeconds = autoCompactDelaySeconds
        prefs.compactCorner = compactCorner
        prefs.compactCornerPadding = compactCornerPadding
        prefs.compactAlwaysOnTop = compactAlwaysOnTop
        prefs.compactAllSpaces = compactAllSpaces
        prefs.compactOpaqueMode = compactOpaqueMode
        prefs.showAmbientClock = showAmbientClock
        prefs.weatherEnabled = weatherEnabled
        prefs.weatherCityOverride = weatherCityOverride
        prefs.weatherUseFahrenheit = weatherUseFahrenheit
        prefs.syncAtmosphereToWeather = syncAtmosphereToWeather
        prefs.savedMixPresets = savedMixPresets
        prefs.parkedThoughts = parkedThoughts
        persistence.savePreferences(prefs)
    }

    func toggleTranslucentGlass() {
        withAnimation(.easeInOut(duration: 0.28)) {
            if isTranslucentGlass {
                isTranslucentGlass = false
            } else {
                if backdropOpacity >= 0.99 {
                    backdropOpacity = 0.45
                }
                isTranslucentGlass = true
            }
        }
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func setBackdropOpacity(_ value: Double) {
        let clamped = min(1.0, max(0.08, value))
        backdropOpacity = clamped
        if clamped < 0.99 && !isTranslucentGlass {
            isTranslucentGlass = true
        }
    }

    func adjustBackdropOpacity(by delta: Double) {
        let current = isTranslucentGlass ? backdropOpacity : 1.0
        let next = min(1.0, max(0.08, (current + delta).rounded(toPlaces: 2)))
        backdropOpacity = next
        isTranslucentGlass = next < 0.99
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func applyOpacityPreset(opacity: Double, blur: Bool) {
        withAnimation(.easeInOut(duration: 0.3)) {
            backdropOpacity = opacity
            desktopBlurEnabled = blur
            isTranslucentGlass = opacity < 0.99
        }
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    // MARK: - Zen Auto-Fade & Auto-Compact Inactivity

    func notifyPointerActivity() {
        if isZenChromeHidden {
            withAnimation(.easeOut(duration: 0.35)) {
                isZenChromeHidden = false
            }
        }
        scheduleZenFadeIfEligible()
        scheduleAutoCompactIfEligible()
    }

    func notifyPointerExitedWindow() {
        scheduleAutoCompactIfEligible(delaySeconds: max(4.0, autoCompactDelaySeconds * 0.75))
    }

    func scheduleAutoCompactIfEligible(delaySeconds: Double? = nil) {
        autoCompactTask?.cancel()
        guard autoCompactEnabled,
              (!autoCompactOnlyWhileRunning || isTimerRunning),
              !isCompactFloatMode,
              !isShowingSettings,
              !isParkThoughtOverlayVisible,
              !isPopoverOpen,
              !CommandLine.arguments.contains("--export-screenshots")
        else { return }

        let waitSecs = delaySeconds ?? autoCompactDelaySeconds
        autoCompactTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(waitSecs))
            guard !Task.isCancelled, let self else { return }
            guard self.autoCompactEnabled,
                  (!self.autoCompactOnlyWhileRunning || self.isTimerRunning),
                  !self.isCompactFloatMode,
                  !self.isShowingSettings,
                  !self.isParkThoughtOverlayVisible,
                  !self.isPopoverOpen
            else { return }
            if let window = self.mainWindow(), window.firstResponder is NSTextView {
                self.scheduleAutoCompactIfEligible(delaySeconds: self.autoCompactDelaySeconds)
                return
            }
            self.enterCompactMode()
        }
    }

    func scheduleZenFadeIfEligible() {
        zenIdleTask?.cancel()
        guard zenAutoFadeEnabled,
              isTimerRunning,
              selectedTab == .focus,
              !isCompactFloatMode,
              !isParkThoughtOverlayVisible
        else {
            if isZenChromeHidden {
                withAnimation(.easeOut(duration: 0.3)) {
                    isZenChromeHidden = false
                }
            }
            return
        }

        zenIdleTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4.2))
            guard !Task.isCancelled, let self else { return }
            guard self.zenAutoFadeEnabled,
                  self.isTimerRunning,
                  self.selectedTab == .focus,
                  !self.isCompactFloatMode,
                  !self.isParkThoughtOverlayVisible
            else { return }

            withAnimation(.easeInOut(duration: 0.95)) {
                self.isZenChromeHidden = true
            }
        }
    }

    // MARK: - Atmosphere & Sound Controls

    func selectAtmosphere(_ id: AtmosphereID, applyDefaultMix: Bool = true) {
        withAnimation(.easeInOut(duration: 0.65)) {
            atmosphereID = id
            if applyDefaultMix {
                mix = Atmosphere.forID(id).defaultMix
            }
        }
        syncAudio()
        persistPreferences()
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func value(for channel: SoundChannel) -> Double {
        switch channel {
        case .rain: mix.rain
        case .wind: mix.wind
        case .ocean: mix.ocean
        case .fire: mix.fire
        case .pad: mix.pad
        case .felt: mix.felt
        case .pulse: mix.pulse
        }
    }

    func setValue(_ value: Double, for channel: SoundChannel) {
        let clamped = min(1.0, max(0.0, value))
        switch channel {
        case .rain: mix.rain = clamped
        case .wind: mix.wind = clamped
        case .ocean: mix.ocean = clamped
        case .fire: mix.fire = clamped
        case .pad: mix.pad = clamped
        case .felt: mix.felt = clamped
        case .pulse: mix.pulse = clamped
        }
        if !isSoundPlaying && clamped > 0.02 {
            isSoundPlaying = true
        }
        syncAudio()
        persistPreferences()
    }

    func setMasterVolume(_ value: Double) {
        let clamped = min(1.0, max(0.0, value))
        masterVolume = clamped
        if !isSoundPlaying && clamped > 0.01 {
            isSoundPlaying = true
            soundPausedByTimer = false
        }
        syncAudio()
        persistPreferences()
    }

    func toggleSound() {
        isSoundPlaying.toggle()
        soundPausedByTimer = false
        syncAudio()
        persistPreferences()
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }

    func resetMixToAtmosphere() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            mix = atmosphere.defaultMix
        }
        syncAudio()
        persistPreferences()
    }

    func saveCurrentMixPreset(name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let newPreset = SavedMixPreset(name: trimmed, atmosphereID: atmosphereID, mix: mix)
        savedMixPresets.insert(newPreset, at: 0)
        persistPreferences()
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }

    func applySavedMixPreset(_ preset: SavedMixPreset) {
        withAnimation(.easeInOut(duration: 0.55)) {
            atmosphereID = preset.atmosphereID
            mix = preset.mix
        }
        if !isSoundPlaying {
            isSoundPlaying = true
        }
        syncAudio()
        persistPreferences()
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func deleteSavedMixPreset(_ id: UUID) {
        savedMixPresets.removeAll { $0.id == id }
        persistPreferences()
    }

    func previewChime() {
        audioEngine.playChime()
    }

    private func syncAudio(breathModulation: Double = 0.0) {
        audioEngine.update(
            mix: mix,
            masterVolume: masterVolume,
            isMuted: !isSoundPlaying,
            atmosphere: atmosphere,
            breathModulation: breathModulation
        )
    }

    private func startMeterLoop() {
        meterTask?.cancel()
        meterTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(55))
                guard let self else { break }
                let levels = self.audioEngine.currentAudioLevels()
                self.liveAudioLevel = self.liveAudioLevel * 0.65 + levels.rms * 0.35
                self.channelLevels = levels.channels

                // Keep breath-synced audio filter modulation in lockstep with BreatheView
                let targetBreath = self.isBreathingActive ? self.currentBreathScale(now: Date()) : 0.0
                if abs(targetBreath - self.lastBreathAudioValue) > 0.012 {
                    self.lastBreathAudioValue = targetBreath
                    self.syncAudio(breathModulation: targetBreath)
                }
            }
        }
    }

    // MARK: - Parked Thoughts ("Park a Note")

    func addParkedThought(_ text: String, tag: ThoughtTag = .note) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        parkedThoughts.insert(ParkedThought(text: trimmed, tag: tag), at: 0)
        persistPreferences()
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }

    func promoteThoughtToIntention(_ thought: ParkedThought) {
        intention = thought.text
        withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
            isShowingSettings = false
            selectedTab = .focus
            isParkThoughtOverlayVisible = false
        }
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func copyThoughtToClipboard(_ thought: ParkedThought) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(thought.text, forType: .string)
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func toggleThoughtResolved(_ id: UUID) {
        guard let idx = parkedThoughts.firstIndex(where: { $0.id == id }) else { return }
        parkedThoughts[idx].isResolved.toggle()
        persistPreferences()
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func deleteParkedThought(_ id: UUID) {
        parkedThoughts.removeAll { $0.id == id }
        persistPreferences()
    }

    func clearResolvedThoughts() {
        parkedThoughts.removeAll { $0.isResolved }
        persistPreferences()
    }

    // MARK: - Focus Timer Controls

    func selectPreset(_ newPreset: FocusPreset) {
        stopTimer()
        preset = newPreset
        showCompletionCelebration = false
        suggestedBreakReady = false
        if newPreset.isStopwatch {
            elapsedOpenSeconds = 0
            totalSeconds = 0
            remainingSeconds = 0
        } else {
            totalSeconds = newPreset.defaultMinutes * 60
            remainingSeconds = totalSeconds
        }
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func setDurationMinutes(_ minutes: Int) {
        let clamped = min(90, max(1, minutes))
        if preset.isStopwatch {
            preset = .pomodoro
        }
        totalSeconds = clamped * 60
        remainingSeconds = totalSeconds
        showCompletionCelebration = false
        suggestedBreakReady = false
    }

    func toggleTimer() {
        if isTimerRunning {
            pauseTimer()
        } else {
            startTimer()
        }
    }

    func startTimer() {
        guard !isTimerRunning else { return }
        if !preset.isStopwatch && remainingSeconds <= 0 {
            remainingSeconds = max(60, totalSeconds)
        }
        showCompletionCelebration = false
        suggestedBreakReady = false
        isTimerRunning = true
        if pauseSoundWithTimer && soundPausedByTimer {
            isSoundPlaying = true
            soundPausedByTimer = false
            syncAudio()
        }
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        scheduleZenFadeIfEligible()

        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self, self.isTimerRunning else { break }
                self.tickSecond()
            }
        }
    }

    func pauseTimer() {
        let wasRunning = isTimerRunning
        isTimerRunning = false
        timerTask?.cancel()
        timerTask = nil
        zenIdleTask?.cancel()
        if wasRunning && pauseSoundWithTimer && isSoundPlaying {
            isSoundPlaying = false
            soundPausedByTimer = true
            syncAudio()
        }
        if isZenChromeHidden {
            withAnimation(.easeOut(duration: 0.35)) {
                isZenChromeHidden = false
            }
        }
    }

    func stopTimer() {
        pauseTimer()
    }

    func resetTimer() {
        pauseTimer()
        showCompletionCelebration = false
        suggestedBreakReady = false
        if preset.isStopwatch {
            elapsedOpenSeconds = 0
        } else {
            remainingSeconds = totalSeconds
        }
    }

    func startSuggestedBreak() {
        selectPreset(.shortBreak)
        startTimer()
    }

    func completeSessionEarly() {
        let elapsed = preset.isStopwatch ? elapsedOpenSeconds : (totalSeconds - remainingSeconds)
        pauseTimer()
        if elapsed >= 30 {
            recordCompletedSession(durationSeconds: elapsed)
        }
        audioEngine.playChime()
        resetTimer()
    }

    private func tickSecond() {
        if preset.isStopwatch {
            elapsedOpenSeconds += 1
        } else {
            if remainingSeconds > 1 {
                remainingSeconds -= 1
            } else {
                remainingSeconds = 0
                pauseTimer()
                recordCompletedSession(durationSeconds: totalSeconds)
                audioEngine.playChime()
                sendCompletionNotification()
                withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                    showCompletionCelebration = true
                    if autoBreakEnabled && preset != .shortBreak {
                        suggestedBreakReady = true
                    }
                }
            }
        }
    }

    private func recordCompletedSession(durationSeconds: Int) {
        let trimmed = intention.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = trimmed.isEmpty ? "\(preset.title) Session" : trimmed
        lastCompletedIntention = title

        // Cleanly clear welcome sample data once the user records their first real session
        if hasOnlySampleSessions {
            sessions = []
        }

        let record = FocusSessionRecord(
            intention: title,
            durationSeconds: durationSeconds,
            atmosphereID: atmosphereID,
            presetTitle: preset.title,
            completedAt: Date(),
            isSample: false
        )
        sessions.insert(record, at: 0)
        persistence.saveSessions(sessions)
    }

    func clearHistory() {
        sessions = []
        persistence.saveSessions(sessions)
    }

    // MARK: - Notifications

    private func requestNotificationPermissionIfBundled() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func sendCompletionNotification() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let content = UNMutableNotificationContent()
        content.title = "Solstice · \(preset.title) Complete"
        let thoughtNote = unresolvedThoughts.isEmpty
            ? "Take a breath before your next block."
            : "You parked \(unresolvedThoughts.count) thought\(unresolvedThoughts.count == 1 ? "" : "s") to review."
        content.body = "\(lastCompletedIntention) — \(thoughtNote)"
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }

    // MARK: - Breathing Sanctuary

    func toggleBreathing() {
        if isBreathingActive {
            isBreathingActive = false
            syncAudio(breathModulation: 0.0)
        } else {
            breathingStartDate = Date()
            isBreathingActive = true
        }
    }

    func selectBreathingPattern(_ pattern: BreathingPattern) {
        breathingPattern = pattern
        breathingStartDate = Date()
    }

    func currentBreathScale(now: Date) -> Double {
        let elapsed = max(0, now.timeIntervalSince(breathingStartDate))
        let cycleDur = breathingPattern.cycleDuration
        var inCycle = elapsed.truncatingRemainder(dividingBy: cycleDur)
        let phases = breathingPattern.phases
        var prevTarget = phases.last?.targetScale ?? 0.34

        for phase in phases {
            if inCycle <= phase.duration {
                let u = max(0, min(1, inCycle / phase.duration))
                let eased = 0.5 - 0.5 * cos(u * .pi)
                return prevTarget + (phase.targetScale - prevTarget) * eased
            }
            inCycle -= phase.duration
            prevTarget = phase.targetScale
        }
        return 0.34
    }

    // MARK: - Compact Floating Mode (Anchored to Bottom-Left Corner)

    private func mainWindow() -> NSWindow? {
        NSApp.windows.first(where: { $0.identifier?.rawValue == "solstice-main" || $0.title == "Solstice" || $0.canBecomeMain })
    }

    func enterCompactMode() {
        guard !isCompactFloatMode else { return }
        autoCompactTask?.cancel()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
            isCompactFloatMode = true
            isZenChromeHidden = false
            isParkThoughtOverlayVisible = false
        }
        configureMainWindow(compact: true)
    }

    func exitCompactMode() {
        guard isCompactFloatMode else { return }
        withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) {
            isCompactFloatMode = false
        }
        configureMainWindow(compact: false)
        scheduleAutoCompactIfEligible()
    }

    func previewCompactFloatFromSettings() {
        isShowingSettings = false
        enterCompactMode()
    }

    func toggleCompactMode() {
        if isCompactFloatMode {
            exitCompactMode()
        } else {
            enterCompactMode()
        }
    }

    func configureMainWindow(compact: Bool) {
        guard let window = mainWindow() else { return }
        let visibleFrame = (window.screen ?? NSScreen.main)?.visibleFrame
            ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        if compact {
            if window.frame.width >= 600 && window.frame.height >= 450 {
                savedExpandedFrame = window.frame
            }
            let newSize = NSSize(width: 356, height: 106)
            let pad = CGFloat(compactCornerPadding)
            let cornerOrigin = compactOrigin(for: newSize, in: visibleFrame, padding: pad)
            let targetFrame = NSRect(origin: cornerOrigin, size: newSize)
            window.level = compactAlwaysOnTop ? .floating : .normal
            if compactAllSpaces {
                window.collectionBehavior.insert(.canJoinAllSpaces)
            } else {
                window.collectionBehavior.remove(.canJoinAllSpaces)
            }
            window.minSize = newSize
            window.maxSize = NSSize(width: 440, height: 132)
            window.setFrame(targetFrame, display: true, animate: true)

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                guard self.isCompactFloatMode else { return }
                let currentSize = window.frame.size
                let adjustedOrigin = self.compactOrigin(for: currentSize, in: visibleFrame, padding: pad)
                if abs(window.frame.origin.x - adjustedOrigin.x) > 1 || abs(window.frame.origin.y - adjustedOrigin.y) > 1 {
                    window.setFrameOrigin(adjustedOrigin)
                }
            }
        } else {
            let restoredSize = savedExpandedFrame?.size ?? NSSize(width: 940, height: 680)
            let clampedSize = NSSize(
                width: max(880, restoredSize.width),
                height: max(620, restoredSize.height)
            )
            let targetOrigin: NSPoint
            if let saved = savedExpandedFrame {
                targetOrigin = NSPoint(
                    x: min(max(visibleFrame.minX + 20, saved.origin.x), visibleFrame.maxX - clampedSize.width - 20),
                    y: min(max(visibleFrame.minY + 20, saved.origin.y), visibleFrame.maxY - clampedSize.height - 20)
                )
            } else {
                targetOrigin = NSPoint(
                    x: visibleFrame.midX - clampedSize.width / 2,
                    y: visibleFrame.midY - clampedSize.height / 2
                )
            }
            window.level = .normal
            window.collectionBehavior.remove(.canJoinAllSpaces)
            window.minSize = NSSize(width: 880, height: 620)
            window.maxSize = NSSize(width: 1800, height: 1400)
            window.setFrame(NSRect(origin: targetOrigin, size: clampedSize), display: true, animate: true)
        }
    }

    private func compactOrigin(for size: NSSize, in visibleFrame: NSRect, padding: CGFloat) -> NSPoint {
        let bottomPad = padding + 8
        let midX = visibleFrame.midX - size.width / 2
        switch compactCorner {
        case .topLeft:
            return NSPoint(x: visibleFrame.minX + padding, y: visibleFrame.maxY - size.height - padding)
        case .topCenter:
            return NSPoint(x: midX, y: visibleFrame.maxY - size.height - padding)
        case .topRight:
            return NSPoint(x: visibleFrame.maxX - size.width - padding, y: visibleFrame.maxY - size.height - padding)
        case .bottomLeft:
            return NSPoint(x: visibleFrame.minX + padding, y: visibleFrame.minY + bottomPad)
        case .bottomCenter:
            return NSPoint(x: midX, y: visibleFrame.minY + bottomPad)
        case .bottomRight:
            return NSPoint(x: visibleFrame.maxX - size.width - padding, y: visibleFrame.minY + bottomPad)
        }
    }

    // MARK: - Opt-In Live Weather

    func applyWeatherCity(_ city: String) {
        weatherCityOverride = city.trimmingCharacters(in: .whitespacesAndNewlines)
        if !weatherEnabled {
            weatherEnabled = true
        } else {
            refreshWeather()
        }
    }

    func refreshWeather() {
        guard weatherEnabled else { return }
        let city = weatherCityOverride
        isLoadingWeather = true
        weatherError = nil
        Task { [weak self] in
            do {
                let snap = try await WeatherService.fetchWeather(cityOverride: city)
                guard let self, self.weatherEnabled else { return }
                self.weatherSnapshot = snap
                self.isLoadingWeather = false
                self.weatherError = nil
                if self.syncAtmosphereToWeather && snap.suggestedAtmosphereID != self.atmosphereID {
                    self.selectAtmosphere(snap.suggestedAtmosphereID)
                }
            } catch {
                guard let self else { return }
                self.isLoadingWeather = false
                self.weatherError = error.localizedDescription
            }
        }
    }

    private func startWeatherLoop() {
        weatherLoopTask?.cancel()
        guard !CommandLine.arguments.contains("--export-screenshots") else { return }
        refreshWeather()
        weatherLoopTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(20 * 60))
                guard !Task.isCancelled, let self, self.weatherEnabled else { break }
                self.refreshWeather()
            }
        }
    }

    func revealDataFolderInFinder() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let folder = appSupport.appendingPathComponent("Solstice", isDirectory: true)
        NSWorkspace.shared.open(folder)
    }

    func showMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "solstice-main" || $0.canBecomeMain }) {
            window.makeKeyAndOrderFront(nil)
        }
    }
}

private extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let p = pow(10.0, Double(places))
        return (self * p).rounded() / p
    }
}
