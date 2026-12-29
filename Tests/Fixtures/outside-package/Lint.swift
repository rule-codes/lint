// swift-linter-tools-version: 0.1

import Lint_Engine
import SwiftSyntax

private final class ForceUnwraps: SyntaxVisitor {
    var found: [ForceUnwrapExprSyntax] = []

    override func visit(_ node: ForceUnwrapExprSyntax) -> SyntaxVisitorContinueKind {
        found.append(node)
        return .visitChildren
    }
}

extension Lint.Rule {
    fileprivate static let `force unwrap` = Lint.Rule(
        id: "force unwrap",
        default: .error,
        controls: [
            .init(
                id: "force unwrap positive",
                source: "let value = Int(\"1\")!",
                path: "Controls/Unwrap.swift",
                expectation: .findings(1)
            )
        ],
        observe: Lint.Rule.measured { source, severity in
            let visitor = ForceUnwraps(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            var findings: [Diagnostic.Record] = []
            for node in visitor.found {
                findings.append(
                    source.record(
                        at: node,
                        severity: severity,
                        identifier: "force unwrap",
                        message: "a force unwrap traps when the value is nil"
                    )
                )
            }
            return findings
        }
    )
}

Lint.run(dependencies: [
    .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0", products: ["SwiftSyntax"])
]) {
    .enable(.`force unwrap`)
}
