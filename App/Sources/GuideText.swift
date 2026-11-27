import SwiftUI

/// The parts of Settings › How it works. One picture each, a few short lines.
extension GuidePart {
    static let all: [GuidePart] = [
        GuidePart(title: "What it is", picture: nil, lines: [
            "A Mac app that teaches touch typing with all ten fingers, on your own keyboard.",
            "You start on the home row and add keys step by step.",
            "Lessons, free practice, four games and statistics keep you going.",
        ]),
        GuidePart(title: "Today", picture: "today", lines: [
            "The ring shows the minutes you typed today out of your daily goal.",
            "The flame counts the days in a row on which you reached the goal.",
            "Continue picks up your next lesson.",
            "Cards show the daily challenge, your speed this week and your weakest keys.",
            "A quote of the day sits at the bottom.",
        ]),
        GuidePart(title: "Learn — the course", picture: "learn", lines: [
            "30 lessons in four parts: home row, top row, bottom row, capitals and real text.",
            "A star needs the target speed with at least 95 % accuracy.",
            "Then the next lesson opens; the others stay locked.",
            "Each lesson shows its best speed and up to three stars.",
            "You can repeat any open lesson.",
        ]),
        GuidePart(title: "A lesson", picture: "lesson",
                  marks: [(1, CGPoint(x: 0.55, y: 0.06)), (2, CGPoint(x: 0.27, y: 0.125)), (3, CGPoint(x: 0.88, y: 0.125)),
                          (4, CGPoint(x: 0.43, y: 0.19)), (5, CGPoint(x: 0.38, y: 0.45)), (6, CGPoint(x: 0.735, y: 0.45)),
                          (7, CGPoint(x: 0.47, y: 0.66)), (8, CGPoint(x: 0.45, y: 0.73))],
                  lines: [
            "1 The lesson card: the new letters, the letters you know, and the way back to the course.",
            "2 Live tiles for speed, accuracy and time.",
            "3 How well the new letters are learnt.",
            "4 The text: the cursor has the colour of the finger to use, a red underlined letter was wrong at first press, and the cursor waits for the right key.",
            "5 The next key is in full colour.",
            "6 A dashed key is a new key.",
            "7 The hands: the finger to use lights up.",
            "8 The finger in words. Esc starts again, Tab brings a new text.",
            "While you type, the extras fade so only text and keys stand out.",
        ]),
        GuidePart(title: "After a run", picture: "result", lines: [
            "Speed, accuracy and mistakes come first.",
            "A lesson shows its stars; a new best makes confetti.",
            "A small chart shows your speed during the run.",
            "Keys to watch names the keys that went worst.",
            "Again (Esc) repeats the text, Return goes on.",
        ]),
        GuidePart(title: "Practice", picture: "practice", lines: [
            "Free typing against the clock: 30 seconds, 1 minute or 2 minutes.",
            "Choose common words, quotes, book openings or your weakest keys.",
            "Every letter counts for your statistics and today's goal.",
            "Your best speed shows on each card.",
        ]),
        GuidePart(title: "Arcade", picture: "arcade", lines: [
            "Four games: Ghost race, Falling words, Daily challenge and Word sprint.",
            "Each card shows your best.",
            "All games count towards today's goal.",
        ]),
        GuidePart(title: "Ghost race", picture: "ghost", lines: [
            "A faint cursor shows your best run on the same text.",
            "The first time, the ghost runs at an even 25 words a minute.",
            "The Ghost tile says how many letters you are ahead or behind.",
            "A faster finish becomes the new ghost.",
        ]),
        GuidePart(title: "Falling words", picture: "falling", lines: [
            "Words drift down; type each one before it lands.",
            "Type a word's first letter to pick it, the lowest one first.",
            "You have three lives.",
            "Every 8 words the level goes up and the words fall faster.",
            "Esc starts a new game.",
        ]),
        GuidePart(title: "Statistics", picture: "statistics", lines: [
            "Tiles for speed, best speed, accuracy and your streak.",
            "Charts of speed and accuracy over 30 days.",
            "Your keyboard turns redder the more a key was missed.",
            "Weakest keys, tricky letter pairs and personal bests.",
            "Practice days show the last 12 weeks.",
        ]),
        GuidePart(title: "Settings", picture: "settings", lines: [
            "Choose a key sound, the volume and the soft tone on a mistake.",
            "Set the daily goal: 5, 10, 15 or 20 minutes.",
            "Choose English, Swedish or both for the words.",
            "Switch the fading and the hands on or off.",
            "Every change applies and is saved at once.",
        ]),
        GuidePart(title: "Your data", picture: nil, lines: [
            "Everything is saved on this Mac only; nothing leaves it.",
            "A safety copy is made each day.",
            "The last 7 copies are kept.",
        ]),
    ]
}
