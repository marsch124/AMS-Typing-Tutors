import Carbon
import Foundation
import TypingCore

/// Reads the keyboard set on this Mac (System Settings › Keyboard › Text Input) and asks it what each key types,
/// alone and with Shift — so the drawn keyboard always shows the Mac's own letters (Swedish – Pro: å ä ö in place).
enum LayoutReader {
    static func current() -> KeyboardLayout {
        guard let src = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue() else { return .swedish }
        var name = "Keyboard"
        if let p = TISGetInputSourceProperty(src, kTISPropertyLocalizedName) {
            name = Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
        }
        guard let dataPtr = TISGetInputSourceProperty(src, kTISPropertyUnicodeKeyLayoutData) else { return .swedish }
        let data = Unmanaged<CFData>.fromOpaque(dataPtr).takeUnretainedValue() as Data
        var labels: [UInt16: (String, String)] = [:]
        data.withUnsafeBytes { raw in
            guard let base = raw.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else { return }
            for place in KeyboardLayout.isoPlaces where place.code != 49 {
                let alone = translate(base, code: place.code, shift: false)
                let shifted = translate(base, code: place.code, shift: true)
                labels[place.code] = (alone, shifted)
            }
        }
        let layout = KeyboardLayout.make(name: name, labels: labels)
        // A layout with almost no letters (an input method without keys) is no use for typing lessons.
        return layout.keys.filter { $0.base.first?.isLetter == true }.count >= 20 ? layout : .swedish
    }

    private static func translate(_ layout: UnsafePointer<UCKeyboardLayout>, code: UInt16, shift: Bool) -> String {
        var dead: UInt32 = 0
        var chars = [UniChar](repeating: 0, count: 4)
        var length = 0
        let mods: UInt32 = shift ? UInt32((shiftKey >> 8) & 0xFF) : 0
        let status = UCKeyTranslate(layout, code, UInt16(kUCKeyActionDisplay), mods, UInt32(LMGetKbdType()),
                                    OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, chars.count, &length, &chars)
        guard status == noErr, length > 0 else { return "" }
        let s = String(utf16CodeUnits: chars, count: length)
        return s.trimmingCharacters(in: .controlCharacters)
    }
}
