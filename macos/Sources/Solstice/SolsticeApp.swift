import AppKit
import SwiftUI

final class SolsticeAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        if CommandLine.arguments.contains("--export-screenshots") {
            NSApp.setActivationPolicy(.accessory)
            return
        }
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            for window in sender.windows where window.canBecomeMain {
                window.makeKeyAndOrderFront(nil)
            }
        }
        sender.activate(ignoringOtherApps: true)
        return true
    }
}

@main
struct SolsticeApp: App {
    @NSApplicationDelegateAdaptor(SolsticeAppDelegate.self) private var appDelegate
    @State private var vm = SolsticeViewModel()

    var body: some Scene {
        WindowGroup("Solstice", id: "main") {
            MainView(vm: vm)
                .frame(minWidth: vm.isCompactFloatMode ? 356 : 880, minHeight: vm.isCompactFloatMode ? 106 : 620)
                .onAppear {
                    _ = ScreenshotExporter.runIfRequested(vm: vm)
                }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 940, height: 680)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("Studio Preferences…") {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        if vm.isCompactFloatMode {
                            vm.exitCompactMode()
                        }
                        vm.isShowingSettings.toggle()
                    }
                }
                .keyboardShortcut(",", modifiers: .command)
            }

            CommandMenu("Studio") {
                Button(vm.isTimerRunning ? "Pause Focus" : "Begin Focus") {
                    vm.toggleTimer()
                }
                .keyboardShortcut("p", modifiers: .command)

                Button("Reset Timer") {
                    vm.resetTimer()
                }
                .keyboardShortcut("r", modifiers: .command)

                Button("Park a Thought") {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        vm.isParkThoughtOverlayVisible.toggle()
                    }
                }
                .keyboardShortcut("k", modifiers: .command)

                Divider()

                Button(vm.isSoundPlaying ? "Mute Soundscape" : "Unmute Soundscape") {
                    vm.toggleSound()
                }
                .keyboardShortcut("m", modifiers: .command)

                Button("Ring Singing Bowl") {
                    vm.previewChime()
                }
                .keyboardShortcut("b", modifiers: [.command, .shift])

                Divider()

                Toggle("Translucent Desktop Glass", isOn: Binding(
                    get: { vm.isTranslucentGlass },
                    set: { newValue in
                        if newValue != vm.isTranslucentGlass {
                            vm.toggleTranslucentGlass()
                        }
                    }
                ))
                    .keyboardShortcut("g", modifiers: .command)

                Button("More Transparent") {
                    vm.adjustBackdropOpacity(by: -0.10)
                }
                .keyboardShortcut("[", modifiers: .command)

                Button("More Opaque") {
                    vm.adjustBackdropOpacity(by: 0.10)
                }
                .keyboardShortcut("]", modifiers: .command)

                Toggle("Zen Auto-Fade While Focused", isOn: $vm.zenAutoFadeEnabled)
                    .keyboardShortcut("z", modifiers: [.command, .shift])

                Toggle("Auto-Compact When Idle", isOn: $vm.autoCompactEnabled)

                Toggle("Suggest Break After Focus", isOn: $vm.autoBreakEnabled)

                Button(vm.isCompactFloatMode ? "Expand Full Studio" : "Compact Floating Mode") {
                    vm.toggleCompactMode()
                }
                .keyboardShortcut("f", modifiers: [.command, .shift])

                Divider()

                ForEach(Array(StudioTab.allCases.enumerated()), id: \.element.id) { idx, tab in
                    Button("Show \(tab.title)") {
                        vm.selectedTab = tab
                    }
                    .keyboardShortcut(KeyEquivalent(Character("\(idx + 1)")), modifiers: .command)
                }
            }

            CommandMenu("Atmospheres") {
                ForEach(Atmosphere.all) { atm in
                    Button(atm.name) {
                        vm.selectAtmosphere(atm.id)
                    }
                    .keyboardShortcut(atm.shortcutKey, modifiers: [.command, .option])
                }
            }
        }

        // Native macOS Rich Glass Menu Bar Companion
        MenuBarExtra {
            MenuBarPopoverView(vm: vm)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: vm.isSoundPlaying ? "sun.horizon.fill" : "sun.horizon")
                if !vm.menuBarLabel.isEmpty {
                    Text(vm.menuBarLabel)
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
