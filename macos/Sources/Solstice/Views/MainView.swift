import AppKit
import SwiftUI

struct MainView: View {
    @Bindable var vm: SolsticeViewModel
    @State private var hoveredAtmosphere: AtmosphereID?
    @State private var pointerLocation: CGPoint?
    @State private var showOpacityPopover = false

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
        .onChange(of: showOpacityPopover) { _, isOpen in
            vm.isPopoverOpen = isOpen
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
            }
            .padding(.leading, 68)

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

            // Right Minimal Glass Orbs: Live 4-Bar Acoustic Equalizer + Desktop Glass + Compact Float
            HStack(spacing: 8) {
                Button {
                    vm.toggleSound()
                } label: {
                    MiniAcousticEqualizer(
                        isPlaying: vm.isSoundPlaying,
                        level: vm.liveAudioLevel,
                        accent: vm.atmosphere.accent
                    )
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.14)
                }
                .buttonStyle(.plain)
                .help("Toggle Soundscape (⌘M)")

                Button {
                    showOpacityPopover.toggle()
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
                .help("Glass & Opacity Controls (⌘G / ⌘[ / ⌘])")
                .popover(isPresented: $showOpacityPopover, arrowEdge: .bottom) {
                    GlassOpacityPopover(vm: vm)
                }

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

private struct GlassOpacityPopover: View {
    @Bindable var vm: SolsticeViewModel

    private var shownOpacityPercent: Int {
        Int(((vm.isTranslucentGlass ? vm.backdropOpacity : 1.0) * 100).rounded())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Glass & Opacity")
                    .font(.system(size: 15, design: .serif))
                    .foregroundStyle(Color.white)
                Spacer()
                Text("\(shownOpacityPercent)%")
                    .font(.system(size: 11.5, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(vm.atmosphere.accent)
            }

            // Quick Opacity Mood Presets
            HStack(spacing: 6) {
                presetChip("Crystal", opacity: 0.16, blur: false)
                presetChip("Frosted", opacity: 0.38, blur: true)
                presetChip("Smoked", opacity: 0.65, blur: true)
                presetChip("Deep", opacity: 1.0, blur: true)
            }

            // Continuous Backdrop Opacity Slider
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("Backdrop Opacity")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.68))
                    Spacer()
                    Text("⌘[ / ⌘]")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.white.opacity(0.36))
                }
                Slider(
                    value: Binding(
                        get: { vm.isTranslucentGlass ? vm.backdropOpacity : 1.0 },
                        set: { vm.setBackdropOpacity($0) }
                    ),
                    in: 0.08...1.0
                )
                .tint(vm.atmosphere.accent)
            }

            // Atmosphere Particles / Aurora Intensity Slider
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("Atmosphere Glow")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.68))
                    Spacer()
                    Text("\(Int((vm.atmosphereIntensity * 100).rounded()))%")
                        .font(.system(size: 10.5))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.48))
                }
                Slider(value: $vm.atmosphereIntensity, in: 0.2...1.0)
                    .tint(vm.atmosphere.secondaryAccent)
            }

            Divider()
                .overlay(Color.white.opacity(0.10))

            // Native macOS Vibrancy Blur Toggle
            Toggle(isOn: $vm.desktopBlurEnabled) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Frosted Desktop Blur")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                    Text("Turn off for crystal see-through overlay")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.white.opacity(0.45))
                }
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            .tint(vm.atmosphere.accent)
        }
        .padding(16)
        .frame(width: 268)
        .background(vm.atmosphere.baseTop.opacity(0.95))
        .preferredColorScheme(.dark)
    }

    private func presetChip(_ title: String, opacity: Double, blur: Bool) -> some View {
        let current = vm.isTranslucentGlass ? vm.backdropOpacity : 1.0
        let active = abs(current - opacity) < 0.06 && (opacity >= 0.99 || vm.desktopBlurEnabled == blur)
        return Button {
            vm.applyOpacityPreset(opacity: opacity, blur: blur)
        } label: {
            Text(title)
                .font(.system(size: 11, weight: active ? .semibold : .regular))
                .foregroundStyle(active ? Color.white : Color.white.opacity(0.58))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(active ? vm.atmosphere.accent.opacity(0.24) : Color.white.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(active ? vm.atmosphere.accent.opacity(0.55) : Color.white.opacity(0.10), lineWidth: 0.8)
                        )
                )
        }
        .buttonStyle(.plain)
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
                window.minSize = NSSize(width: 820, height: 620)
                if window.frame.height < 640 || window.frame.width < 840 {
                    var frame = window.frame
                    frame.size.width = max(frame.size.width, 920)
                    frame.size.height = max(frame.size.height, 660)
                    window.setFrame(frame, display: true)
                }
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
