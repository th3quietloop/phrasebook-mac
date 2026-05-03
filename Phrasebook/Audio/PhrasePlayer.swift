import Foundation
import AVFoundation

@MainActor
final class PhrasePlayer {
    static let shared = PhrasePlayer()

    private var player: AVAudioPlayer?

    func play(filename: String) -> Bool {
        guard let url = bundledAudioURL(for: filename) else { return false }
        do {
            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            if let size = attrs[.size] as? Int, size < 1024 {
                return false
            }
            let p = try AVAudioPlayer(contentsOf: url)
            p.prepareToPlay()
            p.play()
            self.player = p
            return true
        } catch {
            return false
        }
    }

    func stop() {
        player?.stop()
        player = nil
    }

    func bundledAudioURL(for filename: String) -> URL? {
        let stem = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension.isEmpty ? "m4a" : (filename as NSString).pathExtension
        if let url = Bundle.main.url(forResource: stem, withExtension: ext, subdirectory: "BuaComAudio") {
            return url
        }
        return Bundle.main.url(forResource: stem, withExtension: ext)
    }
}
