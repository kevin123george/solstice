import SwiftUI

struct SettingsView: View {
    @Bindable var vm: SolsticeViewModel

    private var shownOpacityPercent: Int {
        Int(((vm.isTranslucentGlass ? vm.backdropOpacity : 1.0) * 100).rounded())
    }

    /// Maps the real corner margin (12...80pt) to a live visual inset (4...14pt) inside the desktop mini-map.
    private var miniMapInset: CGFloat {
        let t = (vm.compactCornerPadding - 12.0) / (80.0 - 12.0)
        return CGFloat(4.0 + max(0, min(1, t)) * 10.0)
    }

    var body: some View {
        VStack(spacing: 14) {
            // Editorial Header + Done Button
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Studio Preferences")
                        .font(.system(size: 22, design: .serif))
                        .foregroundStyle(Color.white)
                    Text("Configure desktop glass, floating anchor position, and focus rituals")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.white.opacity(0.48))
                }
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        vm.isShowingSettings = false
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .semibold))
                        Text("Done")
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(Color.white.opacity(0.92))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.20)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            // Two-Column Balanced Liquid Glass Settings Grid
            HStack(alignment: .top, spacing: 16) {
                // LEFT COLUMN: Glass, Atmosphere & Focus
                VStack(alignment: .leading, spacing: 13) {
                    Text("Glass & Focus")
                        .font(.system(size: 15.5, design: .serif))
                        .foregroundStyle(Color.white)

                    // 4 Mood Presets
                    HStack(spacing: 6) {
                        opacityPresetChip("Crystal", opacity: 0.16, blur: false)
                        opacityPresetChip("Frosted", opacity: 0.38, blur: true)
                        opacityPresetChip("Smoked", opacity: 0.65, blur: true)
                        opacityPresetChip("Deep", opacity: 1.0, blur: true)
                    }

                    // Backdrop Opacity Slider
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("Backdrop Opacity")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.78))
                            Spacer()
                            Text("\(shownOpacityPercent)%")
                                .font(.system(size: 11.5, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(vm.atmosphere.accent)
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

                    // Atmosphere Glow Slider
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text("Atmosphere Glow")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.78))
                            Spacer()
                            Text("\(Int((vm.atmosphereIntensity * 100).rounded()))%")
                                .font(.system(size: 11.5))
                                .monospacedDigit()
                                .foregroundStyle(Color.white.opacity(0.56))
                        }
                        Slider(value: $vm.atmosphereIntensity, in: 0.2...1.0)
                            .tint(vm.atmosphere.secondaryAccent)
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    settingToggleRow(
                        title: "Frosted Desktop Blur",
                        subtitle: "Off = pure see-through glass HUD",
                        isOn: $vm.desktopBlurEnabled
                    )

                    settingToggleRow(
                        title: "Zen Auto-Fade in Focus",
                        subtitle: "Fade navigation after 4s of cursor stillness",
                        isOn: $vm.zenAutoFadeEnabled
                    )

                    settingToggleRow(
                        title: "Suggest 5m Rest After Focus",
                        subtitle: nil,
                        isOn: $vm.autoBreakEnabled
                    )

                    Spacer(minLength: 0)

                    // Local Data & Sound Check Footer
                    HStack(spacing: 8) {
                        Button {
                            vm.revealDataFolderInFinder()
                        } label: {
                            Label("Data Folder", systemImage: "folder")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.80))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .liquidGlass(in: Capsule(), tint: .white, fillOpacity: 0.12)
                        }
                        .buttonStyle(.plain)

                        Button {
                            vm.previewChime()
                        } label: {
                            Label("Test Chime", systemImage: "bell")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.80))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .liquidGlass(in: Capsule(), tint: vm.atmosphere.secondaryAccent, fillOpacity: 0.12)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Text("Solstice 2.0")
                            .font(.system(size: 11.5, design: .serif))
                            .italic()
                            .foregroundStyle(Color.white.opacity(0.40))
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, minHeight: 392, maxHeight: 392, alignment: .topLeading)
                .liquidGlass(in: RoundedRectangle(cornerRadius: 24, style: .continuous), tint: vm.atmosphere.accent)

                // RIGHT COLUMN: Compact Float & Anchoring
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Compact Float & Anchor")
                            .font(.system(size: 15.5, design: .serif))
                            .foregroundStyle(Color.white)
                        Spacer()
                        Button {
                            vm.previewCompactFloatFromSettings()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "arrow.down.right.and.arrow.up.left")
                                    .font(.system(size: 10, weight: .semibold))
                                Text("Preview Float")
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .foregroundStyle(Color.white.opacity(0.88))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.18)
                        }
                        .buttonStyle(.plain)
                        .help("Test your chosen anchor corner and padding live")
                    }

                    // Interactive Desktop Anchor Mini-Map
                    anchorMiniMap

                    // Idle Delay & Edge Margin Sliders (continuous smooth track, integer snapping)
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text("Idle Delay")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.74))
                                Spacer()
                                Text("\(Int(vm.autoCompactDelaySeconds.rounded()))s")
                                    .font(.system(size: 11, weight: .medium))
                                    .monospacedDigit()
                                    .foregroundStyle(vm.atmosphere.accent)
                            }
                            Slider(
                                value: Binding(
                                    get: { vm.autoCompactDelaySeconds },
                                    set: { vm.autoCompactDelaySeconds = $0.rounded() }
                                ),
                                in: 5...60
                            )
                            .tint(vm.atmosphere.accent)
                            .disabled(!vm.autoCompactEnabled)
                            .opacity(vm.autoCompactEnabled ? 1.0 : 0.42)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text("Edge Margin")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.74))
                                Spacer()
                                Text("\(Int(vm.compactCornerPadding.rounded()))pt")
                                    .font(.system(size: 11, weight: .medium))
                                    .monospacedDigit()
                                    .foregroundStyle(vm.atmosphere.accent)
                            }
                            Slider(
                                value: Binding(
                                    get: { vm.compactCornerPadding },
                                    set: { vm.compactCornerPadding = ($0 / 2.0).rounded() * 2.0 }
                                ),
                                in: 12...80
                            )
                            .tint(vm.atmosphere.accent)
                        }
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    // Auto-Compact Triggers
                    settingToggleRow(
                        title: "Auto-Compact When Idle",
                        subtitle: "Shrink to anchor after idle delay",
                        isOn: $vm.autoCompactEnabled
                    )

                    settingToggleRow(
                        title: "Only While Timer Is Running",
                        subtitle: nil,
                        isOn: $vm.autoCompactOnlyWhileRunning,
                        disabled: !vm.autoCompactEnabled
                    )

                    // Floating Window Behavior Pills (Always on Top / All Spaces)
                    HStack(spacing: 8) {
                        behaviorToggleChip(
                            title: "Always on Top",
                            icon: "pin.fill",
                            isOn: $vm.compactAlwaysOnTop
                        )
                        behaviorToggleChip(
                            title: "All Spaces",
                            icon: "squares.leading.rectangle",
                            isOn: $vm.compactAllSpaces
                        )
                    }

                    Spacer(minLength: 0)
                }
                .padding(20)
                .frame(maxWidth: .infinity, minHeight: 392, maxHeight: 392, alignment: .topLeading)
                .liquidGlass(in: RoundedRectangle(cornerRadius: 24, style: .continuous), tint: vm.atmosphere.secondaryAccent)
            }
        }
        .frame(maxWidth: 836)
    }

    // MARK: - Interactive Desktop Anchor Mini-Map

    private var anchorMiniMap: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Screen Anchor Position")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.74))
                Spacer()
                Text("\(vm.compactCorner.title) · \(Int(vm.compactCornerPadding.rounded()))pt")
                    .font(.system(size: 11, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(vm.atmosphere.accent)
            }

            ZStack {
                // Desktop Display Frame
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.065),
                                Color.black.opacity(0.28)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.9)
                    )

                // Subtle macOS Menu Bar Strip & Bottom Dock Hairline
                VStack {
                    HStack(spacing: 3.5) {
                        Circle().fill(Color.white.opacity(0.24)).frame(width: 3.5, height: 3.5)
                        Circle().fill(Color.white.opacity(0.16)).frame(width: 3.5, height: 3.5)
                        Circle().fill(Color.white.opacity(0.16)).frame(width: 3.5, height: 3.5)
                        Spacer()
                        Capsule().fill(Color.white.opacity(0.16)).frame(width: 18, height: 2.5)
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 5)

                    Spacer()

                    Capsule()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 72, height: 3)
                        .padding(.bottom, 4)
                }

                // 6 Interactive Anchor Hotspots (2 rows x 3 columns)
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        anchorHotspot(.topLeft)
                        anchorHotspot(.topCenter)
                        anchorHotspot(.topRight)
                    }
                    HStack(spacing: 0) {
                        anchorHotspot(.bottomLeft)
                        anchorHotspot(.bottomCenter)
                        anchorHotspot(.bottomRight)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 8)
                .padding(.horizontal, 6)

                // Live Animated Mini Solstice Pill
                ZStack(alignment: anchorAlignment(for: vm.compactCorner)) {
                    Color.clear
                    HStack(spacing: 4) {
                        Circle()
                            .stroke(vm.atmosphere.accent, lineWidth: 1.5)
                            .frame(width: 8, height: 8)
                        VStack(alignment: .leading, spacing: 1.5) {
                            Capsule()
                                .fill(Color.white.opacity(0.88))
                                .frame(width: 18, height: 2.5)
                            Capsule()
                                .fill(Color.white.opacity(0.42))
                                .frame(width: 12, height: 1.8)
                        }
                        Spacer(minLength: 2)
                        Circle()
                            .fill(vm.atmosphere.accent)
                            .frame(width: 6, height: 6)
                    }
                    .padding(.horizontal, 6)
                    .frame(width: 62, height: 20)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(vm.atmosphere.accent.opacity(0.24))
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .strokeBorder(vm.atmosphere.accent.opacity(0.82), lineWidth: 1.0)
                            )
                    )
                    .shadow(color: vm.atmosphere.accent.opacity(0.45), radius: 6)
                    .allowsHitTesting(false)
                }
                .padding(.top, 12 + miniMapInset * 0.55)
                .padding(.bottom, 8 + miniMapInset * 0.65)
                .padding(.horizontal, miniMapInset)
                .animation(.spring(response: 0.34, dampingFraction: 0.78), value: vm.compactCorner)
                .animation(.easeOut(duration: 0.16), value: vm.compactCornerPadding)
            }
            .frame(height: 112)
        }
    }

    private func anchorHotspot(_ corner: CompactCorner) -> some View {
        let isSelected = vm.compactCorner == corner
        return Button {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                vm.compactCorner = corner
            }
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        } label: {
            ZStack(alignment: hotspotDotAlignment(for: corner)) {
                Color.clear
                Circle()
                    .fill(isSelected ? Color.clear : Color.white.opacity(0.22))
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white.opacity(isSelected ? 0.0 : 0.32), lineWidth: 0.8)
                    )
                    .frame(width: 7, height: 7)
                    .padding(10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Anchor compact float to \(corner.title)")
    }

    private func anchorAlignment(for corner: CompactCorner) -> Alignment {
        switch corner {
        case .topLeft: .topLeading
        case .topCenter: .top
        case .topRight: .topTrailing
        case .bottomLeft: .bottomLeading
        case .bottomCenter: .bottom
        case .bottomRight: .bottomTrailing
        }
    }

    private func hotspotDotAlignment(for corner: CompactCorner) -> Alignment {
        anchorAlignment(for: corner)
    }

    private func settingToggleRow(
        title: String,
        subtitle: String?,
        isOn: Binding<Bool>,
        disabled: Bool = false
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(disabled ? 0.40 : 0.90))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(disabled ? 0.25 : 0.45))
                }
            }
            Spacer(minLength: 8)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(vm.atmosphere.accent)
                .disabled(disabled)
        }
    }

    private func behaviorToggleChip(title: String, icon: String, isOn: Binding<Bool>) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) {
                isOn.wrappedValue.toggle()
            }
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(isOn.wrappedValue ? vm.atmosphere.accent : Color.white.opacity(0.42))
                Text(title)
                    .font(.system(size: 11.5, weight: isOn.wrappedValue ? .semibold : .regular))
                    .foregroundStyle(isOn.wrappedValue ? Color.white : Color.white.opacity(0.56))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .padding(.horizontal, 10)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isOn.wrappedValue ? vm.atmosphere.accent.opacity(0.18) : Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(
                                isOn.wrappedValue ? vm.atmosphere.accent.opacity(0.52) : Color.white.opacity(0.09),
                                lineWidth: 0.85
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func opacityPresetChip(_ title: String, opacity: Double, blur: Bool) -> some View {
        let current = vm.isTranslucentGlass ? vm.backdropOpacity : 1.0
        let active = abs(current - opacity) < 0.06 && (opacity >= 0.99 || vm.desktopBlurEnabled == blur)
        return Button {
            vm.applyOpacityPreset(opacity: opacity, blur: blur)
        } label: {
            Text(title)
                .font(.system(size: 11, weight: active ? .semibold : .regular))
                .foregroundStyle(active ? Color.white : Color.white.opacity(0.56))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(active ? vm.atmosphere.accent.opacity(0.22) : Color.white.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(active ? vm.atmosphere.accent.opacity(0.55) : Color.white.opacity(0.08), lineWidth: 0.8)
                        )
                )
        }
        .buttonStyle(.plain)
    }
}
