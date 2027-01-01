#if Check
    import Git
    internal import Path
    internal import SwiftParser
    internal import SwiftSyntax

    extension Lint.Check.Measurement {
        public static func format(
            engine: Lint.Check.Engine.ID,
            subject: Lint.Check.Subject,
            rules: [Lint.Check.Rule.ID],
            status: Swift.Int32,
            output: Swift.String,
            diagnostics: Swift.String
        ) -> Self {
            let files = sourceSwiftFormatFiles(subject)
            guard !files.isEmpty else {
                return sourceSwiftFormatUnmeasured(engine, subject, rules, "zero-files", "no files")
            }
            guard let rule = rules.first, rules.count == 1, rule.engine == engine, rule.token == "format" else {
                return sourceSwiftFormatUnmeasured(
                    engine,
                    subject,
                    rules,
                    "rule-profile",
                    "swift-format requires its format predicate"
                )
            }
            guard output.isEmpty else {
                return sourceSwiftFormatUnmeasured(
                    engine,
                    subject,
                    rules,
                    "unexpected-output",
                    "swift-format wrote stdout"
                )
            }
            guard status == 0 || status == 1 else {
                return sourceSwiftFormatUnmeasured(
                    engine,
                    subject,
                    rules,
                    "engine-status",
                    "status \(status)"
                )
            }

            var records: [Swift.String] = []
            for line in diagnostics.split(separator: "\n", omittingEmptySubsequences: true).map(Swift.String.init) {
                guard let last = records.popLast() else {
                    records.append(line)
                    continue
                }
                if Line(last)?.isOpen == true, Line(line)?.isHeader != true {
                    records.append(last + "\n" + line)
                } else {
                    records += [last, line]
                }
            }
            if let last = records.last, last.contains("\n"), Line(last)?.isUnterminated == true {
                return sourceSwiftFormatUnmeasured(engine, subject, rules, "malformed-output", last)
            }

            var findings: [Lint.Check.Finding] = []
            var seen: Swift.Set<Lint.Check.Finding> = []
            for line in records where Line(line)?.isContext != true {
                guard
                    let finding = sourceSwiftFormatFinding(
                        line,
                        files: files,
                        rule: rule
                    )
                else {
                    return sourceSwiftFormatUnmeasured(
                        engine,
                        subject,
                        rules,
                        "malformed-output",
                        line
                    )
                }
                if seen.insert(finding).inserted { findings.append(finding) }
            }
            guard (status == 0) == findings.isEmpty else {
                return sourceSwiftFormatUnmeasured(
                    engine,
                    subject,
                    rules,
                    "engine-status-mismatch",
                    "status and findings disagree"
                )
            }
            let observations = files.map { file in
                Lint.Check.Rule.Observation(
                    file: file,
                    rule: rule,
                    applicable: true,
                    coverage: .measured
                )
            }
            return Self(
                engine: engine,
                subject: subject,
                rules: .init(active: rules, applicable: rules),
                files: files,
                observations: observations,
                repairs: Lint.Check.Repair.Evidence.refusals(for: findings),
                verdict: findings.isEmpty ? .clean : .findings(findings)
            )
        }
    }

    private func sourceSwiftFormatFinding(
        _ line: Swift.String,
        files: [Swift.String],
        rule: Lint.Check.Rule.ID
    ) -> Lint.Check.Finding? {
        guard let read = Lint.Check.Measurement.Line(line), read.line > 0, read.column > 0, files.contains(read.file.string), read.severity == "error" else { return nil }
        let parts = read.message.dropFirst().split(separator: "]", maxSplits: 1, omittingEmptySubsequences: false)
        guard read.message.first == "[", parts.count == 2 else { return nil }
        return Lint.Check.Finding(
            rule: rule,
            diagnostic: .init(
                location: .init(fileID: read.file.string, filePath: read.file, line: Text.Line.Number(UInt(read.line)), column: Text.Line.Column(_unchecked: Cardinal(UInt(read.column)))),
                severity: .error,
                identifier: Swift.String(parts[0]),
                message: Lint.Check.Measurement.Line.trimmed(parts[1])
            ),
            repair: .unavailable(.init(code: "repair-evidence-unavailable", detail: read.file.string))
        )
    }

    private func sourceSwiftFormatUnmeasured(
        _ engine: Lint.Check.Engine.ID,
        _ subject: Lint.Check.Subject,
        _ rules: [Lint.Check.Rule.ID],
        _ code: Swift.String,
        _ detail: Swift.String
    ) -> Lint.Check.Measurement {
        .init(
            engine: engine,
            subject: subject,
            rules: .init(active: rules, applicable: []),
            files: subject.paths(of: .swift).map(\.description),
            verdict: .unmeasured([.init(code: code, detail: detail)])
        )
    }

    extension Lint.Check.Measurement {
        public func admitting(retroactiveRefinementsFrom text: (Swift.String) -> Swift.String?) -> Self {
            guard case .findings(let findings) = verdict,
                findings.contains(where: { $0.diagnostic.identifier == "AvoidRetroactiveConformances" })
            else { return self }
            var trees: [Swift.String: SourceFileSyntax] = [:]
            func tree(_ path: Path::Path) -> SourceFileSyntax? {
                let name = path.description
                if let cached = trees[name] { return cached }
                guard let source = text(name) else { return nil }
                let parsed = Parser.parse(source: source)
                trees[name] = parsed
                return parsed
            }
            let protocols = SourceRetroactiveProtocols(viewMode: .sourceAccurate)
            for file in files { if let parsed = Path::Path(checking: file).flatMap(tree) { protocols.walk(parsed) } }

            let kept = findings.filter { finding in
                guard finding.diagnostic.identifier == "AvoidRetroactiveConformances",
                    let file = finding.diagnostic.location.file.path, let parsed = tree(file)
                else { return true }
                let converter = SourceLocationConverter(fileName: file.description, tree: parsed)
                let line = finding.diagnostic.location.line.underlying
                let finder = SourceRetroactiveExtension(converter: converter, line: line)
                finder.walk(parsed)
                guard let found = finder.found else { return true }
                return !protocols.admits(found)
            }
            guard kept.count != findings.count else { return self }
            return Self(
                engine: engine,
                subject: subject,
                rules: rules,
                files: files,
                observations: observations,
                suppressions: suppressions,
                repairs: Lint.Check.Repair.Evidence.refusals(for: kept + suppressions),
                controls: controls,
                verdict: kept.isEmpty ? .clean : .findings(kept)
            )
        }
    }

    private final class SourceRetroactiveProtocols: SyntaxVisitor {
        var inherited: [Swift.String: [Swift.String]] = [:]
        private var scope: [Swift.String] = []

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            scope.append(node.extendedType.trimmedDescription)
            return .visitChildren
        }
        override func visitPost(_ node: ExtensionDeclSyntax) { _ = scope.popLast() }
        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            scope.append(node.name.text)
            return .visitChildren
        }
        override func visitPost(_ node: StructDeclSyntax) { _ = scope.popLast() }
        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            scope.append(node.name.text)
            return .visitChildren
        }
        override func visitPost(_ node: EnumDeclSyntax) { _ = scope.popLast() }
        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            scope.append(node.name.text)
            return .visitChildren
        }
        override func visitPost(_ node: ClassDeclSyntax) { _ = scope.popLast() }

        override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
            let path = (scope + [node.name.text]).joined(separator: ".").filter { $0 != "`" }
            inherited[path] = (node.inheritanceClause?.inheritedTypes ?? []).map {
                $0.type.trimmedDescription.filter { $0 != "`" }
            }
            return .skipChildren
        }

        private func declared(_ name: Swift.String) -> (path: Swift.String, parents: [Swift.String])? {
            if let parents = inherited[name] { return (name, parents) }
            return inherited.sorted { $0.key < $1.key }.first { $0.key.hasSuffix("." + name) || name.hasSuffix("." + $0.key) }
                .map { ($0.key, $0.value) }
        }

        private func ancestors(of name: Swift.String) -> [Swift.String] {
            var seen: Swift.Set<Swift.String> = []
            var found: [Swift.String] = []
            var pending = [name]
            while let next = pending.popLast() {
                guard let (path, parents) = declared(next), seen.insert(path).inserted else { continue }
                found += parents
                pending += parents
            }
            return found
        }

        private static func suffixes(of name: Swift.String) -> [Swift.String] {
            var suffixes: [Swift.String] = []
            var rest = Swift.Substring(name)
            while let dot = rest.firstIndex(of: ".") {
                rest = rest[dot...].dropFirst()
                suffixes.append(Swift.String(rest))
            }
            return suffixes
        }

        func admits(_ found: (retroactive: [Swift.String], own: [Swift.String])) -> Swift.Bool {
            let ancestors = Swift.Set(found.own.flatMap { ancestors(of: $0) })
            let named = ancestors.union(ancestors.flatMap(Self.suffixes))
            return !found.retroactive.isEmpty
                && found.retroactive.allSatisfy { target in
                    named.contains(target) || Self.suffixes(of: target).contains(where: ancestors.contains)
                }
        }
    }

    private final class SourceRetroactiveExtension: SyntaxVisitor {
        let converter: SourceLocationConverter
        let line: Swift.UInt
        var found: (retroactive: [Swift.String], own: [Swift.String])?

        init(converter: SourceLocationConverter, line: Swift.UInt) {
            self.converter = converter
            self.line = line
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            let start = converter.location(for: node.positionAfterSkippingLeadingTrivia).line
            let end = converter.location(for: node.memberBlock.leftBrace.positionAfterSkippingLeadingTrivia).line
            guard start <= line, line <= end, let clause = node.inheritanceClause else { return .visitChildren }
            var retroactive: [Swift.String] = []
            var own: [Swift.String] = []
            for inherited in clause.inheritedTypes {
                if let attributed = inherited.type.as(AttributedTypeSyntax.self),
                    attributed.attributes.contains(where: {
                        $0.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "retroactive"
                    })
                {
                    retroactive.append(attributed.baseType.trimmedDescription.filter { $0 != "`" })
                } else {
                    own.append(inherited.type.trimmedDescription.filter { $0 != "`" })
                }
            }
            found = (retroactive, own)
            return .skipChildren
        }
    }
#endif
