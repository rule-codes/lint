public import Lint_Place

extension Lint.Definition {
    public static var `conflicting dependency url`: Self {
        Lint.Definition(
            Rule::Rule(
                "conflicting dependency url",
                statement: "one package has one spelling in every manifest of a graph; two spellings make SwiftPM walk every dependency "
                    + "path to reconcile them.",
                reason: nil,
                basis: .judgement(nil),
                fix: nil,
                cases: [
                    .init(
                        "pinned, spelled here",
                        "one package has one spelling in every manifest of a graph; two spellings make SwiftPM walk every dependency "
                            + "path to reconcile them. `‹identity›` is pinned at `‹pinned›`, but this manifest spells it `‹url›`; spell it one "
                            + "way in every manifest of the graph, or move the pin of the package that spells it differently."
                    ),
                    .init(
                        "pinned, spelled in a dependency",
                        "one package has one spelling in every manifest of a graph; two spellings make SwiftPM walk every dependency "
                            + "path to reconcile them. `‹identity›` is pinned at `‹pinned›`, but `‹manifest›:‹line›` spells it `‹url›`; spell "
                            + "it one way in every manifest of the graph, or move the pin of the package that spells it differently."
                    ),
                    .init(
                        "spelled twice",
                        "one package has one spelling in every manifest of a graph; two spellings make SwiftPM walk every dependency "
                            + "path to reconcile them. This manifest spells `‹identity›` as `‹first›` and as `‹second›`; keep one."
                    ),
                ],
                check: .detector(
                    sees: "the dependency URLs of the root manifest and the checkouts against the pins, or of one manifest against each "
                        + "other when nothing is pinned",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .passes(
                    "absent resolution",
                    at: "/Controls/ConflictingDependencyURL/Package.swift",
                    """
                    import PackageDescription

                    let package = Package(
                        name: "Fixture",
                        dependencies: [
                            .package(url: "https://github.com/rule-codes/interface", branch: "main")
                        ]
                    )
                    """
                ),
                .breach(
                    "two spellings in one manifest",
                    at: "Package.swift",
                    """
                    import PackageDescription

                    let package = Package(
                        name: "Fixture",
                        dependencies: [
                            .package(url: "https://github.com/rule-codes/interface", branch: "main"),
                            .package(url: "https://github.com/coenttb/interface.git", branch: "main"),
                        ]
                    )
                    """
                ),
            ]
        )
    }
}
