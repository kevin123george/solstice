import SwiftUI

struct SettingsView: View {
    @Bindable var vm: SolsticeViewModel

    private var shownOpacityPercent: Int {
        Int(((vm.isTranslucentGlass ? vm.backdropOpacity : 1.0) * 100).rounded())
    }

    var body: some View {
        VStack(spacing: 16) {
            // Editorial Header + Done Button
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Studio Preferences")
                        .font(.system(size: 22, design: .serif))
                        .foregroundStyle(Color.white)
                    Text("Fine-tune glass translucency, compact floating behavior, and focus rituals")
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
                    .foregroundStyle(Color.white.opacity(0.9))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .liquidGlass(in: Capsule(), tint: vm.atmosphere.accent, fillOpacity: 0.20)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 4)

            // Two-Column Balanced Liquid Glass Settings Grid
            HStack(alignment: .top, spacing: 16) {
                // LEFT COLUMN: Glass & Atmosphere
                VStack(alignment: .leading, spacing: 14) {
                    Text("Glass & Atmosphere")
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
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Backdrop Opacity")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.76))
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
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Atmosphere Glow")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.76))
                            Spacer()
                            Text("\(Int((vm.atmosphereIntensity * 100).rounded()))%")
                                .font(.system(size: 11.5))
                                .monospacedDigit()
                                .foregroundStyle(Color.white.opacity(0.55))
                        }
                        Slider(value: $vm.atmosphereIntensity, in: 0.2...1.0)
                            .tint(vm.atmosphere.secondaryAccent)
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    Toggle(isOn: $vm.desktopBlurEnabled) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Frosted Desktop Blur")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.88))
                            Text("Off = pure see-through glass HUD")
                                .font(.system(size: 10.5))
                                .foregroundStyle(Color.white.opacity(0.45))
                        }
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .tint(vm.atmosphere.accent)

                    Toggle(isOn: $vm.zenAutoFadeEnabled) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Zen Auto-Fade in Focus")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.88))
                            Text("Hide bars after 4s of cursor stillness")
                                .font(.system(size: 10.5))
                                .foregroundStyle(Color.white.opacity(0.45))
                        }
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .tint(vm.atmosphere.accent)

                    Spacer(minLength: 0)
                }
                .padding(20)
                .frame(maxWidth: .infinity, minHeight: 332, maxHeight: 332, alignment: .topLeading)
                .liquidGlass(in: RoundedRectangle(cornerRadius: 24, style: .continuous), tint: vm.atmosphere.accent)

                // RIGHT COLUMN: Compact Float, Focus & Storage
                VStack(alignment: .leading, spacing: 14) {
                    Text("Compact Float & Focus")
                        .font(.system(size: 15.5, design: .serif))
                        .foregroundStyle(Color.white)

                    Toggle(isOn: $vm.autoCompactEnabled) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Auto-Compact When Idle")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.88))
                            Text("Glide to corner when not interacting")
                                .font(.system(size: 10.5))
                                .foregroundStyle(Color.white.opacity(0.45))
                        }
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .tint(vm.atmosphere.accent)

                    // Idle Delay & Corner Padding Sliders
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Idle Delay")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.72))
                                Spacer()
                                Text("\(Int(vm.autoCompactDelaySeconds.rounded()))s")
                                    .font(.system(size: 11))
                                    .monospacedDigit()
                                    .foregroundStyle(vm.atmosphere.accent)
                            }
                            Slider(value: $vm.autoCompactDelaySeconds, in: 5...60, step: 1)
                                .tint(vm.atmosphere.accent)
                                .disabled(!vm.autoCompactEnabled)
                                .opacity(vm.autoCompactEnabled ? 1.0 : 0.45)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Corner Margin")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.72))
                                Spacer()
                                Text("\(Int(vm.compactCornerPadding.rounded()))pt")
                                    .font(.system(size: 11))
                                    .monospacedDigit()
                                    .foregroundStyle(vm.atmosphere.accent)
                            }
                            Slider(value: $vm.compactCornerPadding, in: 16...72, step: 2)
                                .tint(vm.atmosphere.accent)
                        }
                    }

                    // 4-Corner Anchor Selector
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Compact Anchor Corner")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.72))

                        HStack(spacing: 6) {
                            ForEach(CompactCorner.allCases) { corner in
                                let active = vm.compactCorner == corner
                                Button {
                                    vm.compactCorner = corner
                                } label: {
                                    Text(corner.title)
                                        .font(.system(size: 11, weight: active ? .semibold : .regular))
                                        .lineLimit(1)
                                        .fixedSize(horizontal: true, vertical: false)
                                        .foregroundStyle(active ? Color.white : Color.white.opacity(0.54))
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
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    Toggle(isOn: $vm.autoBreakEnabled) {
                        Text("Suggest 5m Rest After Focus")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.88))
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .tint(vm.atmosphere.accent)

                    // Local Data & Version Footer
                    HStack(spacing: 10) {
                        Button {
                            vm.revealDataFolderInFinder()
                        } label: {
                            Label("Data Folder", systemImage: "folder")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.78))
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
                                .foregroundStyle(Color.white.opacity(0.78))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .liquidGlass(in: Capsule(), tint: vm.atmosphere.secondaryAccent, fillOpacity: 0.12)
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Text("Solstice 2.0")
                            .font(.system(size: 11.5, design: .serif))
                            .italic()
                            .foregroundStyle(Color.white.opacity(0.42))
                    }

                    Spacer(minLength: 0)
                }
                .padding(20)
                .frame(maxWidth: .infinity, minHeight: 332, maxHeight: 332, alignment: .topLeading)
                .liquidGlass(in: RoundedRectangle(cornerRadius: 24, style: .continuous), tint: vm.atmosphere.secondaryAccent)
            }
        }
        .frame(maxWidth: 826)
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
