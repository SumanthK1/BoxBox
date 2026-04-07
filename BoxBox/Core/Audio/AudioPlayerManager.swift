import AVFoundation
import Combine
import Foundation

@MainActor
final class AudioPlayerManager: ObservableObject {
    @Published private(set) var activeClipID: String?
    @Published private(set) var activeClipTitle: String?
    @Published private(set) var isPlaying = false

    private var player: AVPlayer?
    private var playbackDidEndObserver: NSObjectProtocol?

    deinit {
        if let playbackDidEndObserver {
            NotificationCenter.default.removeObserver(playbackDidEndObserver)
        }
    }

    func togglePlayback(for clip: RadioClip) {
        if activeClipID == clip.id, isPlaying {
            pause()
            return
        }

        guard let url = playbackURL(for: clip.audioURL) else { return }

        player?.pause()
        player = AVPlayer(url: url)
        activeClipID = clip.id
        activeClipTitle = clip.title
        observePlaybackCompletion()
        player?.play()
        isPlaying = true
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func stop() {
        player?.pause()
        player = nil
        activeClipID = nil
        activeClipTitle = nil
        isPlaying = false
    }

    private func observePlaybackCompletion() {
        if let playbackDidEndObserver {
            NotificationCenter.default.removeObserver(playbackDidEndObserver)
        }

        guard let currentItem = player?.currentItem else { return }

        playbackDidEndObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: currentItem,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.isPlaying = false
            }
        }
    }

    private func playbackURL(for source: String) -> URL? {
        if let remoteURL = URL(string: source), remoteURL.scheme != nil {
            return remoteURL
        }

        let resourceName = (source as NSString).deletingPathExtension
        let fileExtension = (source as NSString).pathExtension

        if !fileExtension.isEmpty {
            return Bundle.main.url(forResource: resourceName, withExtension: fileExtension)
        }

        return Bundle.main.url(forResource: source, withExtension: nil)
    }
}
