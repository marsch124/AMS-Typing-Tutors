import Foundation

/// The ten fingers. Each key on the keyboard belongs to one of them; the app colours keys, the caret
/// and the drawn hands by finger, so "which finger" is always one colour.
public enum Finger: String, Codable, CaseIterable, Sendable {
    case leftPinky, leftRing, leftMiddle, leftIndex, thumb, rightIndex, rightMiddle, rightRing, rightPinky

    public var isLeft: Bool { [.leftPinky, .leftRing, .leftMiddle, .leftIndex].contains(self) }

    /// Plain words, as the app says them under the keyboard.
    public var name: String {
        switch self {
        case .leftPinky: return "left little finger"
        case .leftRing: return "left ring finger"
        case .leftMiddle: return "left middle finger"
        case .leftIndex: return "left index finger"
        case .thumb: return "thumb"
        case .rightIndex: return "right index finger"
        case .rightMiddle: return "right middle finger"
        case .rightRing: return "right ring finger"
        case .rightPinky: return "right little finger"
        }
    }
}

/// One key as it sits on the keyboard. `code` is the Mac's own number for the physical key, so a
/// key keeps its place and finger whatever letters the layout puts on it.
public struct KeyCap: Identifiable, Hashable, Codable, Sendable {
    public var code: UInt16
    public var row: Int                 // 0 = numbers, 1 = top letters, 2 = home row, 3 = bottom, 4 = space
    public var base: String             // what the key types alone, e.g. "a"
    public var shifted: String          // what it types with Shift, e.g. "A"
    public var finger: Finger
    public var width: Double = 1        // in key widths
    public var isHomeBump: Bool = false // F and J carry a small bump
    public var id: UInt16 { code }

    public init(code: UInt16, row: Int, base: String, shifted: String, finger: Finger, width: Double = 1, isHomeBump: Bool = false) {
        self.code = code; self.row = row; self.base = base; self.shifted = shifted
        self.finger = finger; self.width = width; self.isHomeBump = isHomeBump
    }

    /// The big letter printed on the key.
    public var label: String {
        if base == " " { return "space" }
        let up = base.uppercased()
        return up.count == 1 ? up : base
    }
}

/// Where a character is typed: which key, and whether Shift is held (and with which hand).
public struct KeyStroke: Equatable, Sendable {
    public var key: KeyCap
    public var shift: Bool
    /// Touch typists press Shift with the other hand.
    public var shiftFinger: Finger? { shift ? (key.finger.isLeft ? .rightPinky : .leftPinky) : nil }
    /// The finger that does the main work for this character.
    public var finger: Finger { key.finger }
}

/// A whole keyboard: rows of keys with their fingers, as the Mac's own layout labels them.
public struct KeyboardLayout: Codable, Equatable, Sendable {
    public var name: String
    public var keys: [KeyCap]

    public init(name: String, keys: [KeyCap]) { self.name = name; self.keys = keys }

    public func row(_ r: Int) -> [KeyCap] { keys.filter { $0.row == r } }

    /// Which key and Shift type this character. Nil for characters the layout has no key for.
    public func stroke(for ch: Character) -> KeyStroke? {
        let s = String(ch)
        if let k = keys.first(where: { $0.base == s }) { return KeyStroke(key: k, shift: false) }
        if let k = keys.first(where: { $0.shifted == s }) { return KeyStroke(key: k, shift: true) }
        // Upper case of a letter that is only stored in lower case.
        let lower = s.lowercased()
        if lower != s, let k = keys.first(where: { $0.base == lower }) { return KeyStroke(key: k, shift: true) }
        return nil
    }

    public func key(code: UInt16) -> KeyCap? { keys.first { $0.code == code } }

    /// The physical keys of a Mac ISO keyboard (Sweden, Germany, most of Europe), row by row, with the finger that
    /// types each one in touch typing. Labels come from the layout; these are the places.
    public static let isoPlaces: [(code: UInt16, row: Int, finger: Finger)] = [
        (10, 0, .leftPinky), (18, 0, .leftPinky), (19, 0, .leftRing), (20, 0, .leftMiddle), (21, 0, .leftIndex),
        (23, 0, .leftIndex), (22, 0, .rightIndex), (26, 0, .rightIndex), (28, 0, .rightMiddle), (25, 0, .rightRing),
        (29, 0, .rightPinky), (27, 0, .rightPinky), (24, 0, .rightPinky),
        (12, 1, .leftPinky), (13, 1, .leftRing), (14, 1, .leftMiddle), (15, 1, .leftIndex), (17, 1, .leftIndex),
        (16, 1, .rightIndex), (32, 1, .rightIndex), (34, 1, .rightMiddle), (31, 1, .rightRing), (35, 1, .rightPinky),
        (33, 1, .rightPinky), (30, 1, .rightPinky),
        (0, 2, .leftPinky), (1, 2, .leftRing), (2, 2, .leftMiddle), (3, 2, .leftIndex), (5, 2, .leftIndex),
        (4, 2, .rightIndex), (38, 2, .rightIndex), (40, 2, .rightMiddle), (37, 2, .rightRing), (41, 2, .rightPinky),
        (39, 2, .rightPinky), (42, 2, .rightPinky),
        (50, 3, .leftPinky), (6, 3, .leftPinky), (7, 3, .leftRing), (8, 3, .leftMiddle), (9, 3, .leftIndex),
        (11, 3, .leftIndex), (45, 3, .rightIndex), (46, 3, .rightIndex), (43, 3, .rightMiddle), (47, 3, .rightRing),
        (44, 3, .rightPinky),
        (49, 4, .thumb),
    ]

    /// Builds a layout from the Mac's labels: `labels[code] = (alone, with Shift)`. Keys without a label are left out.
    public static func make(name: String, labels: [UInt16: (String, String)]) -> KeyboardLayout {
        var keys: [KeyCap] = []
        for p in isoPlaces {
            if p.code == 49 { keys.append(KeyCap(code: 49, row: 4, base: " ", shifted: " ", finger: .thumb, width: 6)); continue }
            guard let l = labels[p.code], !l.0.isEmpty else { continue }
            keys.append(KeyCap(code: p.code, row: p.row, base: l.0, shifted: l.1.isEmpty ? l.0 : l.1, finger: p.finger,
                               isHomeBump: p.code == 3 || p.code == 38))
        }
        return KeyboardLayout(name: name, keys: keys)
    }

    /// Swedish – Pro, as a Mac draws it. Used when the Mac's own layout can't be read, in pictures and in tests.
    public static let swedish: KeyboardLayout = {
        let t: [UInt16: (String, String)] = [
            10: ("§", "°"), 18: ("1", "!"), 19: ("2", "\""), 20: ("3", "#"), 21: ("4", "€"), 23: ("5", "%"), 22: ("6", "&"),
            26: ("7", "/"), 28: ("8", "("), 25: ("9", ")"), 29: ("0", "="), 27: ("+", "?"), 24: ("´", "`"),
            12: ("q", "Q"), 13: ("w", "W"), 14: ("e", "E"), 15: ("r", "R"), 17: ("t", "T"), 16: ("y", "Y"), 32: ("u", "U"),
            34: ("i", "I"), 31: ("o", "O"), 35: ("p", "P"), 33: ("å", "Å"), 30: ("¨", "^"),
            0: ("a", "A"), 1: ("s", "S"), 2: ("d", "D"), 3: ("f", "F"), 5: ("g", "G"), 4: ("h", "H"), 38: ("j", "J"),
            40: ("k", "K"), 37: ("l", "L"), 41: ("ö", "Ö"), 39: ("ä", "Ä"), 42: ("'", "*"),
            50: ("<", ">"), 6: ("z", "Z"), 7: ("x", "X"), 8: ("c", "C"), 9: ("v", "V"), 11: ("b", "B"), 45: ("n", "N"),
            46: ("m", "M"), 43: (",", ";"), 47: (".", ":"), 44: ("-", "_"),
        ]
        return make(name: "Swedish – Pro", labels: t)
    }()
}
