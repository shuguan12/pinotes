// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PiNotes",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "PiNotes", targets: ["PiNotes"])
    ],
    targets: [
        .executableTarget(
            name: "PiNotes",
            path: "Sources/PiNotes"
        )
    ]
)
