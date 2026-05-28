import AppKit

class HotkeyMonitor {
    private var monitor: Any?
    private let onStart: () -> Void
    private let onStop: () -> Void
    private var config: HotkeyConfig

    init(onStart: @escaping () -> Void, onStop: @escaping () -> Void) {
        self.onStart = onStart
        self.onStop = onStop
        self.config = HotkeyConfig.load()
    }

    func update(config: HotkeyConfig) {
        let wasRunning = monitor != nil
        if wasRunning { stop() }
        self.config = config
        if wasRunning { start() }
    }

    func start() {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            guard let self, event.keyCode == self.config.keyCode else { return }
            if event.modifierFlags.contains(self.config.modifierFlag) {
                self.onStart()
            } else {
                self.onStop()
            }
        }
    }

    func stop() {
        if let m = monitor { NSEvent.removeMonitor(m) }
        monitor = nil
    }
}
