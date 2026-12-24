import SwiftUI

/// Soft-focused album cover with subtle atmospheric depth and a gentle edge vignette, drawn behind
/// lyrics on the lock screen. Keeps the real album cover colors visible (no milky white wash) while
/// maintaining crisp contrast for white lyrics and the macOS clock.
struct AlbumBackdropView: View {
    let image: NSImage
    let track: Track?
    let reduceMotion: Bool

    private var trackID: String {
        track.map { "\($0.title)\u{0}\($0.artist)\u{0}\($0.duration)" } ?? ""
    }

    var body: some View {
        ZStack {
            // Constrain the fill-scaled image via an overlay on Color.clear so it never expands
            // the enclosing ZStack and shifts the scrim or vignette off-screen.
            Color.clear
                .overlay {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .saturation(0.95)
                        .contrast(1.06)
                        .opacity(0.84)
                        .id(trackID)
                        .transition(.opacity)
                }
                .clipped()
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.7), value: trackID)

            // Gentle dark atmospheric scrim so bright album covers never wash out white lyrics.
            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.18), location: 0.0),
                    .init(color: .black.opacity(0.12), location: 0.38),
                    .init(color: .black.opacity(0.22), location: 0.75),
                    .init(color: .black.opacity(0.38), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Whisper of atmospheric haze in the lower half for gentle depth without turning white.
            RadialGradient(
                colors: [.white.opacity(0.06), .clear],
                center: .bottom,
                startRadius: 40,
                endRadius: 680
            )

            // Soft edge vignette focuses attention on the lyrics while keeping the album cover vivid.
            RadialGradient(
                stops: [
                    .init(color: .clear, location: 0.45),
                    .init(color: .black.opacity(0.34), location: 1.0)
                ],
                center: .center,
                startRadius: 120,
                endRadius: 960
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
