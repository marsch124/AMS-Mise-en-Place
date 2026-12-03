import SwiftUI
import Speech
import AVFoundation

// One-hand dictation for live notes: press once, talk, press again. English. The words appear in the notes as they are heard.
// Pressing Ingredient / Step / Time / Temperature while listening starts a new line with that word and keeps listening.
private final class RequestBox: @unchecked Sendable { var request: SFSpeechAudioBufferRecognitionRequest? }

@MainActor final class Dictation: ObservableObject {
    @Published var listening = false
    @Published var message: String?
    /// Called with the words heard in the current stretch (they replace the previous words of that stretch).
    var onText: ((String) -> Void)?
    /// Called when a new stretch starts by itself (the recogniser ends one after about a minute).
    var onNewStretch: (() -> Void)?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let engine = AVAudioEngine()
    private let box = RequestBox()
    private var task: SFSpeechRecognitionTask?

    func toggle() { listening ? stop() : start() }

    func start() {
        message = nil
        SFSpeechRecognizer.requestAuthorization { status in
            Task { @MainActor in
                guard status == .authorized else { self.message = "Allow Speech Recognition for this app in Settings, then try again."; return }
                AVAudioApplication.requestRecordPermission { ok in
                    Task { @MainActor in
                        guard ok else { self.message = "Allow the microphone for this app in Settings, then try again."; return }
                        self.begin()
                    }
                }
            }
        }
    }

    private func begin() {
        guard let recognizer, recognizer.isAvailable else { message = "Dictation is not available right now."; return }
        do {
            #if os(iOS)
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            #endif
            let input = engine.inputNode
            let b = box
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { buffer, _ in b.request?.append(buffer) }
            engine.prepare(); try engine.start()
            listening = true
            newTask()
        } catch { message = "Could not start the microphone."; stopEngine() }
    }

    private func newTask() {
        task?.cancel()
        guard let recognizer else { return }
        let req = SFSpeechAudioBufferRecognitionRequest()
        req.shouldReportPartialResults = true
        req.addsPunctuation = true
        if recognizer.supportsOnDeviceRecognition { req.requiresOnDeviceRecognition = true }
        box.request = req
        task = recognizer.recognitionTask(with: req) { [weak self] result, error in
            Task { @MainActor in
                guard let self, self.listening else { return }
                if let r = result {
                    self.onText?(r.bestTranscription.formattedString)
                    if r.isFinal { self.onNewStretch?(); self.newTask() }
                } else if error != nil { self.onNewStretch?(); self.newTask() }
            }
        }
    }

    /// A new line was started by a button: what is heard next belongs to the new line.
    func restartStretch() { if listening { newTask() } }

    func stop() { listening = false; task?.finish(); task = nil; stopEngine() }

    private func stopEngine() {
        box.request?.endAudio(); box.request = nil
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        listening = false
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }
}
