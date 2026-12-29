#if Runner
    import Lint_Engine
    import Testing

    @Suite struct `Lint.Dependency Tests` {

        @Test
        func `Every way to write a package in a Lint.swift compiles`() {
            let dependencies: [Lint.Dependency] = [
                .package(path: "../rules", products: ["Rules"]),
                .package(url: "https://example.com/rules.git", from: "1.0.0", products: ["Rules"]),
                .package(url: "https://example.com/rules.git", branch: "main", products: ["Rules"]),
                .package(url: "https://example.com/rules.git", "1.0.0"..<"2.0.0", products: ["Rules"]),
            ]
            #expect(dependencies.count == 4)
        }

        @Test
        func `A version range is ordered by number and not by character`() {
            let versions: Swift.Range<Lint.Dependency.Version> = "9.0.0"..<"10.0.0"
            #expect(versions.contains("9.5.0"))
            #expect(!versions.contains("10.0.0"))
        }
    }
#endif
