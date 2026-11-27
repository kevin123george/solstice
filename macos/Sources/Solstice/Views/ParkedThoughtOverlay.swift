import SwiftUI

/// Refined Liquid Glass ⌘K overlay to park notes, ideas, and tasks without breaking focus flow.
struct ParkedThoughtOverlay: View {
    @Bindable var vm: SolsticeViewModel
    @State private var draft: String = ""
    @State private var selectedTag: ThoughtTag = .note
    @State private var filterMode: FilterMode = .open
    @State private var showParkedFeedback = false
    @State private var copiedThoughtID: UUID?
    @FocusState private var isFieldFocused: Bool

    private enum FilterMode: String, CaseIterable {
        case open = "Open"
        case all = "All"
    }

    private var filteredThoughts: [ParkedThought] {
        switch filterMode {
        case .open:
            return vm.parkedThoughts.filter { !$0.isResolved }
        case .all:
            return vm.parkedThoughts
        }
    }

    private var canCommit: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ZStack {
            // Soft radial vignette dimmer
            RadialGradient(
                colors: [Color.black.opacity(0.42), Color.black.opacity(0.64)],
                center: .center,
                startRadius: 80,
                endRadius: 560
            )
            .ignoresSafeArea()
            .onTapGesture {
                dismiss()
            }

            VStack(alignment: .leading, spacing: 16) {
                // Editorial Serif Header
                HStack(spacing: 11) {
                    ZStack {
                        Circle()
                            .fill(vm.atmosphere.accent.opacity(0.18))
                            .frame(width: 32, height: 32)
                        Image(systemName: "tray.and.arrow.down.fill")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundStyle(vm.atmosphere.accent)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Park a Note")
                            .font(.system(size: 19, design: .serif))
                            .foregroundStyle(Color.white)
                        Text(vm.unresolvedThoughts.isEmpty
                             ? "Clear your head without leaving flow"
                             : "\(vm.unresolvedThoughts.count) \(vm.unresolvedThoughts.count == 1 ? "note" : "notes") waiting for your break")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.white.opacity(0.46))
                    }

                    Spacer()

                    if showParkedFeedback {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9.5, weight: .bold))
                            Text("Parked")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(vm.atmosphere.accent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(vm.atmosphere.accent.opacity(0.16)))
                        .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    }

                    Button {
                        dismiss()
                    } label: {
                        HStack(spacing: 4) {
                            Text("ESC")
                                .font(.system(size: 9.5, weight: .medium))
                                .tracking(0.5)
                            Image(systemName: "xmark")
                                .font(.system(size: 9.5, weight: .semibold))
                        }
                        .foregroundStyle(Color.white.opacity(0.52))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .liquidGlass(in: Capsule(), tint: .white, fillOpacity: 0.14)
                    }
                    .buttonStyle(.plain)
                    .help("Return to flow (ESC)")
                }

                // Sculptural Capture Composer
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Set a thought aside so you can stay in flow…", text: $draft)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15, design: .serif))
                        .foregroundStyle(Color.white.opacity(0.95))
                        .focused($isFieldFocused)
                        .onSubmit {
                            commitDraft()
                        }

                    HStack(spacing: 6) {
                        ForEach(ThoughtTag.allCases) { tag in
                            let active = selectedTag == tag
                            Button {
                                withAnimation(.easeOut(duration: 0.15)) {
                                    selectedTag = tag
                                }
                            } label: {
                                HStack(spacing: 4.5) {
                                    Image(systemName: tag.icon)
                                        .font(.system(size: 10, weight: .medium))
                                    Text(tag.title)
                                        .font(.system(size: 11, weight: active ? .semibold : .regular))
                                }
                                .foregroundStyle(active ? Color.white : Color.white.opacity(0.48))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4.5)
                                .background(
                                    Capsule()
                                        .fill(active ? vm.atmosphere.accent.opacity(0.22) : Color.white.opacity(0.045))
                                        .overlay(
                                            Capsule()
                                                .strokeBorder(
                                                    active ? vm.atmosphere.accent.opacity(0.55) : Color.white.opacity(0.08),
                                                    lineWidth: 0.75
                                                )
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer()

                        Button {
                            commitDraft()
                        } label: {
                            HStack(spacing: 5) {
                                Text("Park")
                                    .font(.system(size: 11.5, weight: .semibold))
                                Image(systemName: "return")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(Color(red: 0.05, green: 0.07, blue: 0.11))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5.5)
                            .background(
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.96), vm.atmosphere.accent.opacity(0.84)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(!canCommit)
                        .opacity(canCommit ? 1.0 : 0.34)
                    }
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.065))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [vm.atmosphere.accent.opacity(0.55), Color.white.opacity(0.12)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 0.95
                                )
                        )
                )

                // Notes Filter Strip & List
                if !vm.parkedThoughts.isEmpty {
                    HStack(spacing: 14) {
                        ForEach(FilterMode.allCases, id: \.self) { mode in
                            let active = filterMode == mode
                            let count = mode == .open ? vm.unresolvedThoughts.count : vm.parkedThoughts.count
                            Button {
                                withAnimation(.easeInOut(duration: 0.16)) {
                                    filterMode = mode
                                }
                            } label: {
                                VStack(spacing: 3) {
                                    HStack(spacing: 4) {
                                        Text(mode.rawValue)
                                            .font(.system(size: 12, weight: active ? .semibold : .regular))
                                        Text("\(count)")
                                            .font(.system(size: 10.5))
                                            .monospacedDigit()
                                            .foregroundStyle(active ? vm.atmosphere.accent : Color.white.opacity(0.36))
                                    }
                                    .foregroundStyle(active ? Color.white : Color.white.opacity(0.46))

                                    Capsule()
                                        .fill(vm.atmosphere.accent)
                                        .frame(width: active ? 20 : 0, height: 1.8)
                                }
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer()

                        if vm.parkedThoughts.contains(where: \.isResolved) {
                            Button("Clear Checked") {
                                withAnimation(.easeOut(duration: 0.2)) {
                                    vm.clearResolvedThoughts()
                                }
                            }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(vm.atmosphere.accent.opacity(0.88))
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 2)

                    if filteredThoughts.isEmpty {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 12))
                                .foregroundStyle(vm.atmosphere.accent.opacity(0.72))
                            Text("All parked notes checked off — switch to All to review.")
                                .font(.system(size: 12.5, design: .serif))
                                .italic()
                                .foregroundStyle(Color.white.opacity(0.44))
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 18)
                    } else {
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 7) {
                                ForEach(filteredThoughts) { thought in
                                    ParkedNoteRow(
                                        thought: thought,
                                        accent: vm.atmosphere.accent,
                                        secondaryAccent: vm.atmosphere.secondaryAccent,
                                        isCopied: copiedThoughtID == thought.id,
                                        onToggle: {
                                            withAnimation(.easeInOut(duration: 0.18)) {
                                                vm.toggleThoughtResolved(thought.id)
                                            }
                                        },
                                        onPromote: {
                                            vm.promoteThoughtToIntention(thought)
                                        },
                                        onCopy: {
                                            vm.copyThoughtToClipboard(thought)
                                            withAnimation(.easeOut(duration: 0.15)) {
                                                copiedThoughtID = thought.id
                                            }
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                                                if copiedThoughtID == thought.id {
                                                    withAnimation(.easeOut(duration: 0.2)) {
                                                        copiedThoughtID = nil
                                                    }
                                                }
                                            }
                                        },
                                        onDelete: {
                                            withAnimation(.easeOut(duration: 0.18)) {
                                                vm.deleteParkedThought(thought.id)
                                            }
                                        }
                                    )
                                }
                            }
                        }
                        .frame(maxHeight: 215)
                    }
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkle")
                            .font(.system(size: 11.5))
                            .foregroundStyle(vm.atmosphere.accent.opacity(0.68))
                        Text("Your mind is clear. Press Return anytime a thought drifts in.")
                            .font(.system(size: 12.5, design: .serif))
                            .italic()
                            .foregroundStyle(Color.white.opacity(0.42))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 4)
                }
            }
            .padding(22)
            .frame(width: 500)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    vm.atmosphere.baseTop.opacity(0.95),
                                    vm.atmosphere.baseBottom.opacity(0.96)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [vm.atmosphere.accent.opacity(0.11), .clear],
                                center: UnitPoint(x: 0.15, y: 0.08),
                                startRadius: 10,
                                endRadius: 280
                            )
                        )
                }
            )
            .liquidGlass(
                in: RoundedRectangle(cornerRadius: 26, style: .continuous),
                tint: vm.atmosphere.accent,
                fillOpacity: 0.18,
                specularStrength: 1.15
            )
            .shadow(color: Color.black.opacity(0.58), radius: 40, y: 16)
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
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
            vm.addParkedThought(trimmed, tag: selectedTag)
            draft = ""
            showParkedFeedback = true
        }
        isFieldFocused = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation(.easeOut(duration: 0.25)) {
                showParkedFeedback = false
            }
        }
    }

    private func dismiss() {
        withAnimation(.easeOut(duration: 0.2)) {
            vm.isParkThoughtOverlayVisible = false
        }
    }
}

private struct ParkedNoteRow: View {
    let thought: ParkedThought
    let accent: Color
    let secondaryAccent: Color
    let isCopied: Bool
    let onToggle: () -> Void
    let onPromote: () -> Void
    let onCopy: () -> Void
    let onDelete: () -> Void

    @State private var isHovering = false

    private var relativeTime: String {
        let secs = Int(Date().timeIntervalSince(thought.createdAt))
        if secs < 45 { return "Just now" }
        if secs < 3600 { return "\(max(1, secs / 60))m ago" }
        if secs < 86400 { return "\(secs / 3600)h ago" }
        return thought.createdAt.formatted(.dateTime.month(.abbreviated).day())
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button(action: onToggle) {
                Image(systemName: thought.isResolved ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 15.5))
                    .foregroundStyle(thought.isResolved ? accent : Color.white.opacity(0.42))
                    .padding(.top, 1.5)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(thought.text)
                    .font(.system(size: 13.5))
                    .strikethrough(thought.isResolved)
                    .foregroundStyle(thought.isResolved ? Color.white.opacity(0.36) : Color.white.opacity(0.92))
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    HStack(spacing: 3.5) {
                        Image(systemName: thought.tag.icon)
                            .font(.system(size: 9))
                        Text(thought.tag.title)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(thought.isResolved ? Color.white.opacity(0.28) : accent.opacity(0.82))
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(accent.opacity(thought.isResolved ? 0.05 : 0.12)))

                    Text(relativeTime)
                        .font(.system(size: 10))
                        .foregroundStyle(Color.white.opacity(0.36))
                }
            }

            Spacer(minLength: 8)

            HStack(spacing: 5) {
                if !thought.isResolved {
                    Button(action: onPromote) {
                        Image(systemName: "sparkle")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(secondaryAccent)
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(secondaryAccent.opacity(0.14)))
                    }
                    .buttonStyle(.plain)
                    .help("Set as current Focus intention")
                }

                Button(action: onCopy) {
                    Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(isCopied ? accent : Color.white.opacity(0.62))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.white.opacity(0.07)))
                }
                .buttonStyle(.plain)
                .help("Copy note")

                Button(action: onDelete) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.45))
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.white.opacity(0.06)))
                }
                .buttonStyle(.plain)
                .help("Delete note")
            }
            .opacity(isHovering || isCopied ? 1.0 : 0.28)
            .animation(.easeOut(duration: 0.15), value: isHovering)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(isHovering ? 0.075 : 0.045))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(isHovering ? 0.11 : 0.05), lineWidth: 0.75)
                )
        )
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
