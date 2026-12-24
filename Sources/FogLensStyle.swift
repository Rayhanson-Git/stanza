import SwiftUI

/// Fog Lens: bold crisp white lyrics rising through frosted atmospheric fog, modeled on the
/// reference lock-screen look — active word prominent in pure white with an optional monochrome
/// icon, earlier words receding above in soft blurred depth, and gentle radial streaks on change.
struct FogLensStyle: View {
    private enum Metrics {
        static let rows = 4
        static let capHeight = 0.132          // of screen height for the active word
        static let emphasisRange = 0.80...1.32
        static let maxWordWidth = 0.62        // of screen width
        static let iconScale = 0.64
        static let iconSpacing = 0.22
        static let stackSpacing = -0.014      // of screen height (tight depth stack)
        static let rowScales: [CGFloat] = [1.0, 0.54, 0.36, 0.25]
        static let rowOpacities: [Double] = [1.0, 0.72, 0.46, 0.26]
        static let rowBlurs: [CGFloat] = [0, 0.8, 1.9, 3.2]
        static let springResponse = 0.30
        static let springDamping = 0.76
        static let streakCount = 18
        static let streakDuration = 0.52
    }

    private enum Salt {
        static let side: UInt64 = 0xF061, streak: UInt64 = 0xF062
    }

    let context: StyleContext

    var body: some View {
        let words = Array(context.sung.suffix(Metrics.rows))
        let firstPlace = context.line.shown - words.count
        let activeWord = words.last
        let wordAge = activeWord.map { max(0, context.position - $0.start) } ?? 1
        let streakStrength = context.settings.reduceMotion ? 0 : max(0, 1 - wordAge / Metrics.streakDuration)
        let focusSize = fontSize(for: activeWord?.text ?? "")

        ZStack {
            if streakStrength > 0.01, let seed = activeWord?.start {
                radialStreaks(seed: seed, strength: streakStrength, size: context.canvas)
                    .allowsHitTesting(false)
            }

            VStack(alignment: .center, spacing: Metrics.stackSpacing * context.canvas.height) {
                ForEach(words.indices, id: \.self) { index in
                    let depth = words.count - 1 - index   // 0 = active, 1..3 = receding above
                    let word = words[index]
                    let isNewest = depth == 0
                    let scale = Metrics.rowScales[min(depth, Metrics.rowScales.count - 1)]
                    let opacity = Metrics.rowOpacities[min(depth, Metrics.rowOpacities.count - 1)]
                    let blur = Metrics.rowBlurs[min(depth, Metrics.rowBlurs.count - 1)]
                    let size = isNewest ? focusSize : max(14, fontSize(for: word.text) * scale)

                    row(word, size: size, isNewest: isNewest, opacity: opacity, blur: blur)
                        .id(firstPlace + index)
                        .transition(wordTransition(reduceMotion: context.settings.reduceMotion))
                }
            }
            // Start each new line as a fresh stack so previous lines do not linger.
            .id(context.line.index)
        }
        .animation(
            context.settings.reduceMotion
                ? nil
                : .spring(response: Metrics.springResponse, dampingFraction: Metrics.springDamping),
            value: context.line.shown
        )
    }

    private func row(_ word: TimedWord, size: CGFloat, isNewest: Bool, opacity: Double, blur: CGFloat) -> some View {
        let side = seededUnit(word.start, salt: Salt.side)
        let visual = WordVisuals.shared.visual(for: word.text)
        let icon = visual.map {
            WordIcon(visual: $0, size: size * Metrics.iconScale, color: .white,
                     age: context.position - word.start)
        }
        return HStack(spacing: size * Metrics.iconSpacing) {
            if side < 0.32 { icon }
            Text(word.text)
                .font(context.font(size))
                .foregroundStyle(.white)
            if side >= 0.32 { icon }
        }
        .lineLimit(1)
        .fixedSize()
        .shadow(color: .black.opacity(isNewest ? 0.38 : 0.22),
                radius: isNewest ? 18 : 10,
                y: isNewest ? 4 : 2)
        .blur(radius: blur)
        .opacity(opacity)
    }

    private func wordTransition(reduceMotion: Bool) -> AnyTransition {
        if reduceMotion { return .opacity }
        let insertion = AnyTransition.scale(scale: 0.72)
            .combined(with: .opacity)
            .combined(with: .offset(y: -12))
        let removal = AnyTransition.scale(scale: 1.55)
            .combined(with: .opacity)
            .combined(with: .offset(y: context.band * 0.14))
        return .asymmetric(insertion: insertion, removal: removal)
    }

    private func radialStreaks(seed: Double, strength: Double, size: CGSize) -> some View {
        let progress = 1 - strength
        return Canvas { graphics, canvasSize in
            let center = CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.44)
            let maxRadius = hypot(canvasSize.width, canvasSize.height) * 0.55
            for index in 0..<Metrics.streakCount {
                let s1 = seededUnit(seed + Double(index) * 1.37, salt: Salt.streak)
                let s2 = seededUnit(seed + Double(index) * 2.91, salt: Salt.streak &+ 7)
                let angle = s1 * .pi * 2
                let inner = maxRadius * (0.20 + s2 * 0.22 + progress * 0.16)
                let outer = inner + maxRadius * (0.08 + s2 * 0.12) * strength
                var path = Path()
                path.move(to: CGPoint(x: center.x + cos(angle) * inner, y: center.y + sin(angle) * inner))
                path.addLine(to: CGPoint(x: center.x + cos(angle) * outer, y: center.y + sin(angle) * outer))
                graphics.stroke(
                    path,
                    with: .color(.white.opacity(0.24 * strength * (0.45 + 0.55 * s2))),
                    style: StrokeStyle(lineWidth: 1.0 + s2 * 1.4, lineCap: .round)
                )
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func fontSize(for text: String) -> CGFloat {
        let base = context.canvas.height * Metrics.capHeight * context.scale
        let emphasis = min(max(Double(4) / Double(max(1, text.count)), Metrics.emphasisRange.lowerBound), Metrics.emphasisRange.upperBound)
        let candidate = base * CGFloat(emphasis)
        let maxWidth = context.canvas.width * Metrics.maxWordWidth
        let estimatedWidth = CGFloat(max(1, text.count)) * candidate * 0.58
        if estimatedWidth > maxWidth {
            return max(18, candidate * (maxWidth / estimatedWidth))
        }
        return max(18, candidate)
    }
}
