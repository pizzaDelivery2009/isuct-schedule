// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ScheduleKit",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10),
        .macOS(.v14)
    ],
    products: [
        .library(name: "ScheduleKit", targets: ["ScheduleKit"])
    ],
    dependencies: [
        .package(url: "https://github.com/scinfu/SwiftSoup", from: "1.7.4")
    ],
    targets: [
        .target(
            name: "ScheduleKit",
            dependencies: ["SwiftSoup"]
        ),
        .testTarget(
            name: "ScheduleKitTests",
            dependencies: ["ScheduleKit"],
            resources: [.process("Fixtures")]
        )
    ]
)
