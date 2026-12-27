// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "report-format-nested-fixture",
  platforms: [.macOS(.v27)],
  dependencies: [
    .package(url: "https://github.com/rule-codes/lint", branch: "main", traits: ["Runner"])
  ],
  targets: [
    .executableTarget(
      name: "Lint Runner",
      dependencies: [
        .product(name: "Lint Engine", package: "lint")
      ]
    )
  ],
  swiftLanguageModes: [.v6]
)
