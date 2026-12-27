import Lint_Place

#if Rule
    import Lint
    import Lint_Rule_Scope
    import Lint_Rule_Test_Support
    import Testing

    @testable import Lint_Rule_Package

    extension `Lint.Rule Tests` {
        @Suite
        struct `conflicting dependency url Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension `Lint.Rule Tests`.`conflicting dependency url Tests` {
        static func manifest(_ dependencies: Swift::String) -> Swift::String {
            """
            // swift-tools-version: 6.4
            import PackageDescription

            let package = Package(
                name: "fixture",
                dependencies: [
            \(dependencies)
                ]
            )
            """
        }

        static func resolved(_ pins: [(identity: Swift::String, location: Swift::String)]) -> Swift::String {
            let objects = pins.map { pin in
                """
                    {
                      "identity" : "\(pin.identity)",
                      "kind" : "remoteSourceControl",
                      "location" : "\(pin.location)",
                      "state" : {
                        "branch" : "main",
                        "revision" : "6471fa9000000000000000000000000000000000"
                      }
                    }
                """
            }
            return """
                {
                  "originHash" : "0",
                  "pins" : [
                \(objects.joined(separator: ",\n"))
                  ],
                  "version" : 3
                }
                """
        }

        static func findings(_ fixture: borrowing Lint.Source.Fixture) -> [Diagnostic.Record] {
            Lint.Rule.`conflicting dependency url`.observe(fixture.parsed("Package.swift"), .warning).findings
        }

        static func line(_ record: Diagnostic.Record) -> Swift::String {
            record.location.description.split(separator: ":").dropLast().last.map(Swift::String.init) ?? ""
        }
    }

    extension `Lint.Rule Tests`.`conflicting dependency url Tests`.Unit {
        @Test
        func `conflict in the root manifest is flagged`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                    #"        .package(url: "https://github.com/swift-molecules/swift-interface.git", branch: "main"),"#
                ),
                "Package.resolved": `Lint.Rule Tests`.`conflicting dependency url Tests`.resolved([
                    ("swift-interface", "https://github.com/coenttb/swift-interface.git")
                ]),
            ])
            let findings = `Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture)
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(findings[0].identifier == "conflicting dependency url")
                #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.line(findings[0]) == "7")
                #expect(findings[0].message.contains("`swift-interface` is pinned at `https://github.com/coenttb/swift-interface.git`"))
                #expect(findings[0].message.contains("this manifest spells it `https://github.com/swift-molecules/swift-interface.git`"))
            }
        }

        @Test
        func `conflict in a checkout manifest is flagged`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                    """
                            .package(url: "https://github.com/coenttb/swift-interface.git", branch: "main"),
                            .package(url: "https://github.com/coenttb/swift-interface-composable-architecture", branch: "main"),
                    """
                ),
                "Package.resolved": `Lint.Rule Tests`.`conflicting dependency url Tests`.resolved([
                    ("swift-interface", "https://github.com/coenttb/swift-interface.git"),
                    ("swift-interface-composable-architecture", "https://github.com/coenttb/swift-interface-composable-architecture"),
                ]),
                ".build/checkouts/swift-interface-composable-architecture/Package.swift":
                    `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                        #"        .package(url: "https://github.com/swift-molecules/swift-interface.git", branch: "main"),"#
                    ),
                ".build/checkouts/swift-interface/Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(""),
            ])
            let findings = `Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture)
            #expect(findings.count == 1)
            if findings.count == 1 {
                #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.line(findings[0]) == "7")
                #expect(
                    findings[0].message.contains(
                        "`.build/checkouts/swift-interface-composable-architecture/Package.swift:7` spells it "
                            + "`https://github.com/swift-molecules/swift-interface.git`"
                    )
                )
            }
        }

        @Test
        func `checkout directory is found case-insensitively`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                    #"        .package(url: "https://github.com/pointfreeco/Swift-Dependencies", from: "1.0.0"),"#
                ),
                "Package.resolved": `Lint.Rule Tests`.`conflicting dependency url Tests`.resolved([
                    ("swift-dependencies", "https://github.com/pointfreeco/Swift-Dependencies"),
                    ("swift-clocks", "https://github.com/pointfreeco/swift-clocks"),
                ]),
                ".build/checkouts/Swift-Dependencies/Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                    #"        .package(url: "https://github.com/someone-else/swift-clocks", from: "1.0.0"),"#
                ),
            ])
            let findings = `Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture)
            #expect(findings.count == 1)
            #expect(findings.first?.message.contains("`swift-clocks`") == true)
        }
    }

    extension `Lint.Rule Tests`.`conflicting dependency url Tests`.`Edge Case` {
        @Test
        func `canonically equal spellings are clean`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                    """
                            .package(url: "https://github.com/Coenttb/Swift-Interface/", branch: "main"),
                            .package(url: "https://github.com/coenttb/swift-interface-composable-architecture", branch: "main"),
                    """
                ),
                "Package.resolved": `Lint.Rule Tests`.`conflicting dependency url Tests`.resolved([
                    ("swift-interface", "https://github.com/coenttb/swift-interface.git"),
                    ("swift-interface-composable-architecture", "https://github.com/coenttb/swift-interface-composable-architecture"),
                ]),
                ".build/checkouts/swift-interface-composable-architecture/Package.swift":
                    `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                        """
                                .package(url: "git@github.com:coenttb/swift-interface.git", branch: "main"),
                                .package(url: "ssh://git@github.com/coenttb/swift-interface", branch: "main"),
                                .package(url: "http://github.com/COENTTB/swift-interface.git/", branch: "main"),
                        """
                    ),
            ])
            #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture).isEmpty)
        }

        @Test
        func `unpinned identity spelled two ways is clean`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                    """
                            .package(url: "https://github.com/pointfreeco/swift-dependencies", from: "1.0.0"),
                            .package(url: "https://github.com/swiftlang/swift-docc-plugin", from: "1.0.0"),
                    """
                ),
                "Package.resolved": `Lint.Rule Tests`.`conflicting dependency url Tests`.resolved([
                    ("swift-dependencies", "https://github.com/pointfreeco/swift-dependencies")
                ]),
                ".build/checkouts/swift-dependencies/Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                    #"        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.0.0"),"#
                ),
            ])
            #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture).isEmpty)
        }

        @Test
        func `absent Package resolved is clean`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                    #"        .package(url: "https://github.com/swift-molecules/swift-interface.git", branch: "main"),"#
                )
            ])
            #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture).isEmpty)
        }

        @Test
        func `non-manifest files never fire`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Sources/A/File.swift": #"let url = "https://github.com/swift-molecules/swift-interface.git""#,
                "Sources/A/Package.resolved": `Lint.Rule Tests`.`conflicting dependency url Tests`.resolved([
                    ("swift-interface", "https://github.com/coenttb/swift-interface.git")
                ]),
            ])
            let parsed = fixture.parsed("Sources/A/File.swift")
            #expect(Lint.Rule.`conflicting dependency url`.observe(parsed, .warning).findings.isEmpty)
        }

        @Test
        func `controls hold`() {
            for outcome in Lint.Rule.`conflicting dependency url`.outcomes() {
                #expect(outcome.holds, "\(outcome)")
            }
        }
    }

    extension `Lint.Rule Tests`.`conflicting dependency url Tests`.`Edge Case` {
        @Test
        func `canonical location drops scheme user git suffix and slash`() {
            let expected = "github.com/coenttb/swift-interface"
            #expect(Lint.Rule.Package.canonical(location: "https://github.com/coenttb/swift-interface.git") == expected)
            #expect(Lint.Rule.Package.canonical(location: "git@github.com:coenttb/swift-interface.git") == expected)
            #expect(Lint.Rule.Package.canonical(location: "ssh://git@github.com/coenttb/swift-interface") == expected)
            #expect(Lint.Rule.Package.canonical(location: "HTTPS://GitHub.com/Coenttb/Swift-Interface/") == expected)
            #expect(
                Lint.Rule.Package.canonical(location: "https://github.com/swift-molecules/swift-interface.git")
                    != expected
            )
        }

        @Test
        func `version 1 and escaped-slash resolutions are read`() {
            let version1 = """
                {
                  "object": {
                    "pins": [
                      {
                        "package": "Swift-Interface",
                        "repositoryURL": "https:\\/\\/github.com\\/coenttb\\/Swift-Interface.git",
                        "state": { "branch": "main", "revision": "0", "version": null }
                      }
                    ]
                  },
                  "version": 1
                }
                """
            #expect(
                Lint.Rule.Package.pins(version1)
                    == ["swift-interface": "https://github.com/coenttb/Swift-Interface.git"]
            )
        }

        @Test
        func `several conflicting spellings each report`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(
                    """
                            .package(url: "https://github.com/swift-molecules/swift-interface.git", branch: "main"),
                            .package(url: "https://github.com/swift-atoms/swift-interface.git", branch: "main"),
                    """
                ),
                "Package.resolved": `Lint.Rule Tests`.`conflicting dependency url Tests`.resolved([
                    ("swift-interface", "https://github.com/coenttb/swift-interface.git")
                ]),
            ])
            let findings = `Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture)
            #expect(findings.map(`Lint.Rule Tests`.`conflicting dependency url Tests`.line) == ["7", "8"])
        }
    }

    extension `Lint.Rule Tests`.`conflicting dependency url Tests` {
        static func checkout(uses: Swift::String, helpers: Swift::String = "") -> Swift::String {
            """
            // swift-tools-version: 6.4
            import PackageDescription

            let package = Package(
                name: "tca",
                products: [.library(name: "Feature", targets: ["Feature"])],
                traits: [.trait(name: "Dependencies")],
                dependencies: [
                    .package(url: "https://github.com/pointfreeco/swift-dependencies", branch: "main"),
                ],
                targets: [
                    .target(name: "Feature", dependencies: [\(uses)]),
                    .target(name: "Helpers", dependencies: [\(helpers)]),
                ]
            )
            """
        }

        static func graph(root traits: Swift::String, checkout: Swift::String) throws -> Lint.Source.Fixture {
            try Lint.Source.Fixture(files: [
                "Package.swift": manifest(
                    """
                            .package(url: "https://github.com/swift-compositions/swift-dependencies.git", branch: "main"),
                            .package(url: "https://github.com/pointfreeco/tca", branch: "main", traits: [\(traits)]),
                    """
                ),
                "Package.resolved": resolved([
                    ("swift-dependencies", "https://github.com/swift-compositions/swift-dependencies.git"),
                    ("tca", "https://github.com/pointfreeco/tca"),
                ]),
                ".build/checkouts/tca/Package.swift": checkout,
                ".build/checkouts/swift-dependencies/Package.swift": manifest(""),
            ])
        }
    }

    extension `Lint.Rule Tests`.`conflicting dependency url Tests`.`Edge Case` {
        @Test
        func `a checkout's spelling used only under a trait no one enables is clean`() throws {
            let fixture = try `Lint.Rule Tests`.`conflicting dependency url Tests`.graph(
                root: "",
                checkout: `Lint.Rule Tests`.`conflicting dependency url Tests`.checkout(
                    uses: #".product(name: "Dependencies", package: "swift-dependencies", condition: .when(traits: ["Dependencies"]))"#
                )
            )
            #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture).isEmpty)
        }

        @Test
        func `a checkout that is pinned and that no manifest asks for keeps its default traits`() throws {
            typealias Tests = `Lint.Rule Tests`.`conflicting dependency url Tests`
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": Tests.manifest(
                    #"        .package(url: "https://github.com/swift-compositions/swift-dependencies.git", branch: "main"),"#
                ),
                "Package.resolved": Tests.resolved([
                    ("swift-dependencies", "https://github.com/swift-compositions/swift-dependencies.git"),
                    ("tca", "https://github.com/pointfreeco/tca"),
                ]),
                ".build/checkouts/tca/Package.swift": Tests.checkout(uses: #".product(name: "Dependencies", package: "swift-dependencies")"#),
            ])
            #expect(Tests.findings(fixture).count == 1)
        }

        @Test
        func `a checkout's spelling used only by a target no product reaches is clean`() throws {
            let fixture = try `Lint.Rule Tests`.`conflicting dependency url Tests`.graph(
                root: "",
                checkout: `Lint.Rule Tests`.`conflicting dependency url Tests`.checkout(
                    uses: "",
                    helpers: #".product(name: "Dependencies", package: "swift-dependencies")"#
                )
            )
            #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture).isEmpty)
        }

        @Test
        func `a checkout's spelling a product's target uses is flagged`() throws {
            let fixture = try `Lint.Rule Tests`.`conflicting dependency url Tests`.graph(
                root: "",
                checkout: `Lint.Rule Tests`.`conflicting dependency url Tests`.checkout(
                    uses: #".product(name: "Dependencies", package: "swift-dependencies")"#
                )
            )
            #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture).count == 1)
        }

        @Test
        func `a checkout's spelling used under a trait the graph enables is flagged`() throws {
            let fixture = try `Lint.Rule Tests`.`conflicting dependency url Tests`.graph(
                root: #""Dependencies""#,
                checkout: `Lint.Rule Tests`.`conflicting dependency url Tests`.checkout(
                    uses: #".product(name: "Dependencies", package: "swift-dependencies", condition: .when(traits: ["Dependencies"]))"#
                )
            )
            #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture).count == 1)
        }
    }

    extension `Lint.Rule Tests`.`conflicting dependency url Tests`.Unit {
        @Test(arguments: [
            ("https://GitHub.com/a/B.git/", "github.com/a/b"), ("git@github.com:a/b.git", "github.com/a/b"), ("ssh://git@github.com/a/b", "github.com/a/b"),
            ("a@b@c:d:e/f@g:h", "c/d:e/f@g:h"), ("a@", ""), (":", "/"), ("@:", "/"), ("a:", "a/"), ("/a@b:c", "/a@b:c"), ("", ""), ("/", ""), (".git", ""),
        ])
        func `a location without scheme, user and ending is the same in every spelling`(spelling: Swift::String, canonical: Swift::String) {
            #expect(Lint.Rule.Package.canonical(location: spelling) == canonical)
        }

        @Test
        func `pins are read through escapes and spaces, and a text that breaks off gives what stands before it`() {
            #expect(Lint.Rule.Package.pins(#"{"identity" : "a\"b", "location":"x"}"#) == [#"a"b"#: "x"])
            #expect(Lint.Rule.Package.pins(#"{"identity": "a", "location": "x"#) == ["a": "x"])
            #expect(Lint.Rule.Package.pins(#"{"identity": "a", "location": "x\"#) == ["a": #"x\"#])
            #expect(Lint.Rule.Package.pins(#"{"identity": "a", "location": ""#) == ["a": ""])
            #expect(Lint.Rule.Package.pins(#"{"identity": "a", "location""#).isEmpty)
            #expect(Lint.Rule.Package.pins(#"{"repositoryURL": "https://x.y/a/B.git"}"#) == ["b": "https://x.y/a/B.git"])
            #expect(Lint.Rule.Package.pins("").isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`conflicting dependency url Tests`.`Edge Case` {
        @Test
        func `slashes on both sides of the ending are dropped`() {
            #expect(Lint.Rule.Package.canonical(location: "https://github.com/a/b/.git//") == "github.com/a/b")
        }

        @Test
        func `a manifest whose place on disk is not known is compared with itself alone`() {
            let once = #"        .package(url: "https://github.com/a/b", branch: "main"),"#
            let twice = once + "\n" + #"        .package(url: "https://github.com/a/b.git", branch: "main"),"#
            let sites =
                Lint.Rule.Package.pinned(source: Lint.Source.parsed(from: `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(once), file: "Package.swift"))
                + Lint.Rule.Package.conflicts(source: Lint.Source.parsed(from: `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(twice), file: "Package.swift"))
            #expect(sites.isEmpty)
        }

        @Test
        func `a checkout without a manifest is passed over`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(#"        .package(url: "https://github.com/other/b", branch: "main"),"#),
                "Package.resolved": `Lint.Rule Tests`.`conflicting dependency url Tests`.resolved([("b", "https://github.com/a/b")]),
                ".build/checkouts/b/README.md": "",
            ])
            #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture).map(`Lint.Rule Tests`.`conflicting dependency url Tests`.line) == ["7"])
        }
    }

    extension `Lint.Rule Tests`.`conflicting dependency url Tests`.`Edge Case` {
        @Test
        func `a package that pins nothing is not judged by its pins`() throws {
            let fixture = try Lint.Source.Fixture(files: [
                "Package.swift": `Lint.Rule Tests`.`conflicting dependency url Tests`.manifest(#"        .package(url: "https://github.com/a/b", branch: "main"),"#),
                "Package.resolved": `Lint.Rule Tests`.`conflicting dependency url Tests`.resolved([]),
            ])
            #expect(`Lint.Rule Tests`.`conflicting dependency url Tests`.findings(fixture).isEmpty)
        }
    }
#endif
