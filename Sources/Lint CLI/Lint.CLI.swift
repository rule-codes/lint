#if Command
    import Command
    import Environment
    import File_System
    import Kernel
    import Lint_Engine
    import Lint_Place
    import Lint_Reporter
    import Terminal

    #if os(Windows)
        import Microsoft_Windows_32_Kernel_Directory
        import Microsoft_Windows_32_Kernel_Terminal
    #endif

    extension Lint {
        struct CLI: Command.`Protocol` {
            var paths: [Swift.String] = []

            var format: Lint.Reporter.Format = .text

            var linter: Swift.String?

            var localRunner: Swift.String?

            var policy: Lint.Run.Policy = .advisory
        }
    }

    extension Lint.CLI {
        static let configuration = Command.Configuration(
            name: "swift-linter",
            abstract: "Lint Swift source with rules written in Swift.",
            discussion: """
                swift-linter reads the Swift files you name, runs lint rules over their syntax \
                and prints what the rules find. It has no rules of its own to run: the package \
                you lint says which rules run.

                It says so in a file named Lint.swift at its root. The first line of that \
                file is

                    // swift-linter-tools-version: 0.1

                Below it, Lint.run(dependencies:) names the packages that hold rules, and its \
                closure names the rules to run. A rule can also be written in Lint.swift \
                itself. swift-linter makes a small program from Lint.swift, builds it with \
                swift and runs it on your files. The first build takes several minutes.

                A package can instead hold its own package in the folder Lint, with an \
                executable named Lint that swift-linter runs. With neither, no rule runs.

                The exit status is 2 when a file could not be measured.
                """
        )

        static var schema: Command.Schema.Definition<Self> {
            Command.Schema.Definition<Self> {
                Command.Positional.Many(
                    \.paths,
                    name: "paths",
                    help: .init(
                        abstract: """
                            Files or directories to lint. The first one is the root of the package \
                            whose Lint.swift is read.
                            """,
                        defaults: "."
                    )
                )
                Command.Option(
                    \.format,
                    name: .long(.literal("format")),
                    help: .init(
                        abstract: "How findings are printed: text, sarif or structured.",
                        defaults: "text"
                    ),
                    transform: Lint.CLI.choice
                )
                Command.Option(
                    \.linter,
                    name: .long(.literal("lint-swift-path")),
                    help: .init(
                        abstract: """
                            A file without the first line above, holding `let manifest: Lint.Manifest` \
                            to leave rules or paths out. It needs SWIFT_LINTER_PATH, a checkout of \
                            rule-codes/lint, and is not read when Lint.swift has the first line.
                            """
                    )
                )
                Command.Option(
                    \.localRunner,
                    name: .long(.literal("local-runner")),
                    help: .init(
                        abstract: """
                            A runner program already built, used instead of building one. It works \
                            only when Lint.swift names a rule set that this program holds.
                            """
                    )
                )
                Command.Option(
                    \.policy,
                    name: .long(.literal("exit-policy")),
                    help: .init(
                        abstract: """
                            advisory exits with 0 whatever the rules find; strict exits with 1 when \
                            a finding is an error.
                            """,
                        defaults: "advisory"
                    ),
                    transform: Lint.CLI.choice
                )
                Command.Option(
                    \.policy,
                    name: .long(.literal("strict")),
                    visibility: .hidden,
                    transform: Lint.CLI.choice
                )
            }
        }

        fileprivate static func choice<Choice: Swift.RawRepresentable<Swift.String>>(
            _ text: Swift.String
        ) throws(Command.Error) -> Choice {
            guard let value = Choice(rawValue: text) else {
                throw .validationFailed(reason: "invalid value '\(text)'")
            }
            return value
        }
    }

    extension Lint.CLI {
        #if !os(Windows)
            fileprivate static func bytes(of text: Swift.String) -> [Byte] {
                [Byte](utf8: text)
            }
        #else
            fileprivate static func bytes(of text: Swift.String) -> [Swift.UInt8] {
                Swift.Array(text.utf8)
            }
        #endif

        fileprivate static func writeError(_ text: Swift.String) {
            #if !os(Windows)
                do throws(ISO.`9945`.Kernel.IO.Write.Error) {
                    _ = try Terminal.Stream.stderr.write(bytes(of: text))
                } catch {}
            #else
                do throws(Microsoft.Windows32.Kernel.IO.Write.Error) {
                    _ = try Terminal.Stream.stderr.write(bytes(of: text))
                } catch {}
            #endif
        }

        fileprivate static func currentWorkingDirectory() -> Swift.String? {
            let result: Swift.String?
            #if !os(Windows)
                do throws(ISO.`9945`.Kernel.Directory.Working.Error) {
                    result = try Kernel.Directory.Working.current {
                        (span: Swift.Span<UInt8>) -> Swift.String in
                        var bytes: [UInt8] = []
                        bytes.reserveCapacity(span.count)
                        for index in span.indices { bytes.append(span[index]) }
                        return Swift.String(decoding: bytes, as: UTF8.self)
                    }
                } catch {
                    result = nil
                }
            #else
                do throws(Microsoft.Windows32.Kernel.Directory.Working.Error) {
                    result = Swift.String(
                        decoding: try Microsoft.Windows32.Kernel.Directory.Working.get(),
                        as: UTF16.self
                    )
                } catch {
                    result = nil
                }
            #endif
            return result
        }
    }

    extension Lint.CLI {

        mutating func run() async throws(Command.Error) {

            if paths.isEmpty {
                paths = ["."]
            }

            let consumerRootString: Swift.String = Lint.File.Single.canonicalize(
                consumerRoot: paths.first ?? ".",
                currentWorkingDirectory: { Lint.CLI.currentWorkingDirectory() }
            )

            let consumerRoot: File_System::File.Path
            do throws(Path::Path.Error) {
                consumerRoot = try File_System::File.Path(consumerRootString)
            } catch {
                Lint.CLI.writeError("[swift-linter] error: invalid consumer root: \(error)\n")
                throw .exit(code: Command.Exit.failure.code)
            }

            if localRunner != nil && linter != nil {
                Lint.CLI.writeError(
                    "[swift-linter] error: --local-runner reads Lint.swift at the consumer root and cannot be combined with --lint-swift-path.\n"
                )
                throw .exit(code: Command.Exit.usage.code)
            }

            do throws(Kernel.Environment.Error) {
                try Environment.write(
                    Lint.Reporter.Format.Channel.variable,
                    to: Lint.Reporter.Format.Channel.value(format)
                )
                if policy != .advisory {
                    try Environment.write(Lint.Run.Policy.Channel.variable, to: policy.token)
                }
            } catch {
                Lint.CLI.writeError("[swift-linter] error: cannot configure process: \(error)\n")
                throw .exit(code: Command.Exit.failure.code)
            }

            if Lint.File.Single.Detection.detect(at: consumerRoot) != nil {

                var random = SystemRandomNumberGenerator()
                let runNonce = Swift.String(random.next() as UInt64, radix: 16)
                let dispatchedExitCode: Swift.Int32
                do throws(Lint.File.Single.Error) {
                    dispatchedExitCode = try Lint.File.Single.dispatch(
                        at: consumerRoot,
                        arguments: paths,
                        nonce: runNonce,
                        localRunner: localRunner
                    )
                } catch {
                    Lint.CLI.writeError(
                        "[swift-linter] error: single-file dispatch failed: \(error)\n"
                    )
                    throw .exit(code: Command.Exit.failure.code)
                }
                if dispatchedExitCode != 0 {
                    throw .exit(code: dispatchedExitCode)
                }
                return
            }

            if localRunner != nil {
                Lint.CLI.writeError(
                    "[swift-linter] error: --local-runner requires a Lint.swift with a swift-linter-tools-version header and a supported bundle selection.\n"
                )
                throw .exit(code: Command.Exit.usage.code)
            }

            if let dispatchedExitCode = Lint.Driver.dispatch.nested(
                at: consumerRoot,
                arguments: paths,
                onDispatchError: { description in
                    Lint.CLI.writeError(
                        "[swift-linter] error: nested-package dispatch failed: \(description)\n"
                    )
                }
            ) {
                if dispatchedExitCode != 0 {
                    throw .exit(code: dispatchedExitCode)
                }
                return
            }

            let configuration: Lint.Configuration = try resolveConfiguration(consumerRoot: consumerRoot)

            let typedPaths: [File_System::File.Path]
            do throws(Path::Path.Error) {
                typedPaths = try paths.map {
                    (raw: Swift.String) throws(Path::Path.Error) in
                    try File_System::File.Path(raw)
                }
            } catch {
                Lint.CLI.writeError("[swift-linter] error: invalid source path: \(error)\n")
                throw .exit(code: Command.Exit.failure.code)
            }
            let outcome: Lint.Run.Outcome
            do throws(Lint.Run.Error) {
                outcome = try Lint.Run.run(
                    paths: typedPaths,
                    capturing: .all,
                    configuration: configuration
                )
            } catch {
                Lint.CLI.writeError("[swift-linter] error: source measurement failed: \(error)\n")
                throw .exit(code: Command.Exit.failure.code)
            }
            switch format {
            case .structured:
                Lint.Reporter.Text.emit(
                    text: Lint.Reporter.Structured.report(for: outcome) + "\n",
                    to: Terminal.Stream.stdout.write
                )

            case .text, .sarif:
                emit(outcome.findings)
            }
            Lint.Reporter.Text.emit(
                summaryFor: consumerRoot.components.last?.string ?? ".",
                activeRules: Cardinal(UInt(configuration.rules.effective.entries.count)),
                excludedRules: Cardinal(UInt(configuration.rules.effective.disabled.count)),
                filesLinted: Cardinal(UInt(outcome.files.count)),
                violations: Cardinal(UInt(outcome.violations.count)),
                findings: Cardinal(UInt(outcome.findings.count)),
                to: Terminal.Stream.stderr.write
            )
            if outcome.summary.unmeasured > 0 {
                throw .exit(code: 2)
            }
            if policy.fails(for: outcome.findings) {
                throw .exit(code: Command.Exit.failure.code)
            }
        }

        fileprivate func resolveConfiguration(
            consumerRoot: File_System::File.Path
        ) throws(Command.Error) -> Lint.Configuration {
            let manifestOverride: File_System::File.Path?
            if let linter {
                do throws(Path::Path.Error) {
                    manifestOverride = try .init(linter)
                } catch {
                    Lint.CLI.writeError("[swift-linter] error: invalid manifest path: \(error)\n")
                    throw .exit(code: Command.Exit.usage.code)
                }
            } else {
                manifestOverride = nil
            }
            do throws(Lint.Driver.Error) {
                return try Lint.Driver.configuration(
                    at: consumerRoot,
                    manifestOverride: manifestOverride
                )
            } catch {
                Lint.CLI.writeError("[swift-linter] error: manifest resolution failed: \(error)\n")
                throw .exit(code: Command.Exit.failure.code)
            }
        }

        func emit(_ findings: [Lint.Finding]) {

            format.emit(findings: findings, to: Terminal.Stream.stdout.write)
        }
    }
#endif
