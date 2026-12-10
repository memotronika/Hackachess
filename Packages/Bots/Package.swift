// swift-tools-version: 6.3

import PackageDescription

// Слои (границы держит компилятор через зависимости целей):
//
//   приложение ──► BotsPresentation ──► BotsDomain ◄── BotsData ◄── приложение
//
// - BotsDomain:       модели, правила, сценарии, протоколы. Знает только ChessCore.
// - BotsData:         реализации протоколов Domain: UserDefaults и движок Arasan.
// - BotsPresentation: ViewModel и экраны. Видит Domain, не видит Data.
// Приложение — composition root: стыкует Data, движок и router с Presentation.
let package = Package(
    name: "Bots",
    defaultLocalization: "en",
    platforms: [.iOS(.v17)],
    products: [
        // Один продукт на три слоя: приложение подключает пакет целиком,
        // а границы между слоями держат цели внутри.
        .library(
            name: "Bots",
            targets: ["BotsDomain", "BotsData", "BotsPresentation"]
        )
    ],
    dependencies: [
        .package(path: "../ChessCore"),
        .package(path: "../ChessUI"),
        .package(path: "../Engine"),
    ],
    targets: [
        .target(
            name: "BotsDomain",
            dependencies: [
                .product(name: "ChessCore", package: "ChessCore"),
            ]
        ),
        .target(
            name: "BotsData",
            dependencies: [
                "BotsDomain",
                .product(name: "ChessCore", package: "ChessCore"),
                .product(name: "Engine", package: "Engine"),
            ]
        ),
        .target(
            name: "BotsPresentation",
            dependencies: [
                "BotsDomain",
                .product(name: "ChessCore", package: "ChessCore"),
                .product(name: "ChessUI", package: "ChessUI"),
            ],
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "BotsDomainTests",
            dependencies: [
                "BotsDomain",
                .product(name: "ChessCore", package: "ChessCore"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
