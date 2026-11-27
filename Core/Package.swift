// swift-tools-version: 5.9
// The rules of AMS Typing Tutors: keyboard, course, text making, scoring, statistics and saving.
// No screens here, so `swift test --package-path Core` runs anywhere in seconds.
import PackageDescription

let package = Package(
    name: "TypingCore",
    platforms: [.macOS(.v14)],
    products: [.library(name: "TypingCore", targets: ["TypingCore"])],
    targets: [
        .target(name: "TypingCore", resources: [.process("Resources")]),
        .testTarget(name: "TypingCoreTests", dependencies: ["TypingCore"]),
    ]
)
