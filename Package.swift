// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RedditPoster",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "RedditPoster",
            targets: ["RedditPoster"]
        ),
    ],
    targets: [
        .executableTarget(
            name: "RedditPoster",
            path: "Sources",
            resources: [
                .copy("Resources/AppIcon.icns")
            ]
        ),
    ]
)