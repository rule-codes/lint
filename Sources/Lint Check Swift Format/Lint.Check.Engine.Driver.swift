#if Check
    import Byte
    import Git
    import Path

    extension Lint.Check.Engine.Driver {
        public static func format(process: Lint.Check.Engine.Process) -> Self {
            let id = Lint.Check.Engine.ID("swift-format")
            return Self(
                id: id,
                measure: { subject, profile in
                    let files = sourceSwiftFormatFiles(subject)
                    let result = await process.run(
                        profile.executable,
                        ["lint", "--strict", "--configuration", profile.configuration.path.description] + files,
                        subject.root,
                        profile.environment
                    )
                    return Lint.Check.Measurement.format(
                        engine: id,
                        subject: subject,
                        rules: profile.rules,
                        status: result.status,
                        output: result.output,
                        diagnostics: result.diagnostics
                    )
                },
                repair: { subject, profile in
                    let files = sourceSwiftFormatFiles(subject)
                    let lint = await process.run(
                        profile.executable,
                        ["lint", "--strict", "--configuration", profile.configuration.path.description] + files,
                        subject.root,
                        profile.environment
                    )
                    let measurement = Lint.Check.Measurement.format(
                        engine: id,
                        subject: subject,
                        rules: profile.rules,
                        status: lint.status,
                        output: lint.output,
                        diagnostics: lint.diagnostics
                    )
                    guard case .findings(let findings) = measurement.verdict else {
                        return .init(edits: [])
                    }
                    var edits: [Lint.Check.Repair.Proposal.Edit] = []
                    var refusals: [Lint.Check.Reason] = []
                    let found = Set(findings.map(\.diagnostic.location.file.id))
                    for artifact in subject.artifacts where artifact.kind == .swift {
                        let file = sourceSwiftFormatFile(artifact.path, in: subject)
                        guard found.contains(file) else { continue }
                        let repair = await process.run(
                            profile.executable,
                            ["format", "--configuration", profile.configuration.path.description, file],
                            subject.root,
                            profile.environment
                        )
                        guard repair.status == 0, repair.diagnostics.isEmpty else {
                            refusals.append(
                                .init(
                                    code: "status \(repair.status)" + (repair.diagnostics.isEmpty ? "" : "; stderr: \(repair.diagnostics)"),
                                    detail: file
                                )
                            )
                            continue
                        }
                        edits.append(
                            .init(
                                path: file,
                                expected: artifact.digest.hex,
                                replacement: [Byte](utf8: repair.output)
                            )
                        )
                    }
                    return .init(edits: edits, refusals: refusals)
                }
            )
        }
    }

    internal func sourceSwiftFormatFiles(_ subject: Lint.Check.Subject) -> [Swift.String] {
        subject.paths(of: .swift).map { sourceSwiftFormatFile($0, in: subject) }.sorted()
    }

    private func sourceSwiftFormatFile(_ path: Git.Path, in subject: Lint.Check.Subject) -> Swift.String {
        (subject.root.hasSuffix("/") ? subject.root : subject.root + "/") + path.description
    }
#endif
