import AppKit
import SwiftUI

/// Headless Retina screenshot exporter triggered only when launched with `--export-screenshots <dir>`.
@MainActor
enum ScreenshotExporter {
    static func runIfRequested(vm: SolsticeViewModel) -> Bool {
        let args = CommandLine.arguments
        guard let idx = args.firstIndex(of: "--export-screenshots"),
              args.indices.contains(idx + 1)
        else { return false }

        let outDir = URL(fileURLWithPath: args[idx + 1], isDirectory: true)
        try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

        Task { @MainActor in
            await exportAll(vm: vm, to: outDir)
            NSApp.terminate(nil)
        }
        return true
    }

    private static func exportAll(vm: SolsticeViewModel, to dir: URL) async {
        let shots: [(String, StudioTab, AtmosphereID, String)] = [
            ("macos-focus.png", .focus, .orbitalDrift, "Designing Solstice architecture"),
            ("macos-soundscape.png", .sound, .kyotoRain, ""),
            ("macos-breathe.png", .breathe, .alpineDawn, ""),
            ("macos-rhythm.png", .journal, .midnightCabin, "")
        ]

        // Populate rich showcase sessions in-memory only (not saved to disk) if history is empty
        let originalSessions = vm.sessions
        if vm.sessions.isEmpty {
            let now = Date()
            let cal = Calendar.current
            func ago(_ d: Int, h: Int) -> Date {
                let base = cal.date(byAdding: .day, value: -d, to: now) ?? now
                return cal.date(bySettingHour: h, minute: 15, second: 0, of: base) ?? base
            }
            vm.sessions = [
                FocusSessionRecord(intention: "Liquid Glass shader polish", durationSeconds: 50 * 60, atmosphereID: .orbitalDrift, presetTitle: "Deep Work", completedAt: ago(0, h: 10)),
                FocusSessionRecord(intention: "Procedural reverb tuning", durationSeconds: 25 * 60, atmosphereID: .kyotoRain, presetTitle: "Focus", completedAt: ago(0, h: 14)),
                FocusSessionRecord(intention: "Architecture notes & spec", durationSeconds: 45 * 60, atmosphereID: .midnightCabin, presetTitle: "Deep Work", completedAt: ago(1, h: 16)),
                FocusSessionRecord(intention: "Morning reading & synthesis", durationSeconds: 30 * 60, atmosphereID: .alpineDawn, presetTitle: "Focus", completedAt: ago(2, h: 9)),
                FocusSessionRecord(intention: "Mobile DSP bridge tests", durationSeconds: 50 * 60, atmosphereID: .nordicCoast, presetTitle: "Deep Work", completedAt: ago(3, h: 11)),
                FocusSessionRecord(intention: "Icon & typography review", durationSeconds: 35 * 60, atmosphereID: .kyotoRain, presetTitle: "Focus", completedAt: ago(5, h: 15)),
                FocusSessionRecord(intention: "Weekly reflection block", durationSeconds: 40 * 60, atmosphereID: .alpineDawn, presetTitle: "Focus", completedAt: ago(6, h: 18)),
                FocusSessionRecord(intention: "Deep research sprint", durationSeconds: 60 * 60, atmosphereID: .orbitalDrift, presetTitle: "Deep Work", completedAt: ago(9, h: 13)),
                FocusSessionRecord(intention: "Acoustic mix presets", durationSeconds: 35 * 60, atmosphereID: .midnightCabin, presetTitle: "Focus", completedAt: ago(12, h: 20)),
                FocusSessionRecord(intention: "Design system audit", durationSeconds: 50 * 60, atmosphereID: .nordicCoast, presetTitle: "Deep Work", completedAt: ago(16, h: 10))
            ]
        }

        let size = NSSize(width: 940, height: 680)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .clear
        window.isOpaque = false
        window.appearance = NSAppearance(named: .darkAqua)

        let hosting = NSHostingView(rootView: MainView(vm: vm).frame(width: size.width, height: size.height))
        hosting.frame = NSRect(origin: .zero, size: size)
        window.contentView = hosting
        window.orderBack(nil)

        vm.isSoundPlaying = false
        vm.isTranslucentGlass = false

        for (filename, tab, atmID, intention) in shots {
            withTransaction(Transaction(animation: nil)) {
                vm.isShowingSettings = false
                vm.selectedTab = tab
                vm.atmosphereID = atmID
                vm.mix = Atmosphere.forID(atmID).defaultMix
                vm.intention = intention
            }
            hosting.needsLayout = true
            hosting.layoutSubtreeIfNeeded()
            // Wait long enough for any implicit transitions to fully settle
            try? await Task.sleep(for: .milliseconds(900))

            if let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) {
                hosting.cacheDisplay(in: hosting.bounds, to: rep)
                if let png = rep.representation(using: .png, properties: [:]) {
                    try? png.write(to: dir.appendingPathComponent(filename), options: .atomic)
                }
            }
        }

        // Also export Studio Preferences screenshot with sample weather preview (in-memory only)
        let savedWeatherEnabled = vm.weatherEnabled
        let savedWeatherSnapshot = vm.weatherSnapshot
        withTransaction(Transaction(animation: nil)) {
            vm.atmosphereID = .kyotoRain
            vm.mix = Atmosphere.forID(.kyotoRain).defaultMix
            vm.weatherEnabled = true
            vm.weatherSnapshot = WeatherSnapshot(
                temperatureCelsius: 14,
                weatherCode: 53,
                isDay: false,
                cityName: "Kyoto",
                fetchedAt: Date()
            )
            vm.isShowingSettings = true
        }
        hosting.needsLayout = true
        hosting.layoutSubtreeIfNeeded()
        try? await Task.sleep(for: .milliseconds(900))
        if let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) {
            hosting.cacheDisplay(in: hosting.bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: dir.appendingPathComponent("macos-settings.png"), options: .atomic)
            }
        }
        vm.isShowingSettings = false

        // Export Park a Note overlay screenshot (with rich sample notes in-memory only)
        let savedThoughts = vm.parkedThoughts
        withTransaction(Transaction(animation: nil)) {
            vm.selectedTab = .focus
            vm.atmosphereID = .kyotoRain
            vm.parkedThoughts = [
                ParkedThought(text: "Review mobile audio buffer latency on older Android devices", tag: .task, createdAt: Date().addingTimeInterval(-180)),
                ParkedThought(text: "Explore soft vinyl dust crackle layer for Midnight Cabin", tag: .idea, createdAt: Date().addingTimeInterval(-1400)),
                ParkedThought(text: "Send design system preview link after deep work block", isResolved: true, tag: .later, createdAt: Date().addingTimeInterval(-3900))
            ]
            vm.isParkThoughtOverlayVisible = true
        }
        hosting.needsLayout = true
        hosting.layoutSubtreeIfNeeded()
        try? await Task.sleep(for: .milliseconds(700))
        if let rep = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) {
            hosting.cacheDisplay(in: hosting.bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: dir.appendingPathComponent("macos-park-note.png"), options: .atomic)
            }
        }
        vm.isParkThoughtOverlayVisible = false
        vm.parkedThoughts = savedThoughts

        // Also export Compact Float screenshot (356x106) with subtle time, weather, and volume popover orb
        let compactSize = NSSize(width: 356, height: 106)
        let compactWindow = NSWindow(
            contentRect: NSRect(origin: .zero, size: compactSize),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        compactWindow.titleVisibility = .hidden
        compactWindow.titlebarAppearsTransparent = true
        compactWindow.backgroundColor = .clear
        compactWindow.isOpaque = false
        compactWindow.appearance = NSAppearance(named: .darkAqua)

        withTransaction(Transaction(animation: nil)) {
            vm.isCompactFloatMode = true
            vm.isSoundPlaying = true
            vm.masterVolume = 0.72
            vm.atmosphereID = .kyotoRain
            vm.intention = "Alpine Dawn"
        }
        let compactHost = NSHostingView(rootView: MainView(vm: vm).frame(width: compactSize.width, height: compactSize.height))
        compactHost.frame = NSRect(origin: .zero, size: compactSize)
        compactWindow.contentView = compactHost
        compactWindow.orderBack(nil)
        compactHost.needsLayout = true
        compactHost.layoutSubtreeIfNeeded()
        try? await Task.sleep(for: .milliseconds(700))
        if let rep = compactHost.bitmapImageRepForCachingDisplay(in: compactHost.bounds) {
            compactHost.cacheDisplay(in: compactHost.bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: dir.appendingPathComponent("macos-compact.png"), options: .atomic)
            }
        }
        vm.isCompactFloatMode = false
        vm.weatherEnabled = savedWeatherEnabled
        vm.weatherSnapshot = savedWeatherSnapshot

        vm.sessions = originalSessions
    }
}
