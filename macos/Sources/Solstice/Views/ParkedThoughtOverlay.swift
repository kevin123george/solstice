import SwiftUI

/// Lightweight ⌘K overlay to dump intrusive thoughts without breaking focus flow.
struct ParkedThoughtOverlay: View {
    @Bindable var vm: SolsticeViewModel
    @State private var draft: String = ""
    @FocusState private var isFieldFocused: Bool

    var body: some View {
        ZStack {
            // Soft click-outside dimmer
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture {
                    dismiss()
                }

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: "tray.and.arrow.down.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(vm.atmosphere.accent)

                    Text("Park a Thought")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(Color.white)

                    Spacer()

                    Text("ESC to return to flow")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.white.opacity(0.42))
                }

                // Capture Input Pill
                HStack(spacing: 10) {
                    TextField("Capture a distraction for later, then press Return…", text: $draft)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14.5))
                        .foregroundStyle(Color.white)
                        .focused($isFieldFocused)
                        .onSubmit {
                            commitDraft()
                        }

                    Button {
                        commitDraft()
                    } label: {
                        Image(systemName: "return")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.black.opacity(0.85))
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(vm.atmosphere.accent))
                    }
                    .buttonStyle(.plain)
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.35 : 1.0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.09))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(vm.atmosphere.accent.opacity(0.55), lineWidth: 1)
                        )
                )

                // Existing Parked Thoughts List
                if !vm.parkedThoughts.isEmpty {
                    Divider()
                        .overlay(Color.white.opacity(0.10))

                    HStack {
                        Text("\(vm.unresolvedThoughts.count) waiting for your break")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.55))
                        Spacer()
                        if vm.parkedThoughts.contains(where: \.isResolved) {
                            Button("Clear Checked") {
                                vm.clearResolvedThoughts()
                            }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(vm.atmosphere.accent)
                            .buttonStyle(.plain)
                        }
                    }

                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 6) {
                            ForEach(vm.parkedThoughts) { thought in
                                HStack(spacing: 10) {
                                    Button {
                                        vm.toggleThoughtResolved(thought.id)
                                    } label: {
                                        Image(systemName: thought.isResolved ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 14))
                                            .foregroundStyle(thought.isResolved ? vm.atmosphere.accent : Color.white.opacity(0.45))
                                    }
                                    .buttonStyle(.plain)

                                    Text(thought.text)
                                        .font(.system(size: 13))
                                        .strikethrough(thought.isResolved)
                                        .foregroundStyle(thought.isResolved ? Color.white.opacity(0.38) : Color.white.opacity(0.9))
                                        .lineLimit(2)

                                    Spacer()

                                    Button {
                                        vm.deleteParkedThought(thought.id)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 10.5, weight: .medium))
                                            .foregroundStyle(Color.white.opacity(0.35))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Color.white.opacity(0.05))
                                )
                            }
                        }
                    }
                    .frame(maxHeight: 160)
                }
            }
            .padding(20)
            .frame(width: 440)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(vm.atmosphere.baseTop.opacity(0.94))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.55), radius: 34, y: 12)
            )
            .onExitCommand {
                dismiss()
            }
            .onAppear {
                isFieldFocused = true
            }
        }
    }

    private func commitDraft() {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        vm.addParkedThought(trimmed)
        draft = ""
        dismiss()
    }

    private func dismiss() {
        withAnimation(.easeOut(duration: 0.2)) {
            vm.isParkThoughtOverlayVisible = false
        }
    }
}
