import SwiftUI

/// Soft-focused album cover bathed in desaturated misty frosted-glass fog, drawn behind lyrics on
/// the lock screen. Semi-translucent so the macOS clock and password prompt remain legible.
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
                        .saturation(0.18)
                        .contrast(1.04)
                        .opacity(0.56)
                        .id(trackID)
                        .transition(.opacity)
                }
                .clipped()
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.7), value: trackID)

            // Creamy neutral frosted-glass haze matching the misty look of the reference video.
            LinearGradient(
                stops: [
                    .init(color: Color(white: 0.56, opacity: 0.24), location: 0.0),
                    .init(color: Color(white: 0.52, opacity: 0.16), location: 0.34),
                    .init(color: Color(white: 0.58, opacity: 0.22), location: 0.72),
                    .init(color: Color(white: 0.64, opacity: 0.30), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Soft drifting mist pockets for atmospheric depth without an animation loop.
            RadialGradient(
                colors: [.white.opacity(0.16), .clear],
                center: .topLeading,
                startRadius: 30,
                endRadius: 580
            )
            RadialGradient(
                colors: [.white.opacity(0.14), .clear],
                center: .bottomTrailing,
                startRadius: 20,
                endRadius: 620
            )
            RadialGradient(
                colors: [Color(white: 0.72, opacity: 0.12), .clear],
                center: .center,
                startRadius: 40,
                endRadius: 520
            )

            // Subtle dark edge vignette keeps white lyrics crisp while leaving the top clock airy.
            RadialGradient(
                stops: [
                    .init(color: .clear, location: 0.48),
                    .init(color: .black.opacity(0.24), location: 1.0)
                ],
                center: .center,
                startRadius: 140,
                endRadius: 960
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
