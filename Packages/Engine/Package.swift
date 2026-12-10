// swift-tools-version: 6.3

import PackageDescription

let package = Package(
    name: "Engine",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "Engine", targets: ["Engine"])
    ],
    targets: [
        // Исходники Arasan лежат как есть, чтобы обновление было
        // копированием файлов. Своё — только ArasanBridge.cpp и заголовок.
        .target(
            name: "ArasanCore",
            // globals.cpp подключает эту таблицу через #include, поэтому
            // файл нужен на диске, но не как отдельная единица трансляции
            exclude: ["bitbase.cpp"],
            cxxSettings: [
                // заголовки движка лежат рядом с .cpp, а не в include/,
                // а дерево nnue ссылается на свой корень без префикса
                .headerSearchPath("."),
                .headerSearchPath("nnue"),
                .define("NDEBUG", .when(configuration: .release)),
                .define("USE_INTRINSICS"),
                .define("SMP_STATS"),
                // векторные инструкции ARM. На симуляторе под Intel это
                // не соберётся — там флаги придётся убрать.
                .define("SIMD"),
                .define("NEON")
            ]
        ),
        .target(
            name: "Engine",
            dependencies: ["ArasanCore"],
            resources: [.copy("Resources/arasanv8-20260906.nnue")]
        ),
        .testTarget(
            name: "EngineTests",
            dependencies: ["Engine"]
        )
    ],
    cxxLanguageStandard: .cxx20
)
