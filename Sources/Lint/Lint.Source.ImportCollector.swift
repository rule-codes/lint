import Lint_Place
public import SwiftSyntax
internal import Text

extension Lint.Source {

    internal final class ImportCollector: SyntaxVisitor {

        var imports: [Lint.Source.Index.Import] = []

        private let converter: SourceLocationConverter

        init(tree: SourceFileSyntax) {
            self.converter = SourceLocationConverter(fileName: "", tree: tree)
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: ImportDeclSyntax) -> SyntaxVisitorContinueKind {
            let module = node.path.map(\.name.text).joined(separator: ".")
            var clauses: [Lint.Source.Index.Import.Clause] = []
            var current = node.parent
            while let candidate = current {
                if let clause = candidate.as(IfConfigClauseSyntax.self) {
                    clauses.insert(Self.identifiers(of: clause), at: 0)
                }
                current = candidate.parent
            }
            let line = converter.location(for: node.positionAfterSkippingLeadingTrivia).line
            imports.append(.init(module: module, clauses: clauses, line: Text.Line.Number(line.magnitude)))
            return .skipChildren
        }

        private static func identifiers(of clause: IfConfigClauseSyntax) -> Lint.Source.Index.Import.Clause {
            guard clause.poundKeyword.tokenKind == .poundIf, let condition = clause.condition else {
                return .init(identifiers: [], isConjunction: true)
            }
            let collector = IdentifierCollector(viewMode: .sourceAccurate)
            collector.walk(condition)
            return .init(
                identifiers: collector.negated && collector.disjunctive ? [] : collector.identifiers,
                isConjunction: !collector.disjunctive
            )
        }

        fileprivate final class IdentifierCollector: SyntaxVisitor {

            var identifiers: Swift::Set<Swift::String> = []

            var negated = false

            var disjunctive = false

            override func visit(_ node: BinaryOperatorExprSyntax) -> SyntaxVisitorContinueKind {
                if node.operator.text == "||" { disjunctive = true }
                return .skipChildren
            }

            override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
                identifiers.insert(node.baseName.text)
                return .skipChildren
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                .skipChildren
            }

            override func visit(_ node: PrefixOperatorExprSyntax) -> SyntaxVisitorContinueKind {
                guard node.operator.text == "!" else { return .visitChildren }
                negated = true
                return .skipChildren
            }
        }
    }
}
