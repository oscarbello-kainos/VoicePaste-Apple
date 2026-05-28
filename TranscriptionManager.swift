import Speech
import Foundation

class TranscriptionManager {
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

    func transcribe(audioURL: URL, completion: @escaping (String?) -> Void) {
        guard let recognizer = recognizer, recognizer.isAvailable else {
            print("TranscriptionManager: recognizer unavailable")
            cleanup(audioURL)
            completion(nil)
            return
        }

        let request = SFSpeechURLRecognitionRequest(url: audioURL)
        request.shouldReportPartialResults = false
        request.requiresOnDeviceRecognition = true

        recognizer.recognitionTask(with: request) { [weak self] result, error in
            if let result = result, result.isFinal {
                self?.cleanup(audioURL)
                completion(result.bestTranscription.formattedString)
            } else if let error = error {
                print("TranscriptionManager: \(error)")
                self?.cleanup(audioURL)
                completion(nil)
            }
        }
    }

    private func cleanup(_ url: URL) {
        try? FileManager.default.removeItem(at: url)
    }
}
