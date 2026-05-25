// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PetGuardAI",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "PetGuardAI",
            targets: ["PetGuardAI"]
        ),
    ],
    dependencies: [
    ],
    targets: [
        .target(
            name: "PetGuardAI",
            path: "PetGuardAI",
            exclude: [
                "Resources/Info.plist",
            ]
        ),
        .testTarget(
            name: "PetGuardAITests",
            dependencies: ["PetGuardAI"],
            path: "PetGuardAITests"
        ),
    ]
)
