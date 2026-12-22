// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Daybreak",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "DaybreakCore"),
        .executableTarget(name: "Daybreak", dependencies: ["DaybreakCore"]),
        .executableTarget(name: "Checks", dependencies: ["DaybreakCore"]),
    ]
)
