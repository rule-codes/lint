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
                    clauses.insert(Self.clause(of: clause), at: 0)
                }
                current = candidate.parent
            }
            let line = converter.location(for: node.positionAfterSkippingLeadingTrivia).line
            imports.append(.init(module: module, clauses: clauses, line: Text.Line.Number(line.magnitude)))
            return .skipChildren
        }

        private static func clause(of clause: IfConfigClauseSyntax) -> Lint.Source.Index.Import.Clause {
            .init(alternatives: clause.condition.map { alternatives(of: $0) } ?? [[]])
        }

        private static func alternatives(of condition: ExprSyntax) -> Swift::Set<Swift::Set<Swift::String>> {
            if let reference = condition.as(DeclReferenceExprSyntax.self) { return [[reference.baseName.text]] }
            if let tuple = condition.as(TupleExprSyntax.self), tuple.elements.count == 1, let inner = tuple.elements.first {
                return alternatives(of: inner.expression)
            }
            if let prefix = condition.as(PrefixOperatorExprSyntax.self), prefix.operator.text != "!" {
                return alternatives(of: prefix.expression)
            }
            guard let sequence = condition.as(SequenceExprSyntax.self) else { return [[]] }
            let disjuncts = sequence.elements.split { $0.as(BinaryOperatorExprSyntax.self)?.operator.text == "||" }
            return disjuncts.reduce(into: []) { union, disjunct in
                let conjuncts = disjunct.filter { !$0.is(BinaryOperatorExprSyntax.self) }
                union.formUnion(
                    conjuncts.reduce([[]] as Swift::Set<Swift::Set<Swift::String>>) { product, conjunct in
                        let factor = alternatives(of: conjunct)
                        return Swift::Set(product.flatMap { left in factor.map { left.union($0) } })
                    }
                )
            }
        }
    }
}
