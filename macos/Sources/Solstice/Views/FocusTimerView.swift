import AppKit
import SwiftUI

struct FocusTimerView: View {
    @Bindable var vm: SolsticeViewModel
    @State private var isHoveringDial = false
    @State private var isDraggingDial = false
    @State private var lastHapticMinute = -1
    @FocusState private var isIntentionFocused: Bool

    private let dialSize: CGFloat = 252

    var body: some View {
        VStack(spacing: 14) {
            // Borderless Editorial Mode Strip (zero wireframe box)
            HStack(spacing: 24) {
                ForEach(FocusPreset.allCases) { preset in
                    let selected = vm.preset == preset
                    Button {
                        vm.selectPreset(preset)
                    } label: {
                        VStack(spacing: 6) {
                            Text(preset.title)
                                .font(.system(size: 13, weight: selected ? .medium : .regular))
                                .foregroundStyle(selected ? Color.white : Color.white.opacity(0.45))

                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [vm.atmosphere.secondaryAccent, vm.atmosphere.accent],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: selected ? 20 : 0, height: 2)
                                .shadow(color: selected ? vm.atmosphere.accent.opacity(0.85) : .clear, radius: 6)
                                .animation(.spring(response: 0.3, dampingFraction: 0.82), value: selected)
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            .opacity(vm.isZenChromeHidden ? 0.0 : 1.0)
            .allowsHitTesting(!vm.isZenChromeHidden)

            // Centerpiece Swiss Horology Celestial Astrolabe Dial
            ZStack {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { context, size in
                        let center = CGPoint(x: size.width / 2, y: size.height / 2)
                        let outerR = min(size.width, size.height) / 2
                        let orbitR = outerR - 4
                        let dialR = outerR - 18
                        let ringR = dialR - 15

                        // 1. Audio-reactive concentric atmospheric corona
                        let coronaR = dialR + 12 + CGFloat(vm.liveAudioLevel * 15) + CGFloat(sin(t * 0.9) * 2.5)
                        context.fill(
                            Path(ellipseIn: CGRect(x: center.x - coronaR, y: center.y - coronaR, width: coronaR * 2, height: coronaR * 2)),
                            with: .radialGradient(
                                Gradient(stops: [
                                    .init(color: .clear, location: 0.68),
                                    .init(color: vm.atmosphere.accent.opacity(min(0.45, 0.09 + vm.liveAudioLevel * 0.20)), location: 0.88),
                                    .init(color: .clear, location: 1.0)
                                ]),
                                center: center,
                                startRadius: 0,
                                endRadius: coronaR
                            )
                        )

                        // 2. Gossamer celestial orbit hairline + 2 drifting starlight pearls
                        context.stroke(
                            Path(ellipseIn: CGRect(x: center.x - orbitR, y: center.y - orbitR, width: orbitR * 2, height: orbitR * 2)),
                            with: .color(Color.white.opacity(0.09)),
                            lineWidth: 0.6
                        )

                        let satSpeed = vm.isTimerRunning ? 0.24 : 0.08
                        let sats: [(Double, Color, CGFloat)] = [
                            (t * satSpeed - .pi / 4, vm.atmosphere.accent, 2.4),
                            (-t * satSpeed * 0.65 + .pi * 0.85, vm.atmosphere.secondaryAccent, 1.8)
                        ]
                        for (a, col, r) in sats {
                            let pt = CGPoint(x: center.x + CGFloat(cos(a)) * orbitR, y: center.y + CGFloat(sin(a)) * orbitR)
                            context.fill(
                                Path(ellipseIn: CGRect(x: pt.x - r * 3.2, y: pt.y - r * 3.2, width: r * 6.4, height: r * 6.4)),
                                with: .radialGradient(
                                    Gradient(colors: [col.opacity(0.6), .clear]),
                                    center: pt,
                                    startRadius: 0,
                                    endRadius: r * 3.2
                                )
                            )
                            context.fill(
                                Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                                with: .color(Color.white.opacity(0.94))
                            )
                        }

                        // 3. Convex sapphire watch-crystal lens interior
                        let crystalR = ringR - 7
                        let crystalRect = CGRect(x: center.x - crystalR, y: center.y - crystalR, width: crystalR * 2, height: crystalR * 2)
                        context.fill(
                            Path(ellipseIn: crystalRect),
                            with: .radialGradient(
                                Gradient(colors: [
                                    vm.atmosphere.accent.opacity(0.11),
                                    Color.black.opacity(0.24),
                                    Color.black.opacity(0.36)
                                ]),
                                center: CGPoint(x: center.x - crystalR * 0.25, y: center.y - crystalR * 0.35),
                                startRadius: 0,
                                endRadius: crystalR * 1.2
                            )
                        )

                        // Upper-left curved sapphire glass reflection crescent
                        var crescent = Path()
                        crescent.addArc(
                            center: center,
                            radius: crystalR - 1.5,
                            startAngle: .radians(-.pi * 0.82),
                            endAngle: .radians(-.pi * 0.30),
                            clockwise: false
                        )
                        context.stroke(
                            crescent,
                            with: .linearGradient(
                                Gradient(colors: [.clear, Color.white.opacity(0.25), .clear]),
                                startPoint: CGPoint(x: crystalRect.minX, y: crystalRect.midY),
                                endPoint: CGPoint(x: crystalRect.maxX, y: crystalRect.minY)
                            ),
                            style: StrokeStyle(lineWidth: 1.1, lineCap: .round)
                        )

                        // 4. 60 Horology tick marks + 4 subtle champagne cardinal jewels (12, 3, 6, 9)
                        let outerTickR = dialR + 2
                        for tick in 0..<60 {
                            let isCardinal = tick % 15 == 0
                            let isMajor = tick % 5 == 0
                            let angle = (Double(tick) / 60.0) * 2.0 * .pi - .pi / 2.0
                            let active = (Double(tick) / 60.0) <= displayDialFraction

                            if isCardinal {
                                let dotPos = CGPoint(
                                    x: center.x + CGFloat(cos(angle)) * (outerTickR - 4.5),
                                    y: center.y + CGFloat(sin(angle)) * (outerTickR - 4.5)
                                )
                                context.fill(
                                    Path(ellipseIn: CGRect(x: dotPos.x - 2.3, y: dotPos.y - 2.3, width: 4.6, height: 4.6)),
                                    with: .color(
                                        active
                                            ? vm.atmosphere.secondaryAccent.opacity(0.95)
                                            : Color.white.opacity(0.32)
                                    )
                                )
                            } else {
                                let innerR = outerTickR - (isMajor ? 7.5 : 3.8)
                                var path = Path()
                                path.move(to: CGPoint(x: center.x + CGFloat(cos(angle)) * innerR, y: center.y + CGFloat(sin(angle)) * innerR))
                                path.addLine(to: CGPoint(x: center.x + CGFloat(cos(angle)) * outerTickR, y: center.y + CGFloat(sin(angle)) * outerTickR))
                                context.stroke(
                                    path,
                                    with: .color(
                                        active
                                            ? vm.atmosphere.accent.opacity(isMajor ? 0.85 : 0.45)
                                            : Color.white.opacity(isMajor ? 0.22 : 0.09)
                                    ),
                                    style: StrokeStyle(lineWidth: isMajor ? 1.3 : 0.8, lineCap: .round)
                                )
                            }
                        }

                        // 5. Recessed satin track hairline
                        context.stroke(
                            Path(ellipseIn: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)),
                            with: .color(Color.white.opacity(0.08)),
                            lineWidth: 2.6
                        )
                    }
                }
                .frame(width: dialSize + 30, height: dialSize + 30)

                // 6. Seamless Luminous Progress Ribbon (exact match to ringR * 2 = dialSize - 36)
                let arcDiameter = dialSize - 36
                Circle()
                    .trim(from: 0, to: max(0.003, displayDialFraction))
                    .stroke(
                        AngularGradient(
                            stops: [
                                .init(color: vm.atmosphere.secondaryAccent.opacity(0.55), location: 0.0),
                                .init(color: vm.atmosphere.accent, location: max(0.05, displayDialFraction * 0.55)),
                                .init(color: Color.white.opacity(0.96), location: max(0.1, displayDialFraction))
                            ],
                            center: .center,
                            startAngle: .degrees(0),
                            endAngle: .degrees(360)
                        ),
                        style: StrokeStyle(lineWidth: 3.8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: arcDiameter, height: arcDiameter)
                    .shadow(color: vm.atmosphere.accent.opacity(0.75), radius: 10)
                    .animation(.easeInOut(duration: isDraggingDial ? 0.04 : 0.35), value: displayDialFraction)

                // 7. Faceted Pearl Knob (when paused & draggable)
                if !vm.isTimerRunning && !vm.preset.isStopwatch {
                    let angle = displayDialFraction * 2.0 * .pi - .pi / 2.0
                    let radius = arcDiameter / 2.0
                    ZStack {
                        Circle()
                            .strokeBorder(Color.white.opacity(isDraggingDial ? 0.55 : 0.28), lineWidth: 0.8)
                            .frame(width: isDraggingDial ? 26 : 22, height: isDraggingDial ? 26 : 22)
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.white, vm.atmosphere.accent.opacity(0.92)],
                                    center: UnitPoint(x: 0.32, y: 0.32),
                                    startRadius: 0,
                                    endRadius: 8
                                )
                            )
                            .frame(width: isDraggingDial ? 15 : 12, height: isDraggingDial ? 15 : 12)
                            .shadow(color: vm.atmosphere.accent.opacity(0.95), radius: 8)
                    }
                    .offset(
                        x: CGFloat(cos(angle)) * radius,
                        y: CGFloat(sin(angle)) * radius
                    )
                    .opacity(isHoveringDial || isDraggingDial ? 1.0 : 0.86)
                    .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isDraggingDial)
                }

                // 8. Center Horological Typography
                VStack(spacing: 7) {
                    Text(vm.isTimerRunning ? "IN FLOW" : (vm.showCompletionCelebration ? "COMPLETE" : vm.preset.title.uppercased()))
                        .font(.system(size: 10, weight: .medium))
                        .tracking(3.4)
                        .foregroundStyle(vm.atmosphere.accent.opacity(0.88))

                    Text(vm.displayTimeString)
                        .font(.system(size: 54, weight: .ultraLight, design: .default))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.96))
                        .contentTransition(.numericText())
                        .shadow(color: vm.atmosphere.glowColor.opacity(0.42), radius: 18)

                    if vm.showCompletionCelebration {
                        if vm.suggestedBreakReady {
                            Button {
                                vm.startSuggestedBreak()
                            } label: {
                                Text("Begin 5m Rest")
                                    .font(.system(size: 12.5, design: .serif))
                                    .italic()
                                    .foregroundStyle(vm.atmosphere.secondaryAccent)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 5)
                                    .background(
                                        Capsule()
                                            .fill(vm.atmosphere.secondaryAccent.opacity(0.16))
                                            .overlay(Capsule().strokeBorder(vm.atmosphere.secondaryAccent.opacity(0.36), lineWidth: 0.7))
                                    )
                            }
                            .buttonStyle(.plain)
                        } else {
                            Text("singing bowl resonated · saved")
                                .font(.system(size: 12, design: .serif))
                                .italic()
                                .foregroundStyle(vm.atmosphere.secondaryAccent)
                        }
                    } else if !vm.isTimerRunning && !vm.preset.isStopwatch {
                        Text(isDraggingDial ? "\(vm.totalSeconds / 60) minutes" : "drag ring to sculpt")
                            .font(.system(size: 12.5, design: .serif))
                            .italic()
                            .foregroundStyle(Color.white.opacity(isHoveringDial || isDraggingDial ? 0.65 : 0.42))
                    } else if vm.preset.isStopwatch {
                        Text("open elapsed flow")
                            .font(.system(size: 12.5, design: .serif))
                            .italic()
                            .foregroundStyle(Color.white.opacity(0.46))
                    } else {
                        Text("\(Int(vm.progress * 100))% elapsed")
                            .font(.system(size: 12.5, design: .serif))
                            .italic()
                            .foregroundStyle(Color.white.opacity(0.46))
                    }
                }
            }
            .frame(width: dialSize + 30, height: dialSize + 30)
            .contentShape(Circle())
            .onHover { hovering in
                withAnimation(.easeInOut(duration: 0.2)) {
                    isHoveringDial = hovering
                }
            }
            .gesture(
                DragGesture(minimumDistance: 2)
                    .onChanged { value in
                        guard !vm.isTimerRunning, !vm.preset.isStopwatch else { return }
                        isDraggingDial = true
                        let center = CGPoint(x: (dialSize + 30) / 2, y: (dialSize + 30) / 2)
                        let dx = value.location.x - center.x
                        let dy = value.location.y - center.y
                        var angle = atan2(dy, dx) + .pi / 2.0
                        if angle < 0 { angle += 2.0 * .pi }
                        let fraction = angle / (2.0 * .pi)
                        let minutes = max(5, min(90, Int((fraction * 90.0).rounded())))
                        if minutes != lastHapticMinute {
                            lastHapticMinute = minutes
                            vm.setDurationMinutes(minutes)
                            if minutes % 5 == 0 {
                                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                            }
                        }
                    }
                    .onEnded { _ in
                        isDraggingDial = false
                        lastHapticMinute = -1
                    }
            )

            // Whisper-Minimal Editorial Intention Line + Park a Thought Glass Orb
            HStack(spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(vm.atmosphere.secondaryAccent.opacity(0.82))

                    TextField("Set a quiet intention…", text: $vm.intention)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15, design: .serif))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .focused($isIntentionFocused)
                        .onSubmit {
                            isIntentionFocused = false
                        }

                    if !vm.intention.isEmpty && !vm.isZenChromeHidden {
                        Button {
                            vm.intention = ""
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 11))
                                .foregroundStyle(Color.white.opacity(0.35))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .frame(maxWidth: 330)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(
                            isIntentionFocused
                                ? vm.atmosphere.accent.opacity(0.6)
                                : Color.white.opacity(vm.isZenChromeHidden ? 0.05 : 0.16)
                        )
                        .frame(height: 0.8)
                }

                if !vm.isZenChromeHidden {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            vm.isParkThoughtOverlayVisible = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "tray.and.arrow.down")
                                .font(.system(size: 12, weight: .medium))
                            if vm.unresolvedThoughts.isEmpty {
                                Text("⌘K")
                                    .font(.system(size: 10.5, weight: .medium))
                            } else {
                                Text("\(vm.unresolvedThoughts.count)")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .monospacedDigit()
                            }
                        }
                        .foregroundStyle(vm.unresolvedThoughts.isEmpty ? Color.white.opacity(0.72) : vm.atmosphere.accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .liquidGlass(
                            in: Capsule(),
                            tint: vm.unresolvedThoughts.isEmpty ? .white : vm.atmosphere.accent,
                            fillOpacity: vm.unresolvedThoughts.isEmpty ? 0.12 : 0.22
                        )
                    }
                    .buttonStyle(.plain)
                    .help("Park a Thought (⌘K)")
                }
            }

            // Sculptural Liquid Glass Transport Bar
            HStack(spacing: 18) {
                Button {
                    vm.resetTimer()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.76))
                        .frame(width: 44, height: 44)
                        .liquidGlass(in: Circle(), tint: vm.atmosphere.accent, fillOpacity: 0.14)
                }
                .buttonStyle(.plain)
                .help("Reset Timer (⌘R)")

                Button {
                    vm.toggleTimer()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: vm.isTimerRunning ? "pause.fill" : "play.fill")
                            .font(.system(size: 15, weight: .semibold))
                        Text(vm.isTimerRunning ? "Pause" : "Begin Focus")
                            .font(.system(size: 14.5, weight: .semibold))
                    }
                    .foregroundStyle(vm.isTimerRunning ? Color.white.opacity(0.94) : Color(red: 0.05, green: 0.07, blue: 0.11))
                    .padding(.horizontal, 30)
                    .frame(height: 48)
                    .background {
                        if vm.isTimerRunning {
                            Capsule()
                                .fill(Color.white.opacity(0.10))
                                .overlay(
                                    Capsule()
                                        .strokeBorder(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.32), vm.atmosphere.accent.opacity(0.18)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 1
                                        )
                                )
                        } else {
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(0.94),
                                            vm.atmosphere.accent.opacity(0.78)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .overlay(
                                    Capsule()
                                        .strokeBorder(Color.white.opacity(0.45), lineWidth: 0.9)
                                )
                                .shadow(color: vm.atmosphere.accent.opacity(0.38), radius: 22, y: 6)
                        }
                    }
                }
                .buttonStyle(.plain)
                .help("Start or Pause Focus (⌘P)")

                Button {
                    if vm.isTimerRunning || (vm.preset.isStopwatch && vm.elapsedOpenSeconds > 0) {
                        vm.completeSessionEarly()
                    } else {
                        vm.previewChime()
                    }
                } label: {
                    Image(systemName: vm.isTimerRunning ? "checkmark" : "bell")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.76))
                        .frame(width: 44, height: 44)
                        .liquidGlass(in: Circle(), tint: vm.atmosphere.secondaryAccent, fillOpacity: 0.14)
                }
                .buttonStyle(.plain)
                .help(vm.isTimerRunning ? "Finish & Save Session" : "Ring Singing Bowl Chime (⌘⇧B)")
            }
            .opacity(vm.isZenChromeHidden ? 0.0 : 1.0)
            .allowsHitTesting(!vm.isZenChromeHidden)
        }
    }

    private var displayDialFraction: Double {
        if vm.isTimerRunning || (vm.remainingSeconds != vm.totalSeconds && !vm.preset.isStopwatch) {
            return vm.progress
        }
        if vm.preset.isStopwatch {
            return vm.progress
        }
        return min(1.0, max(0.05, Double(vm.totalSeconds) / (90.0 * 60.0)))
    }
}
