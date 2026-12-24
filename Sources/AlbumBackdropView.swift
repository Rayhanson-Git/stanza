import SwiftUI

/// Blurred album cover with subtle atmospheric fog and a gentle vignette, drawn behind lyrics on the lock screen.
/// Semi-translucent so the macOS lock-screen clock and password prompt underneath remain legible.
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
            // the enclosing ZStack and shifts the fog gradients or center vignette off-screen.
            Color.clear
                .overlay {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .opacity(0.42)
                        .id(trackID)
                        .transition(.opacity)
                }
                .clipped()
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.7), value: trackID)

            // Subtle dark scrim keeps bright album covers from washing out white lyrics.
            Color.black.opacity(0.18)

            // Atmospheric fog: a soft misty veil rising gently from the lower edge.
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.05), location: 0.0),
                    .init(color: .clear, location: 0.35),
                    .init(color: .white.opacity(0.07), location: 0.72),
                    .init(color: .white.opacity(0.14), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Soft corner mist wisps for gentle depth without any animated loop.
            RadialGradient(
                colors: [.white.opacity(0.10), .clear],
                center: .topLeading,
                startRadius: 20,
                endRadius: 520
            )
            RadialGradient(
                colors: [.white.opacity(0.08), .clear],
                center: .bottomTrailing,
                startRadius: 20,
                endRadius: 560
            )

            // Gentle edge vignette keeps focus on the lyrics.
            RadialGradient(
                stops: [
                    .init(color: .clear, location: 0.42),
                    .init(color: .black.opacity(0.28), location: 1.0)
                ],
                center: .center,
                startRadius: 120,
                endRadius: 900
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
