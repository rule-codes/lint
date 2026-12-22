#if Rule
    public import Lint

    extension Lint.Rule {

        public static let `conflicting dependency url` = Lint.Rule(
            id: "conflicting dependency url",

            default: .warning,
            controls: [
                .init(
                    id: "conflicting dependency url absent resolution",
                    source: """
                        import PackageDescription

                        let package = Package(
                            name: "Fixture",
                            dependencies: [
                                .package(url: "https://github.com/rule-codes/interface", branch: "main")
                            ]
                        )
                        """,
                    path: "/Controls/ConflictingDependencyURL/Package.swift",
                    expectation: .clean
                ),
                .init(
                    id: "conflicting dependency url two spellings in one manifest",
                    source: """
                        import PackageDescription

                        let package = Package(
                            name: "Fixture",
                            dependencies: [
                                .package(url: "https://github.com/rule-codes/interface", branch: "main"),
                                .package(url: "https://github.com/coenttb/interface.git", branch: "main"),
                            ]
                        )
                        """,
                    path: "Package.swift",
                    expectation: .findings(1)
                ),
            ],
            observe: Lint.Rule.measured { source, severity in
                Lint.Rule.Package.conflicts(source: source, severity: severity)
            }
        )
    }
#endif
