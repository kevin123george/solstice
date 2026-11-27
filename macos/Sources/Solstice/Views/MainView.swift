import AppKit
import SwiftUI

struct MainView: View {
    @Bindable var vm: SolsticeViewModel
    @State private var hoveredAtmosphere: AtmosphereID?
    @State private var pointerLocation: CGPoint?
    @State private var isHoveringVolumePill = false

    var body: some View {
        ZStack {
            AtmosphericCanvasView(
                atmosphere: vm.atmosphere,
                audioLevel: vm.isSoundPlaying ? vm.liveAudioLevel : 0,
                isCompact: vm.isCompactFloatMode,
                isTranslucentGlass: vm.isTranslucentGlass,
                backdropOpacity: vm.backdropOpacity,
                desktopBlurEnabled: vm.desktopBlurEnabled,
                atmosphereIntensity: vm.atmosphereIntensity,
                pointerLocation: pointerLocation
            )

            if vm.isCompactFloatMode {
                CompactFloatView(vm: vm)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                fullStudioLayout
                    .transition(.opacity)
            }

            if vm.isParkThoughtOverlayVisible && !vm.isCompactFloatMode {
                ParkedThoughtOverlay(vm: vm)
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    .zIndex(20)
            }
        }
        .onContinuousHover { phase in
            switch phase {
            case .active(let location):
                pointerLocation = location
                vm.notifyPointerActivity()
            case .ended:
                pointerLocation = nil
                vm.notifyPointerExitedWindow()
            }
        }
        .background(WindowChromeConfigurator())
        .preferredColorScheme(.dark)
        .animation(.easeInOut(duration: 0.45), value: vm.atmosphereID)
        .animation(.easeInOut(duration: 0.25), value: vm.isParkThoughtOverlayVisible)
    }

    private var fullStudioLayout: some View {
        VStack(spacing: 0) {
            topNavigationBar
                .padding(.top, 12)
                .padding(.horizontal, 22)
                .opacity(vm.isZenChromeHidden ? 0.0 : 1.0)
                .allowsHitTesting(!vm.isZenChromeHidden)

            Spacer(minLength: 6)

            Group {
                if vm.isShowingSettings {
                    SettingsView(vm: vm)
                } else {
                    switch vm.selectedTab {
                    case .focus:
                        FocusTimerView(vm: vm)
                    case .sound:
                        SoundscapeMixerView(vm: vm)
                    case .breathe:
                        BreatheView(vm: vm)
                    case .journal:
                        JournalView(vm: vm)
                    }
                }
            }
            .padding(.horizontal, 24)
            .layoutPriority(1)
            .transition(.opacity.combined(with: .scale(scale: 0.985)))
            .animation(.easeInOut(duration: 0.24), value: vm.selectedTab)
            .animation(.easeInOut(duration: 0.24), value: vm.isShowingSettings)

            Spacer(minLength: 8)

            atmosphereDock
                .padding(.bottom, 16)
                .padding(.horizontal, 22)
                .opacity(vm.isZenChromeHidden ? 0.0 : 1.0)
                .allowsHitTesting(!vm.isZenChromeHidden)
        }
    }

    private var topNavigationBar: some View {
        HStack(spacing: 12) {
            // Editorial Serif Brand + Glowing Celestial Pearl (clear of macOS traffic lights)
            HStack(spacing: 9) {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white, vm.atmosphere.accent, vm.atmosphere.secondaryAccent],
                            center: UnitPoint(x: 0.32, y: 0.32),
                            startRadius: 0,
                            endRadius: 8
                        )
                    )
                    .frame(width: 12, height: 12)
                    .shadow(color: vm.atmosphere.accent.opacity(0.85), radius: 8)

                Text("Solstice")
                    .font(.system(size: 16.5, weight: .regular, design: .serif))
                    .foregroundStyle(Color.white.opacity(0.94))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)

                if vm.showAmbientClock || (vm.weatherEnabled && vm.weatherSnapshot != nil) {
                    ambientClockWeatherStrip
                }
            }
            .padding(.leading, 56)

            Spacer()

            // Sculptural Liquid Glass Navigation Capsule (4 serene primary tabs)
            HStack(spacing: 4) {
                ForEach(StudioTab.allCases) { tab in
                    let selected = !vm.isShowingSettings && vm.selectedTab == tab
                    Button {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                            vm.isShowingSettings = false
                            vm.selectedTab = tab
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 11.5, weight: .medium))
                            Text(tab.title)
                                .font(.system(size: 12, weight: selected ? .semibold : .regular))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .foregroundStyle(selected ? Color.white : Color.white.opacity(0.48))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6.5)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [vm.atmosphere.accent.opacity(0.24), vm.atmosphere.accent.opacity(0.08)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.24)

            Spacer()

            // Right Minimal Glass Orbs: Acoustic Volume Pill + Desktop Glass + Compact Float + Settings
            HStack(spacing: 7) {
                HStack(spacing: 6) {
                    Button {
                        vm.toggleSound()
                    } label: {
                        MiniAcousticEqualizer(
                            isPlaying: vm.isSoundPlaying,
                            level: vm.liveAudioLevel,
                            accent: vm.atmosphere.accent
                        )
                        .frame(width: 18, height: 18)
                    }
                    .buttonStyle(.plain)
                    .help("Mute / Unmute Soundscape (⌘M)")

                    LiquidGlassVolumeScrubber(
                        value: vm.masterVolume,
                        isMuted: !vm.isSoundPlaying,
                        accent: vm.atmosphere.accent,
                        onChange: { vm.setMasterVolume($0) }
                    )
                    .frame(width: 52)
                }
                .padding(.horizontal, 10)
                .frame(height: 30)
                .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.15)
                .overlay(alignment: .bottom) {
                    if isHoveringVolumePill {
                        Text("\(Int(((vm.isSoundPlaying ? vm.masterVolume : 0) * 100).rounded()))%")
                            .font(.system(size: 9.5, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.white.opacity(0.86))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.45)
                            .offset(y: 19)
                            .allowsHitTesting(false)
                            .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    }
                }
                .onHover { hovering in
                    withAnimation(.easeOut(duration: 0.16)) {
                        isHoveringVolumePill = hovering
                    }
                }
                .help("Drag to adjust soundscape volume · Click icon to mute (⌘M)")

                Button {
                    vm.toggleTranslucentGlass()
                } label: {
                    Image(systemName: vm.isTranslucentGlass ? "square.on.square.intersection.dashed" : "square.on.square")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(vm.isTranslucentGlass ? vm.atmosphere.accent : Color.white.opacity(0.68))
                        .frame(width: 30, height: 30)
                        .liquidGlass(
                            in: Circle(),
                            tint: vm.isTranslucentGlass ? vm.atmosphere.accent : .white,
                            fillOpacity: vm.isTranslucentGlass ? 0.22 : 0.14
                        )
                }
                .buttonStyle(.plain)
                .help("Toggle Translucent Glass (⌘G)")

                Button {
                    vm.toggleCompactMode()
                } label: {
                    Image(systemName: "pip.enter")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.68))
                        .frame(width: 30, height: 30)
                        .liquidGlass(in: Circle(), tint: .white, fillOpacity: 0.14)
                }
                .buttonStyle(.plain)
                .help("Compact Floating Mode (⌘⇧F)")

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        vm.isShowingSettings.toggle()
                    }
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(vm.isShowingSettings ? vm.atmosphere.accent : Color.white.opacity(0.68))
                        .frame(width: 30, height: 30)
                        .liquidGlass(
                            in: Circle(),
                            tint: vm.isShowingSettings ? vm.atmosphere.accent : .white,
                            fillOpacity: vm.isShowingSettings ? 0.24 : 0.14
                        )
                }
                .buttonStyle(.plain)
                .help("Studio Preferences (⌘,)")
            }
        }
    }

    private var ambientClockWeatherStrip: some View {
        TimelineView(.periodic(from: .now, by: 15)) { context in
            HStack(spacing: 7) {
                Rectangle()
                    .fill(Color.white.opacity(0.14))
                    .frame(width: 1, height: 11)
                    .padding(.leading, 2)

                if vm.showAmbientClock {
                    Text(context.date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))
                        .font(.system(size: 11.5, weight: .light))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.46))
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }

                if vm.weatherEnabled, let weather = vm.weatherSnapshot {
                    if vm.showAmbientClock {
                        Text("·")
                            .font(.system(size: 11, weight: .regular))
                            .foregroundStyle(Color.white.opacity(0.28))
                    }
                    Button {
                        vm.refreshWeather()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: weather.sfSymbol)
                                .font(.system(size: 10.5, weight: .regular))
                                .foregroundStyle(vm.atmosphere.accent.opacity(0.72))
                            Text(weather.formattedTemperature(useFahrenheit: vm.weatherUseFahrenheit))
                                .font(.system(size: 11.5, weight: .light))
                                .monospacedDigit()
                                .foregroundStyle(Color.white.opacity(0.48))
                        }
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    }
                    .buttonStyle(.plain)
                    .help("\(weather.conditionLabel) · \(weather.cityName) — Click to refresh")
                }
            }
        }
    }

    private var atmosphereDock: some View {
        VStack(spacing: 7) {
            let displayAtm = hoveredAtmosphere.map { Atmosphere.forID($0) } ?? vm.atmosphere
            Text("\(displayAtm.name) — \(displayAtm.tagline)")
                .font(.system(size: 11.5, design: .serif))
                .italic()
                .foregroundStyle(Color.white.opacity(hoveredAtmosphere != nil ? 0.65 : 0.42))
                .animation(.easeInOut(duration: 0.16), value: hoveredAtmosphere)

            HStack(spacing: 6) {
                ForEach(Atmosphere.all) { atm in
                    let isSelected = vm.atmosphereID == atm.id
                    let isHovered = hoveredAtmosphere == atm.id

                    Button {
                        vm.selectAtmosphere(atm.id)
                    } label: {
                        HStack(spacing: 7) {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [Color.white.opacity(0.95), atm.accent, atm.secondaryAccent],
                                        center: UnitPoint(x: 0.3, y: 0.3),
                                        startRadius: 0,
                                        endRadius: 6
                                    )
                                )
                                .frame(width: 9, height: 9)
                                .shadow(color: atm.accent.opacity(isSelected ? 0.95 : 0.35), radius: isSelected ? 6 : 2)

                            Text(atm.name)
                                .font(.system(size: 12.5, weight: isSelected ? .medium : .regular, design: .serif))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundStyle(isSelected ? Color.white : Color.white.opacity(isHovered ? 0.88 : 0.56))
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 7)
                        .background(
                            Capsule()
                                .fill(
                                    isSelected
                                        ? atm.accent.opacity(0.18)
                                        : Color.white.opacity(isHovered ? 0.08 : 0.0)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                    .onHover { hovering in
                        withAnimation(.easeInOut(duration: 0.15)) {
                            hoveredAtmosphere = hovering ? atm.id : (hoveredAtmosphere == atm.id ? nil : hoveredAtmosphere)
                        }
                    }
                }
            }
            .padding(5)
            .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.28)
        }
    }
}

private struct MiniAcousticEqualizer: View {
    let isPlaying: Bool
    let level: Double
    let accent: Color

    var body: some View {
        if !isPlaying {
            Image(systemName: "speaker.slash")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.42))
        } else {
            let heights: [CGFloat] = [
                CGFloat(min(13, max(4, 5.5 + level * 10))),
                CGFloat(min(14, max(6, 9.0 + level * 12))),
                CGFloat(min(13, max(4, 6.5 + level * 11))),
                CGFloat(min(11, max(3.5, 4.5 + level * 8)))
            ]
            HStack(spacing: 2.5) {
                ForEach(0..<4, id: \.self) { idx in
                    Capsule()
                        .fill(accent.opacity(0.92))
                        .frame(width: 2.2, height: heights[idx])
                        .shadow(color: accent.opacity(0.55), radius: 3)
                        .animation(.easeOut(duration: 0.09), value: level)
                }
            }
        }
    }
}

private struct WindowChromeConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                window.identifier = NSUserInterfaceItemIdentifier("solstice-main")
                window.titleVisibility = .hidden
                window.titlebarAppearsTransparent = true
                window.isMovableByWindowBackground = true
                window.backgroundColor = .clear
                window.isOpaque = false
                window.styleMask.insert(.fullSizeContentView)
                window.minSize = NSSize(width: 880, height: 620)
                if window.frame.height < 640 || window.frame.width < 880 {
                    var frame = window.frame
                    frame.size.width = max(frame.size.width, 940)
                    frame.size.height = max(frame.size.height, 680)
                    window.setFrame(frame, display: true)
                }
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
