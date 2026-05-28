import AppKit

class PreferencesWindowController: NSWindowController {
    private var localRecordingMonitor: Any?
    private var globalRecordingMonitor: Any?
    private var shortcutLabel: NSTextField!
    private var statusLabel: NSTextField!
    private var recordButton: NSButton!
    private var isRecordingShortcut = false
    var onConfigChanged: ((HotkeyConfig) -> Void)?

    convenience init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 160),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "VoicePaste Preferences"
        window.center()
        self.init(window: window)
        buildUI()
    }

    private func buildUI() {
        guard let v = window?.contentView else { return }

        let heading = NSTextField(labelWithString: "Hold-to-dictate shortcut")
        heading.font = .boldSystemFont(ofSize: 13)
        heading.frame = NSRect(x: 20, y: 120, width: 340, height: 18)
        v.addSubview(heading)

        shortcutLabel = NSTextField(labelWithString: currentLabel())
        shortcutLabel.frame = NSRect(x: 20, y: 94, width: 340, height: 18)
        v.addSubview(shortcutLabel)

        statusLabel = NSTextField(labelWithString: "Press any modifier key to record…")
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.font = .systemFont(ofSize: 11)
        statusLabel.frame = NSRect(x: 20, y: 70, width: 340, height: 16)
        statusLabel.isHidden = true
        v.addSubview(statusLabel)

        recordButton = NSButton(title: "Record New Shortcut", target: self, action: #selector(startRecording))
        recordButton.bezelStyle = .rounded
        recordButton.frame = NSRect(x: 20, y: 34, width: 170, height: 28)
        v.addSubview(recordButton)
    }

    private func currentLabel() -> String {
        "Current shortcut: \(HotkeyConfig.load().displayName)"
    }

    @objc private func startRecording() {
        stopRecording()
        isRecordingShortcut = true
        recordButton.isEnabled = false
        statusLabel.isHidden = false
        statusLabel.stringValue = "Press any modifier key to record…"

        localRecordingMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.captureShortcut(from: event)
            return event
        }

        globalRecordingMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.captureShortcut(from: event)
        }
    }

    private func captureShortcut(from event: NSEvent) {
        guard isRecordingShortcut,
              let entry = HotkeyConfig.knownKeys[event.keyCode],
              event.modifierFlags.contains(entry.flag)
        else { return }

        isRecordingShortcut = false
        let config = HotkeyConfig(keyCode: event.keyCode, displayName: entry.name)
        config.save()

        DispatchQueue.main.async {
            self.shortcutLabel.stringValue = self.currentLabel()
            self.statusLabel.stringValue = "Shortcut saved: \(entry.name)"
            self.recordButton.isEnabled = true
            self.stopRecording()
            self.onConfigChanged?(config)
        }
    }

    private func stopRecording() {
        if let m = localRecordingMonitor { NSEvent.removeMonitor(m) }
        if let m = globalRecordingMonitor { NSEvent.removeMonitor(m) }
        localRecordingMonitor = nil
        globalRecordingMonitor = nil
        isRecordingShortcut = false
    }

    override func close() {
        stopRecording()
        super.close()
    }
}
