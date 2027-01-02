To lint a package, put a file `Lint.swift` at its root. Its first line must be `// swift-linter-tools-version: 0.1`. Its `Package.swift` needs no change. This one holds a rule of its own, which finds force unwraps:

```swift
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
```

Then run the `swift-linter` command on that package, with a Swift 6.4 toolchain. The first build takes several minutes:

```sh
git clone https://github.com/rule-codes/lint
cd lint
swift run -c release --traits Command swift-linter --exit-policy strict /path/to/your-package
```

Rules of other packages are named in `Lint.run(dependencies:)`. To call `Lint.run` from an executable of your own instead, take the package with the trait `Runner`:

```swift
.package(url: "https://github.com/rule-codes/lint", branch: "main", traits: ["Runner"]),
```

```swift
.product(name: "Lint Engine", package: "lint"),
```
