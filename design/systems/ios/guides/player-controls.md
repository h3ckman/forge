# Player controls

The system's video player and its playback controls (play and pause, the scrubber, skip, volume, full screen, Picture in Picture, AirPlay); Thingforge uses them as they are for timelapses and recorded prints.

**SwiftUI:** AVKit's `VideoPlayer(player:videoOverlay:)` with an AVFoundation `AVPlayer`. **UIKit:** `AVPlayerViewController` (`player`, `showsPlaybackControls`, `allowsPictureInPicturePlayback`, `canStartPictureInPictureAutomaticallyFromInline`, `entersFullScreenWhenPlaybackBegins`, `exitsFullScreenWhenPlaybackEnds`, `contentOverlayView`), hosted in SwiftUI with `UIViewControllerRepresentable` when you need its full feature set. **Roles:** none in the controls: they're the system's glass. A caption overlay uses `text-primary` on a material.

## When to use
- Timelapses of finished prints, recorded clips of a print, and any video the app plays from a file or an HLS stream.
- **`VideoPlayer`** for a simple inline player in a card or a detail page. **`AVPlayerViewController`** when people need full screen, Picture in Picture, AirPlay and the full control set (a timelapse they'll watch closely).
- Not for the live printer webcam: Crowsnest usually serves MJPEG or WebRTC, which `AVPlayer` doesn't play. The live view is its own view, with the "Live camera viewer" pattern's glass toolbar (§2.10). Use the player only for recordings.
- Not for the layer preview's playback (that drives the 3D view, not a video): use the "Playback card" pattern with a `Slider`.
- Don't build your own transport controls over a video: the system's already float in glass.

## How it works
- The player shows the video aspect-fit; tapping it shows the controls, which hide again after a moment while playing.
- **Controls (iOS 26 and 27):** glass buttons for play and pause and skip back and forward in the middle, a scrubber with elapsed and remaining time along the bottom, and full screen, Picture in Picture, AirPlay, volume and a playback speed menu round the edges. The scrubber shows thumbnails while dragging when the asset provides them.
- **Overlay:** `VideoPlayer`'s `videoOverlay` (or `contentOverlayView` in UIKit) sits above the video and under the controls; use it for a caption ("Benchy · 2 h 14 min, 60× speed"), never for buttons.
- **Picture in Picture** keeps a timelapse playing in a small floating window while the reader goes back to the plate. It needs the audio background mode and an audio session of category `.playback`.
- **iPhone and iPad:** on iPhone, rotating to landscape enters full screen; on iPad the inline player grows into full screen within the window.

## How it appears and leaves
- **Full screen** grows from the inline player's frame and shrinks back into it; a swipe down on the video dismisses it.
- Controls fade in on a tap and fade out after a few seconds of playback; scrubbing stretches the scrubber's glass.
- Picture in Picture shrinks the video into a corner window that can be moved, stashed at the edge, or tapped to return.
- **Haptic:** none to add; any feedback while scrubbing comes from the system.
- **Reduce Motion:** full-screen transitions cross-fade instead of zooming.

## Accessibility
- VoiceOver reads every control and the time position; the scrubber adjusts with swipes up and down.
- Timelapses usually have no speech, but any clip with narration needs captions (the player shows the asset's subtitles and the reader's caption style).
- Dynamic Type applies to the time labels; Increase Contrast and Reduce Transparency make the control glass more opaque. Both are automatic.
- Describe silent timelapses in the caption overlay or next to the player, since VoiceOver can't describe the video.

## SwiftUI and UIKit
An inline timelapse with a caption overlay:

```swift
import AVKit
import SwiftUI

struct TimelapseInlineExample: View {
    let url: URL
    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player) {
            VStack {
                Spacer()
                Text("Benchy · 2 h 14 min at 60× speed")
                    .font(.footnote)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.ultraThinMaterial)
            }
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .accessibilityLabel("Timelapse of Benchy printing")
        .onAppear { player = AVPlayer(url: url) }
        .onDisappear { player?.pause() }
    }
}
```

The full player, with Picture in Picture, hosted in SwiftUI:

```swift
import AVFoundation
import AVKit
import SwiftUI

struct FullTimelapsePlayer: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        let controller = AVPlayerViewController()
        controller.player = AVPlayer(url: url)
        controller.allowsPictureInPicturePlayback = true
        controller.canStartPictureInPictureAutomaticallyFromInline = true
        controller.exitsFullScreenWhenPlaybackEnds = true
        return controller
    }

    func updateUIViewController(_ controller: AVPlayerViewController, context: Context) {}
}

struct TimelapseDetailExample: View {
    let url: URL

    var body: some View {
        FullTimelapsePlayer(url: url)
            .aspectRatio(16 / 9, contentMode: .fit)
            .navigationTitle("Timelapse")
    }
}
```

UIKit:

```swift
import AVKit
import UIKit

final class TimelapseViewController: UIViewController {
    private let url: URL

    init(url: URL) {
        self.url = url
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    func playFullScreen() {
        let controller = AVPlayerViewController()
        controller.player = AVPlayer(url: url)
        controller.allowsPictureInPicturePlayback = true
        present(controller, animated: true) {
            controller.player?.play()
        }
    }
}
```
