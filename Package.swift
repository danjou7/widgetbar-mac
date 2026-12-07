// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WidgetBar",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "WidgetBar", targets: ["WidgetBar"])
    ],
    targets: [
        .executableTarget(
            name: "WidgetBar",
            path: "Sources/WidgetBar",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)
