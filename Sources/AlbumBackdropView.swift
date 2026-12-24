import SwiftUI

/// Full-opacity soft-focused album cover with continuously moving liquid color flow and drifting
/// atmospheric fog, completely hiding the background behind lock-screen lyrics.
struct AlbumBackdropView: View {
    let image: NSImage
    let track: Track?
    let palette: [NSColor]?
    let reduceMotion: Bool
    var isPaused = false

    private var trackID: String {
        track.map { "\($0.title)\u{0}\($0.artist)\u{0}\($0.duration)" } ?? ""
    }

    private var liquidColors: [Color] {
        let extracted = (palette ?? []).prefix(3).map { Color(nsColor: $0) }
        if extracted.count == 3 { return extracted }
        if extracted.count == 2 { return [extracted[0], extracted[1], .white.opacity(0.6)] }
        if extracted.count == 1 { return [extracted[0], extracted[0].opacity(0.7), .white.opacity(0.5)] }
        return [
            Color(red: 0.48, green: 0.56, blue: 0.72),
            Color(red: 0.62, green: 0.52, blue: 0.68),
            Color(red: 0.78, green: 0.84, blue: 0.90)
        ]
    }

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || isPaused)) { timeline in
            let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            GeometryReader { proxy in
                let size = proxy.size
                let colors = liquidColors

                ZStack {
                    // Solid dark base guarantees nothing behind the lock screen ever bleeds through.
                    Color.black

                    // Full-opacity soft-focused album cover constrained via Color.clear.overlay.
                    Color.clear
                        .overlay {
                            Image(nsImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .saturation(1.05)
                                .contrast(1.04)
                                .opacity(1.0)
                                .id(trackID)
                                .transition(.opacity)
                        }
                        .clipped()
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.7), value: trackID)

                    // Continuously flowing liquid blobs tinted from the album cover's palette.
                    liquidLayer(size: size, time: t, colors: colors)

                    // Continuously drifting atmospheric fog wisps sweeping smoothly across the cover.
                    fogLayer(size: size, time: t)

                    // Gentle scrim + vignette keep white lyrics crisp and legible over any cover.
                    LinearGradient(
                        stops: [
                            .init(color: .black.opacity(0.20), location: 0.0),
                            .init(color: .black.opacity(0.14), location: 0.42),
                            .init(color: .black.opacity(0.26), location: 0.78),
                            .init(color: .black.opacity(0.42), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    RadialGradient(
                        stops: [
                            .init(color: .clear, location: 0.42),
                            .init(color: .black.opacity(0.36), location: 1.0)
                        ],
                        center: .center,
                        startRadius: min(size.width, size.height) * 0.18,
                        endRadius: max(size.width, size.height) * 0.78
                    )
                }
                .frame(width: size.width, height: size.height)
                .clipped()
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func liquidLayer(size: CGSize, time t: Double, colors: [Color]) -> some View {
        let span = max(size.width, size.height)
        return ZStack {
            Circle()
                .fill(colors[0].opacity(0.34))
                .frame(width: span * 0.56, height: span * 0.56)
                .offset(x: cos(t * 0.28) * size.width * 0.26,
                        y: sin(t * 0.22) * size.height * 0.22)

            Circle()
                .fill(colors[1].opacity(0.30))
                .frame(width: span * 0.62, height: span * 0.62)
                .offset(x: sin(t * 0.21 + 1.8) * size.width * 0.30,
                        y: cos(t * 0.25 + 0.9) * size.height * 0.24)

            Circle()
                .fill(colors[2].opacity(0.24))
                .frame(width: span * 0.48, height: span * 0.48)
                .offset(x: cos(t * 0.31 + 3.4) * size.width * 0.24,
                        y: sin(t * 0.19 + 2.6) * size.height * 0.26)
        }
        .blur(radius: 75)
        .blendMode(.screen)
    }

    private func fogLayer(size: CGSize, time t: Double) -> some View {
        let driftA = sin(t * 0.24) * size.width * 0.22
        let driftB = cos(t * 0.19 + 1.2) * size.width * 0.25
        let riseA = cos(t * 0.17) * size.height * 0.08
        let riseB = sin(t * 0.21 + 0.7) * size.height * 0.10

        return ZStack {
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.20), .white.opacity(0.06), .clear],
                        center: .center,
                        startRadius: 20,
                        endRadius: size.width * 0.48
                    )
                )
                .frame(width: size.width * 1.15, height: size.height * 0.62)
                .offset(x: driftA, y: size.height * 0.26 + riseA)

            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.15), .white.opacity(0.04), .clear],
                        center: .center,
                        startRadius: 20,
                        endRadius: size.width * 0.44
                    )
                )
                .frame(width: size.width * 1.05, height: size.height * 0.54)
                .offset(x: driftB, y: -size.height * 0.18 + riseB)
        }
        .blur(radius: 46)
    }
}
