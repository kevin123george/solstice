import SwiftUI

struct JournalView: View {
    @Bindable var vm: SolsticeViewModel
    @State private var rightPaneMode: RightPaneMode = .sessions

    private enum RightPaneMode: String, CaseIterable {
        case sessions = "Intentions"
        case parked = "Parked"
    }

    private static let timeFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .short
        df.timeStyle = .short
        return df
    }()

    var body: some View {
        VStack(spacing: 16) {
            // Top 3 Liquid Glass Metric Cards
            HStack(spacing: 14) {
                MetricGlassCard(
                    title: "Focused Today",
                    value: "\(vm.todayFocusedMinutes)",
                    unit: "min",
                    icon: "sun.max.fill",
                    accent: vm.atmosphere.accent
                )
                MetricGlassCard(
                    title: "Daily Streak",
                    value: "\(vm.currentStreakDays)",
                    unit: vm.currentStreakDays == 1 ? "day" : "days",
                    icon: "flame.fill",
                    accent: vm.atmosphere.secondaryAccent
                )
                MetricGlassCard(
                    title: "Parked Thoughts",
                    value: "\(vm.unresolvedThoughts.count)",
                    unit: "open",
                    icon: "tray.and.arrow.down.fill",
                    accent: vm.atmosphere.accent
                )
            }

            HStack(alignment: .top, spacing: 16) {
                VStack(spacing: 14) {
                    // 7-Day Rhythm Capsule Chart
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Seven-Day Rhythm")
                                .font(.system(size: 16, design: .serif))
                                .foregroundStyle(Color.white)
                            Spacer()
                            if vm.hasOnlySampleSessions {
                                Text("Sample")
                                    .font(.system(size: 11, design: .serif))
                                    .italic()
                                    .foregroundStyle(Color.white.opacity(0.42))
                            }
                        }

                        let stats = vm.lastSevenDaysStats
                        let maxMins = max(30, stats.map(\.minutes).max() ?? 30)

                        HStack(alignment: .bottom, spacing: 10) {
                            ForEach(stats) { day in
                                VStack(spacing: 6) {
                                    Text(day.minutes > 0 ? "\(day.minutes)m" : "")
                                        .font(.system(size: 9.5, weight: .medium))
                                        .monospacedDigit()
                                        .foregroundStyle(Color.white.opacity(day.isToday ? 0.92 : 0.45))
                                        .frame(height: 12)

                                    ZStack(alignment: .bottom) {
                                        Capsule()
                                            .fill(Color.white.opacity(0.055))
                                            .frame(width: 14, height: 84)

                                        let barHeight = day.minutes > 0
                                            ? max(12, CGFloat(day.minutes) / CGFloat(maxMins) * 84)
                                            : 5

                                        Capsule()
                                            .fill(
                                                day.isToday
                                                    ? LinearGradient(
                                                        colors: [Color.white.opacity(0.95), vm.atmosphere.accent, vm.atmosphere.secondaryAccent],
                                                        startPoint: .top,
                                                        endPoint: .bottom
                                                    )
                                                    : LinearGradient(
                                                        colors: [Color.white.opacity(0.42), Color.white.opacity(0.14)],
                                                        startPoint: .top,
                                                        endPoint: .bottom
                                                    )
                                            )
                                            .frame(width: 14, height: barHeight)
                                            .shadow(color: day.isToday ? vm.atmosphere.accent.opacity(0.5) : .clear, radius: 6)
                                    }

                                    Text(day.label)
                                        .font(.system(size: 10.5, weight: day.isToday ? .semibold : .regular))
                                        .foregroundStyle(day.isToday ? Color.white : Color.white.opacity(0.48))
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .padding(18)
                    .liquidGlass(in: RoundedRectangle(cornerRadius: 24, style: .continuous), tint: vm.atmosphere.accent)

                    // 12-Week Calm Consistency Heatmap
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("12-Week Consistency")
                                .font(.system(size: 15.5, design: .serif))
                                .foregroundStyle(Color.white)
                            Spacer()
                            HStack(spacing: 3) {
                                ForEach(0..<5, id: \.self) { lvl in
                                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                        .fill(heatmapColor(level: lvl))
                                        .frame(width: 9, height: 9)
                                }
                            }
                        }

                        let cells = vm.consistencyHeatmap
                        let columns = Array(repeating: GridItem(.fixed(13), spacing: 5), count: 14)
                        LazyVGrid(columns: columns, spacing: 5) {
                            ForEach(cells) { cell in
                                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                    .fill(heatmapColor(level: cell.level))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                                            .strokeBorder(
                                                cell.isToday ? Color.white.opacity(0.85) : Color.clear,
                                                lineWidth: 0.9
                                            )
                                    )
                                    .frame(width: 13, height: 13)
                                    .help("\(cell.minutes) min focused")
                            }
                        }
                    }
                    .padding(18)
                    .liquidGlass(in: RoundedRectangle(cornerRadius: 24, style: .continuous), tint: vm.atmosphere.accent)
                }
                .frame(width: 318)

                // Right Pane: Borderless Editorial Tabs for Intentions & Parked Thoughts
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 18) {
                        ForEach(RightPaneMode.allCases, id: \.self) { mode in
                            let active = rightPaneMode == mode
                            Button {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    rightPaneMode = mode
                                }
                            } label: {
                                VStack(spacing: 4) {
                                    HStack(spacing: 5) {
                                        Text(mode.rawValue)
                                            .font(.system(size: 16, design: .serif))
                                        if mode == .parked && !vm.unresolvedThoughts.isEmpty {
                                            Text("(\(vm.unresolvedThoughts.count))")
                                                .font(.system(size: 12, design: .serif))
                                                .foregroundStyle(vm.atmosphere.accent)
                                        }
                                    }
                                    .foregroundStyle(active ? Color.white : Color.white.opacity(0.45))

                                    Capsule()
                                        .fill(vm.atmosphere.accent)
                                        .frame(width: active ? 22 : 0, height: 2)
                                }
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer()

                        if rightPaneMode == .sessions && !vm.sessions.isEmpty {
                            Button("Clear") {
                                vm.clearHistory()
                            }
                            .font(.system(size: 11.5))
                            .foregroundStyle(Color.white.opacity(0.42))
                            .buttonStyle(.plain)
                        } else if rightPaneMode == .parked {
                            Button {
                                vm.isParkThoughtOverlayVisible = true
                            } label: {
                                Text("+ Add")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(vm.atmosphere.accent)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if rightPaneMode == .sessions {
                        sessionsList
                    } else {
                        parkedThoughtsList
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, minHeight: 326, maxHeight: 326)
                .liquidGlass(in: RoundedRectangle(cornerRadius: 24, style: .continuous), tint: vm.atmosphere.secondaryAccent)
            }
        }
        .frame(maxWidth: 826)
    }

    @ViewBuilder
    private var sessionsList: some View {
        if vm.sessions.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(vm.atmosphere.accent.opacity(0.7))
                Text("Completed focus blocks will appear here.")
                    .font(.system(size: 13.5, design: .serif))
                    .italic()
                    .foregroundStyle(Color.white.opacity(0.46))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(vm.sessions.prefix(25)) { session in
                        let atm = Atmosphere.forID(session.atmosphereID)
                        HStack(spacing: 12) {
                            Image(systemName: atm.icon)
                                .font(.system(size: 13))
                                .foregroundStyle(atm.accent)
                                .frame(width: 30, height: 30)
                                .background(Circle().fill(atm.accent.opacity(0.14)))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(session.intention)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Color.white.opacity(0.92))
                                    .lineLimit(1)
                                Text("\(atm.name) · \(Self.timeFormatter.string(from: session.completedAt))")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.white.opacity(0.44))
                            }

                            Spacer()

                            Text("\(session.durationMinutes)m")
                                .font(.system(size: 12.5, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(atm.accent)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(Color.white.opacity(0.045))
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var parkedThoughtsList: some View {
        if vm.parkedThoughts.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "tray.and.arrow.down")
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(vm.atmosphere.accent.opacity(0.7))
                Text("Press ⌘K during Focus to park distractions for later.")
                    .font(.system(size: 13.5, design: .serif))
                    .italic()
                    .foregroundStyle(Color.white.opacity(0.46))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 8) {
                    ForEach(vm.parkedThoughts) { thought in
                        HStack(spacing: 10) {
                            Button {
                                vm.toggleThoughtResolved(thought.id)
                            } label: {
                                Image(systemName: thought.isResolved ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 15))
                                    .foregroundStyle(thought.isResolved ? vm.atmosphere.accent : Color.white.opacity(0.42))
                            }
                            .buttonStyle(.plain)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(thought.text)
                                    .font(.system(size: 13))
                                    .strikethrough(thought.isResolved)
                                    .foregroundStyle(thought.isResolved ? Color.white.opacity(0.36) : Color.white.opacity(0.92))
                                HStack(spacing: 6) {
                                    HStack(spacing: 3) {
                                        Image(systemName: thought.tag.icon)
                                            .font(.system(size: 9))
                                        Text(thought.tag.title)
                                            .font(.system(size: 9.5, weight: .medium))
                                    }
                                    .foregroundStyle(thought.isResolved ? Color.white.opacity(0.28) : vm.atmosphere.accent.opacity(0.82))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 1.5)
                                    .background(Capsule().fill(vm.atmosphere.accent.opacity(thought.isResolved ? 0.05 : 0.12)))

                                    Text(Self.timeFormatter.string(from: thought.createdAt))
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(Color.white.opacity(0.40))
                                }
                            }

                            Spacer()

                            if !thought.isResolved {
                                Button {
                                    vm.promoteThoughtToIntention(thought)
                                } label: {
                                    Image(systemName: "sparkle")
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(vm.atmosphere.secondaryAccent.opacity(0.85))
                                }
                                .buttonStyle(.plain)
                                .help("Set as current Focus intention")
                            }

                            Button {
                                vm.deleteParkedThought(thought.id)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(Color.white.opacity(0.35))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(Color.white.opacity(0.045))
                        )
                    }
                }
            }
        }
    }

    private func heatmapColor(level: Int) -> Color {
        switch level {
        case 0: Color.white.opacity(0.055)
        case 1: vm.atmosphere.accent.opacity(0.28)
        case 2: vm.atmosphere.accent.opacity(0.52)
        case 3: vm.atmosphere.accent.opacity(0.78)
        default: vm.atmosphere.accent
        }
    }
}

private struct MetricGlassCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    let accent: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(accent.opacity(0.92))
                .frame(width: 36, height: 36)
                .background(
                    Circle()
                        .fill(accent.opacity(0.14))
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.50))
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(value)
                        .font(.system(size: 24, weight: .light))
                        .monospacedDigit()
                        .foregroundStyle(Color.white)
                    Text(unit)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color.white.opacity(0.48))
                }
            }
            Spacer()
        }
        .padding(15)
        .frame(maxWidth: .infinity)
        .liquidGlass(in: RoundedRectangle(cornerRadius: 20, style: .continuous), tint: accent)
    }
}
