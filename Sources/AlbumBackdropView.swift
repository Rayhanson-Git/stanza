import SwiftUI

/// Visible album cover backdrop with live opacity/blur sliders, video-matched liquid glass orb &
/// caustic wave ribbon effect, subtle radial light streaks, and Apple Liquid Glass clock + lock badge.
struct AlbumBackdropView: View {
    let image: NSImage
    let track: Track?
    let palette: [NSColor]?
    let opacity: Double
    let blurRadius: Double
    let reduceMotion: Bool
    var isPaused = false

    private var trackID: String {
        track.map { "\($0.title)\u{0}\($0.artist)\u{0}\($0.duration)" } ?? ""
    }

    private var orbColors: [Color] {
        let extracted = (palette ?? []).prefix(3).map { Color(nsColor: $0) }
        if extracted.count == 3 { return extracted }
        if extracted.count == 2 { return [extracted[0], extracted[1], .white.opacity(0.65)] }
        if extracted.count == 1 { return [extracted[0], extracted[0].opacity(0.75), .white.opacity(0.6)] }
        return [
            Color(red: 0.90, green: 0.25, blue: 0.20),
            Color(red: 0.95, green: 0.55, blue: 0.35),
            Color(red: 1.00, green: 0.92, blue: 0.85)
        ]
    }

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || isPaused)) { timeline in
            let now = timeline.date
            let t = reduceMotion ? 0 : now.timeIntervalSinceReferenceDate
            GeometryReader { proxy in
                let size = proxy.size
                let colors = orbColors
                let coverAlpha = min(max(opacity, 0), 1)

                ZStack {
                    // Backing scales with cover visibility so lower opacity lets the macOS lock screen peek through.
                    Color.black.opacity(coverAlpha * 0.92)

                    // Clearly visible album cover driven live by the user's Visibility & Blur sliders.
                    Color.clear
                        .overlay {
                            Image(nsImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .blur(radius: blurRadius)
                                .saturation(1.06)
                                .contrast(1.04)
                                .opacity(coverAlpha)
                                .id(trackID)
                                .transition(.opacity)
                        }
                        .clipped()
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.65), value: trackID)

                    // Video-matched glowing liquid spotlight orb floating softly behind lyrics.
                    liquidOrb(size: size, time: t, colors: colors)
                        .opacity(max(0.28, coverAlpha))

                    // Gossamer undulating caustic wave ribbon sweeping across like light through liquid glass.
                    causticWaveRibbon(size: size, time: t, accent: colors[2])
                        .opacity(max(0.30, coverAlpha))

                    // Subtle radial speed/light streaks echoing the video's energetic feel.
                    if !reduceMotion {
                        radialLightStreaks(size: size, time: t)
                            .opacity(0.22 * max(0.35, coverAlpha))
                    }

                    // Gentle edge vignette keeps white lyrics crisp without hiding the album cover.
                    RadialGradient(
                        stops: [
                            .init(color: .clear, location: 0.44),
                            .init(color: .black.opacity(0.34 * max(0.3, coverAlpha)), location: 1.0)
                        ],
                        center: .center,
                        startRadius: min(size.width, size.height) * 0.16,
                        endRadius: max(size.width, size.height) * 0.78
                    )

                    // Top center Apple Liquid Glass date + time clock.
                    liquidClock(date: now)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .padding(.top, max(28, size.height * 0.055))

                    // Bottom center Apple Liquid Glass lock badge matching the default macOS button placement.
                    liquidLockBadge
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                        .padding(.bottom, max(26, size.height * 0.048))
                }
                .frame(width: size.width, height: size.height)
                .clipped()
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Video-matched liquid effects

    private func liquidOrb(size: CGSize, time t: Double, colors: [Color]) -> some View {
        let diameter = min(size.width, size.height) * 0.62
        let driftX = -size.width * 0.14 + sin(t * 0.34) * size.width * 0.10
        let driftY = -size.height * 0.08 + cos(t * 0.27) * size.height * 0.09
        return ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [colors[0].opacity(0.55), colors[1].opacity(0.26), .clear],
                        center: .center,
                        startRadius: diameter * 0.06,
                        endRadius: diameter * 0.56
                    )
                )
                .frame(width: diameter, height: diameter)
                .offset(x: driftX, y: driftY)
                .blur(radius: 18)
                .blendMode(.screen)
        }
    }

    private func causticWaveRibbon(size: CGSize, time t: Double, accent: Color) -> some View {
        Canvas { graphics, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let baseY = h * 0.42

            func makeWave(yOffset: CGFloat, phase: Double, amp: CGFloat) -> Path {
                var path = Path()
                let steps = 72
                for step in 0...steps {
                    let frac = CGFloat(step) / CGFloat(steps)
                    let x = frac * w
                    let wave1 = sin(Double(frac) * .pi * 2.4 + t * 0.72 + phase) * Double(amp)
                    let wave2 = sin(Double(frac) * .pi * 5.2 - t * 0.45 + phase * 1.4) * Double(amp * 0.38)
                    let y = baseY + yOffset + CGFloat(wave1 + wave2)
                    if step == 0 { path.move(to: CGPoint(x: x, y: y)) }
                    else { path.addLine(to: CGPoint(x: x, y: y)) }
                }
                return path
            }

            let primary = makeWave(yOffset: 0, phase: 0, amp: h * 0.11)
            let secondary = makeWave(yOffset: -h * 0.14, phase: 1.7, amp: h * 0.08)

            // Soft outer halo simulating light refracting through curved liquid glass.
            graphics.stroke(primary, with: .color(accent.opacity(0.20)),
                            style: StrokeStyle(lineWidth: 26, lineCap: .round, lineJoin: .round))
            graphics.stroke(primary, with: .color(.white.opacity(0.28)),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            graphics.stroke(primary, with: .color(.white.opacity(0.50)),
                            style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))

            graphics.stroke(secondary, with: .color(.white.opacity(0.14)),
                            style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round))
            graphics.stroke(secondary, with: .color(.white.opacity(0.24)),
                            style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
        }
        .blur(radius: 1.6)
        .blendMode(.screen)
    }

    private func radialLightStreaks(size: CGSize, time t: Double) -> some View {
        Canvas { graphics, canvasSize in
            let center = CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.46)
            let maxR = hypot(canvasSize.width, canvasSize.height) * 0.56
            let count = 16
            for i in 0..<count {
                let seed = Double(i) * 2.39996 // golden angle distribution
                let angle = seed + sin(t * 0.12 + Double(i)) * 0.06
                let cycle = (t * 0.28 + Double(i) * 0.19).truncatingRemainder(dividingBy: 1.0)
                let inner = maxR * CGFloat(0.22 + cycle * 0.34)
                let len = maxR * CGFloat(0.08 + 0.08 * sin(cycle * .pi))
                let outer = inner + len
                let fade = sin(cycle * .pi)
                var path = Path()
                path.move(to: CGPoint(x: center.x + cos(angle) * inner, y: center.y + sin(angle) * inner))
                path.addLine(to: CGPoint(x: center.x + cos(angle) * outer, y: center.y + sin(angle) * outer))
                graphics.stroke(
                    path,
                    with: .color(.white.opacity(0.45 * fade)),
                    style: StrokeStyle(lineWidth: 1.4, lineCap: .round)
                )
            }
        }
    }

    // MARK: Apple Liquid Glass clock + bottom lock badge

    private func liquidClock(date: Date) -> some View {
        VStack(spacing: 2) {
            Text(Self.dateFormatter.string(from: date))
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.90))
            Text(Self.timeFormatter.string(from: date))
                .font(.system(size: 84, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white.opacity(0.96), .white.opacity(0.76)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .monospacedDigit()
                .tracking(-1.5)
        }
        .shadow(color: .black.opacity(0.28), radius: 14, y: 4)
        .shadow(color: .white.opacity(0.18), radius: 6, y: 0)
    }

    private var liquidLockBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "lock.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.94))
        }
        .frame(width: 42, height: 42)
        .background(
            Circle()
                .fill(.ultraThinMaterial)
                .overlay(Circle().fill(Color.white.opacity(0.12)))
        )
        .overlay(
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.68), .white.opacity(0.18), .white.opacity(0.42)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.0
                )
        )
        .shadow(color: .black.opacity(0.32), radius: 12, y: 4)
        .shadow(color: .white.opacity(0.12), radius: 4, y: 0)
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE d MMM"
        return f
    }()

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "h:mm"
        return f
    }()
}
