// swift-tools-version: 6.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "ChessUI",
    defaultLocalization: "en",
    platforms: [.iOS(.v17)],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "ChessUI",
            targets: ["ChessUI"]
        ),
    ],
    dependencies : [
        .package(path: "../ChessCore")
    ], targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .target(
            name: "ChessUI",
            dependencies: [.product(name: "ChessCore", package: "ChessCore")],
            resources: [.process("Resources")]
        ),
        
    ],
    
    swiftLanguageModes: [.v6]
)
