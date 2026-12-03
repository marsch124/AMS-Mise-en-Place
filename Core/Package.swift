// swift-tools-version: 5.9
import PackageDescription

// The rules of AMS Mise en Place: recipe data, reading a web page, the Claude call, the iCloud file store.
// No screens in here — they live in App/Sources. Run the tests with `swift test --package-path Core`.
let package = Package(
    name: "RecipeCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "RecipeCore", targets: ["RecipeCore"])],
    targets: [
        .target(name: "RecipeCore"),
        .testTarget(name: "RecipeCoreTests", dependencies: ["RecipeCore"]),
    ]
)
