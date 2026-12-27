import Lint_Place

#if Reporter || Runner
    import Cardinal
    import Lint
    import Lint_Reporter
    import Terminal
    import Testing

    @Suite
    struct `Lint.Reporter.Emit Tests` {
        static let finding = Lint.Finding(
            record: Diagnostic.Record(
                location: Source.Location(fileID: "Module/Foo.swift", filePath: "Sources/Foo.swift", line: 10, column: 5),
                severity: .warning,
                identifier: "fixture rule",
                message: "fixture message"
            )
        )

        static func written(_ result: ExitTest.Result?) -> Swift.String {
            Swift.String(decoding: result?.standardOutputContent ?? [], as: UTF8.self)
        }

        @Test
        func `text writes one line per finding`() async {
            let result = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
                Lint.Reporter.Format.text.emit(findings: [`Lint.Reporter.Emit Tests`.finding], to: Terminal.Stream.stdout.write)
            }
            #expect(Self.written(result).contains(Lint.Reporter.Text.line(for: Self.finding) + "\n"))
        }

        @Test
        func `SARIF writes the document`() async {
            let result = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
                Lint.Reporter.Format.sarif.emit(findings: [`Lint.Reporter.Emit Tests`.finding], to: Terminal.Stream.stdout.write)
            }
            #expect(Self.written(result).contains(Lint.Reporter.SARIF.report(for: [Self.finding]) + "\n"))
        }

        @Test
        func `structured writes the outcome document`() async {
            let result = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
                Lint.Reporter.Format.structured.emit(findings: [`Lint.Reporter.Emit Tests`.finding], to: Terminal.Stream.stdout.write)
            }
            #expect(Self.written(result).contains(Lint.Reporter.Format.structured.report(for: [Self.finding])))
        }

        @Test
        func `the summary writes the package and its counts`() async {
            let result = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
                Lint.Reporter.Text.emit(
                    summaryFor: "example",
                    activeRules: 7,
                    excludedRules: 1,
                    filesLinted: 3,
                    violations: 2,
                    findings: 4,
                    to: Terminal.Stream.stdout.write
                )
            }
            #expect(Self.written(result).contains("example"))
        }
    }
#endif
