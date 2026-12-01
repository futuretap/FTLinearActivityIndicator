// swift-tools-version:5.5
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "FTLinearActivityIndicator",
    platforms: [
		.iOS(.v13)
    ],
    products: [
        .library(
            name: "FTLinearActivityIndicator",
            targets: ["FTLinearActivityIndicator"])
    ],
    dependencies: [],
    targets: [
        .target(
            name: "FTLinearActivityIndicator",
            dependencies: [],
            path: "FTLinearActivityIndicator"),
        .testTarget(
            name: "FTLinearActivityIndicatorTests",
            dependencies: ["FTLinearActivityIndicator"],
            path: "Tests/FTLinearActivityIndicatorTests")
    ],
    swiftLanguageVersions: [.v5]
)
