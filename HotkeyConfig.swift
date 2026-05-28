import AppKit

struct HotkeyConfig: Codable {
    var keyCode: UInt16
    var displayName: String

    static let `default` = HotkeyConfig(keyCode: 55, displayName: "Left ⌘")

    static let knownKeys: [UInt16: (name: String, flag: NSEvent.ModifierFlags)] = [
        54: ("Right ⌘", .command),
        55: ("Left ⌘",  .command),
        56: ("Left ⇧",  .shift),
        58: ("Left ⌥",  .option),
        59: ("Left ⌃",  .control),
        60: ("Right ⇧", .shift),
        61: ("Right ⌥", .option),
        62: ("Right ⌃", .control),
        63: ("Fn",       .function)
    ]

    var modifierFlag: NSEvent.ModifierFlags {
        HotkeyConfig.knownKeys[keyCode]?.flag ?? .option
    }

    static func load() -> HotkeyConfig {
        guard let data = UserDefaults.standard.data(forKey: "hotkeyConfig"),
              let config = try? JSONDecoder().decode(HotkeyConfig.self, from: data)
        else { return .default }
        return config
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: "hotkeyConfig")
        }
    }
}
