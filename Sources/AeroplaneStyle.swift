import SwiftUI

/// Aeroplane: bold white lyrics gliding through soft atmospheric depth in sync with the music.
/// Earlier words recede upward with gentle horizontal drift and soft blur; the active word sits
/// prominent with an optional monochrome icon and a subtle, music-synced left/right float.
struct AeroplaneStyle: View {
    private enum Metrics {
        static let rows = 4
        static let capHeight = 0.130          // of screen height for the active word
        static let emphasisRange = 0.82...1.28
        static let maxWordWidth = 0.58        // of screen width
        static let iconScale = 0.62
        static let iconSpacing = 0.20
        static let stackSpacing = -0.015      // of screen height (tight depth stack)
        static let rowScales: [CGFloat] = [1.0, 0.56, 0.37, 0.26]
        static let rowOpacities: [Double] = [1.0, 0.74, 0.48, 0.28]
        static let rowBlurs: [CGFloat] = [0, 0.7, 1.8, 3.0]
        static let springResponse = 0.34
        static let springDamping = 0.82
        // Organic horizontal offset + gentle banking angle so words glide left/right rather than in a rigid line.
        static let wordShift = 0.055          // fraction of screen width
        static let wordTiltDegrees = 2.8
        // Smooth music-synced lateral glide (driven by song position, not wall clock).
        static let glideWidth = 0.022         // fraction of screen width
        static let glideSpeed = 1.15          // rad/s of song time
        static let glideRollDegrees = 2.6
        static let glideYawDegrees = 6.5
        static let glidePitchDegrees = 2.2
        static let beatPulseScale = 0.032
        static let beatPulseWindow = 0.36     // seconds after a word starts
    }

    private enum Salt {
        static let side: UInt64 = 0xAE01, shift: UInt64 = 0xAE02, tilt: UInt64 = 0xAE03
    }

    private struct StackedWord: Identifiable {
        let id: Int
        let word: TimedWord
        let depth: Int                        // 0 = active, 1..3 = receding above
    }

    let context: StyleContext

    var body: some View {
        let reduceMotion = context.settings.reduceMotion
        let words = Array(context.sung.suffix(Metrics.rows))
        let firstPlace = context.line.shown - words.count
        let entries = words.indices.map { index in
            StackedWord(id: firstPlace + index, word: words[index], depth: words.count - 1 - index)
        }
        let sizes = fontSizes(for: entries)

        // Smooth music-synced left/right drift: eases naturally with song playback and holds steady when paused.
        let songTime = context.position
        let activeAge = words.last.map { max(0, songTime - $0.start) } ?? 1
        let pulseProgress = min(1, activeAge / Metrics.beatPulseWindow)
        // Smooth ease-out pulse (no harsh jump when a new word lands).
        let beatPulse = reduceMotion ? 0 : (1 - pulseProgress) * (1 - pulseProgress) * Metrics.beatPulseScale
        let glideX = reduceMotion ? 0 : sin(songTime * Metrics.glideSpeed) * context.canvas.width * Metrics.glideWidth
        let glideY = reduceMotion ? 0 : cos(songTime * Metrics.glideSpeed * 0.5) * context.canvas.height * 0.008
        let roll = reduceMotion ? 0 : sin(songTime * Metrics.glideSpeed * 0.85) * Metrics.glideRollDegrees
        let yaw = reduceMotion ? 0 : sin(songTime * Metrics.glideSpeed * 0.72) * Metrics.glideYawDegrees
        let pitch = reduceMotion ? 0 : cos(songTime * Metrics.glideSpeed * 0.64) * Metrics.glidePitchDegrees

        VStack(alignment: .center, spacing: Metrics.stackSpacing * context.canvas.height) {
            ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                row(entry, size: sizes[index], reduceMotion: reduceMotion)
                    .transition(wordTransition(depth: entry.depth, seed: entry.word.start, reduceMotion: reduceMotion))
            }
        }
        .id(context.line.index)
        .scaleEffect(1 + CGFloat(beatPulse))
        .rotationEffect(.degrees(roll))
        .rotation3DEffect(.degrees(yaw), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
        .rotation3DEffect(.degrees(pitch), axis: (x: 1, y: 0, z: 0), perspective: 0.55)
        .offset(x: glideX, y: glideY)
        .animation(
            reduceMotion ? nil : .spring(response: Metrics.springResponse, dampingFraction: Metrics.springDamping),
            value: context.line.shown
        )
    }

    private func row(_ entry: StackedWord, size: CGFloat, reduceMotion: Bool) -> some View {
        let isNewest = entry.depth == 0
        let side = seededUnit(entry.word.start, salt: Salt.side)
        let shiftUnit = seededUnit(entry.word.start, salt: Salt.shift) * 2 - 1
        let tiltUnit = seededUnit(entry.word.start, salt: Salt.tilt) * 2 - 1
        // Earlier words drift slightly further left/right in a smooth alternating wave.
        let waveSign: Double = (entry.id % 2 == 0) ? 1 : -1
        let horizontalShift = reduceMotion
            ? 0
            : (shiftUnit * 0.65 + waveSign * 0.35) * context.canvas.width * Metrics.wordShift * (isNewest ? 0.55 : 1.0)
        let tilt = reduceMotion ? 0 : tiltUnit * Metrics.wordTiltDegrees
        let opacity = Metrics.rowOpacities[min(entry.depth, Metrics.rowOpacities.count - 1)]
        let blur = Metrics.rowBlurs[min(entry.depth, Metrics.rowBlurs.count - 1)]

        let visual = WordVisuals.shared.visual(for: entry.word.text)
        let icon = visual.map {
            WordIcon(visual: $0, size: size * Metrics.iconScale, color: .white,
                     age: context.position - entry.word.start)
        }

        return HStack(spacing: size * Metrics.iconSpacing) {
            if side < 0.35 { icon }
            Text(entry.word.text)
                .font(context.font(size))
                .foregroundStyle(.white)
            if side >= 0.35 { icon }
        }
        .lineLimit(1)
        .fixedSize()
        .shadow(color: .black.opacity(isNewest ? 0.48 : 0.28),
                radius: isNewest ? 20 : 12,
                y: isNewest ? 4 : 2)
        .rotationEffect(.degrees(tilt))
        .offset(x: horizontalShift)
        .blur(radius: blur)
        .opacity(opacity)
    }

    private func wordTransition(depth: Int, seed: Double, reduceMotion: Bool) -> AnyTransition {
        if reduceMotion { return .opacity }
        let drift = (seededUnit(seed, salt: Salt.shift) * 2 - 1) * context.canvas.width * 0.045
        let insertion = AnyTransition.scale(scale: 0.78)
            .combined(with: .opacity)
            .combined(with: .offset(x: drift, y: -10))
        let removal = AnyTransition.scale(scale: 1.38)
            .combined(with: .opacity)
            .combined(with: .offset(x: -drift * 1.4, y: context.band * 0.12))
        return .asymmetric(insertion: insertion, removal: removal)
    }

    // MARK: Exact font measurement (no jumps or clipping across all Stanza fonts)

    private func fontSizes(for entries: [StackedWord]) -> [CGFloat] {
        guard !entries.isEmpty else { return [] }
        let settings = context.settings
        let reference = settings.font.font(size: 100)
        let capRatio = max(1, reference.capHeight) / 100
        let durations = context.line.words.map { max(0.01, $0.end - $0.start) }
        let mean = durations.reduce(0, +) / Double(max(1, durations.count))

        return entries.map { entry in
            let scale = Metrics.rowScales[min(entry.depth, Metrics.rowScales.count - 1)]
            let emphasis = min(max(sqrt(max(0.01, entry.word.end - entry.word.start) / mean),
                                   Metrics.emphasisRange.lowerBound), Metrics.emphasisRange.upperBound)
            let desiredCap = context.canvas.height * Metrics.capHeight * context.scale * scale * emphasis
            let maxWidth = context.canvas.width * Metrics.maxWordWidth * (entry.depth == 0 ? 1.0 : 0.85)
            let widthAt100 = (entry.word.text as NSString).size(withAttributes: [.font: reference]).width
            let fitted = widthAt100 > 0
                ? min(desiredCap / capRatio, maxWidth * 100 / widthAt100)
                : desiredCap / capRatio
            return max(14, fitted)
        }
    }
}
