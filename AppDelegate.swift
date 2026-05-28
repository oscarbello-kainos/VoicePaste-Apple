import AppKit
import AVFoundation
import Speech

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var audioRecorder: AudioRecorder!
    private var transcriptionManager: TranscriptionManager!
    private var hotkeyMonitor: HotkeyMonitor!
    private var isRecording = false
    private var preferencesWindowController: PreferencesWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        requestPermissions()
        setupStatusItem()

        audioRecorder = AudioRecorder()
        transcriptionManager = TranscriptionManager()
        hotkeyMonitor = HotkeyMonitor(
            onStart: { [weak self] in self?.startRecording() },
            onStop:  { [weak self] in self?.stopAndTranscribe() }
        )
        hotkeyMonitor.start()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        setIcon(recording: false)
        rebuildMenu()
    }

    private func rebuildMenu() {
        let config = HotkeyConfig.load()
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Hold \(config.displayName) to dictate", action: nil, keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Preferences…", action: #selector(openPreferences), keyEquivalent: ","))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit VoicePaste", action: #selector(quit), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    @objc private func openPreferences() {
        preferencesWindowController = PreferencesWindowController()
        preferencesWindowController?.onConfigChanged = { [weak self] config in
            self?.hotkeyMonitor.update(config: config)
            self?.rebuildMenu()
        }
        NSApp.activate(ignoringOtherApps: true)
        preferencesWindowController?.showWindow(nil)
    }

    private func setIcon(recording: Bool) {
        DispatchQueue.main.async {
            self.statusItem.button?.title = recording ? "🔴" : "🎙"
        }
    }

    private func requestPermissions() {
        SFSpeechRecognizer.requestAuthorization { _ in }
        AVCaptureDevice.requestAccess(for: .audio) { _ in }
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(opts as CFDictionary)
    }

    private func startRecording() {
        guard !isRecording else { return }
        isRecording = true
        setIcon(recording: true)
        audioRecorder.start()
    }

    private func stopAndTranscribe() {
        guard isRecording else { return }
        isRecording = false

        audioRecorder.stop { [weak self] url in
            guard let self else { return }
            guard let url = url else {
                self.setIcon(recording: false)
                return
            }
            self.transcriptionManager.transcribe(audioURL: url) { text in
                DispatchQueue.main.async {
                    self.setIcon(recording: false)
                    guard let text = text, !text.isEmpty else { return }
                    PasteManager.paste(text)
                }
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotkeyMonitor.stop()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
