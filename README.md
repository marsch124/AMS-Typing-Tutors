# AMS Typing Tutors

A Mac app that teaches touch typing with all ten fingers, on your own keyboard. A course of 30 lessons from the home row to real texts, free practice, four Arcade games (Ghost race, Falling words, Daily challenge, Word sprint) and statistics. Version 0.1 (build 1).

## Build
```
xcodegen generate
open AMSTypingTutors.xcodeproj
```
The rules live in `Core/` (package `TypingCore`), the screens in `App/`. The full specification is `Docs/SPEC.md`.

## Rule tests
```
swift test --package-path Core
```

## Pictures for How it works
```
"AMS Typing Tutors" --pictures <folder>
```
Draws every page with invented values, by day and by night (`<name>-day.png`, `<name>-night.png`), then quits. Nothing is saved.

## Where the data lives
`~/Library/Application Support/AMS Typing Tutors/progress.json`, with a safety copy each day (the last 7) in `Safety copies`. Nothing leaves the Mac.

## Credits
Word lists: the 1,000 most common English and Swedish words (`Core/Sources/TypingCore/Resources/words-en.txt`, `words-sv.txt`). A `SOURCES.md` with their sources and with the sources of the quotes and book openings is not there yet; add it before the texts are shipped.
