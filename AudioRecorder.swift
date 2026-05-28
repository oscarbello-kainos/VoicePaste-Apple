import AVFoundation
import Foundation

class AudioRecorder {
    private let engine = AVAudioEngine()
    private var audioFile: AVAudioFile?
    private var outputURL: URL?
    private var tapInstalled = false

    func start() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + ".wav")
        outputURL = url

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        guard format.channelCount > 0 else {
            print("AudioRecorder: no input channels — check microphone access")
            return
        }

        do {
            audioFile = try AVAudioFile(forWriting: url, settings: format.settings)
        } catch {
            print("AudioRecorder: failed to create audio file — \(error)")
            return
        }

        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            try? self?.audioFile?.write(from: buffer)
        }
        tapInstalled = true

        do {
            try engine.start()
        } catch {
            print("AudioRecorder: engine failed to start — \(error)")
            input.removeTap(onBus: 0)
            audioFile = nil
        }
    }

    func stop(completion: @escaping (URL?) -> Void) {
        engine.stop()
        if tapInstalled {
            engine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        audioFile = nil
        let url = outputURL
        outputURL = nil
        completion(url)
    }
}
