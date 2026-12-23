import Lint_Place

#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Lint
    import Lint_Rule
    import Testing

    extension Allocations {
        @Test
        func `Lint.Source.parsed(from:file:path:types:index:) builds a parsed source`() {
            // CEILING: the result holds the parsed tree, its line table, the file's identity and path, and the index.
            Self.record("Lint.Source.parsed(from:file:path:types:index:)", expected: 24) {
                Benchmark.consume(Lint.Source.parsed(from: "a"))
            }
        }

        @Test
        func `Lint.Rule.outcomes() parses each control once`() {
            // CEILING: one control is counted, so that the number does not move with a rule's controls;
            // it is parsed and indexed, and the result holds its outcome.
            let rule = Lint.Rule(
                id: "counted",
                default: .warning,
                controls: [Lint.Rule.Control(id: "one", source: "a", path: "File.swift", expectation: .clean)],
                observe: Lint.Rule.measured { _, _ in [] }
            )
            Self.record("Lint.Rule.outcomes()", expected: 30) {
                Benchmark.consume(rule.outcomes())
            }
        }
    }
#endif
