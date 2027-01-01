# lint

Use this package to write lint rules for Swift source and to say which rules apply where.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/lint", branch: "main")`
- `.product(name: "Lint", package: "lint")`
- `.product(name: "Lint Place", package: "lint")`
- `.product(name: "Lint Rule Definitions", package: "lint")`
- `.product(name: "Lint Reporter", package: "lint")`, which needs `traits: ["Reporter"]` on the `.package` line
- `.product(name: "Lint Rule Closure", package: "lint")`
- `.product(name: "Lint Rule Try", package: "lint")`
- `.product(name: "Lint Rule Structure", package: "lint")`
- `.product(name: "Lint Rule Memory", package: "lint")`
- `.product(name: "Lint Rule Testing", package: "lint")`
- `.product(name: "Lint Rule Idiom", package: "lint")`
- `.product(name: "Lint Rule Suppression", package: "lint")`
- `.product(name: "Lint Rule Platform", package: "lint")`
- `.product(name: "Lint Rule Throws", package: "lint")`
- `.product(name: "Lint Rule Concurrency", package: "lint")`
- `.product(name: "Lint Rule Scope", package: "lint")`
- `.product(name: "Lint Rule Package", package: "lint")`
- `.product(name: "Lint Rule Test Support", package: "lint")`
- `.product(name: "Lint Rule", package: "lint")`, which needs `traits: ["Rule"]` on the `.package` line
- `.product(name: "Lint Engine", package: "lint")`

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

Module `XML` here has the same name as the one of apple/swift-mmio, and no alias is known to build both into one app.

## Start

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

## Products

- `Lint` (library)
- `Lint Place` (library)
- `Lint Rule Definitions` (library)
- `Lint Reporter` (library)
- `Lint Rule Closure` (library)
- `Lint Rule Try` (library)
- `Lint Rule Structure` (library)
- `Lint Rule Memory` (library)
- `Lint Rule Testing` (library)
- `Lint Rule Idiom` (library)
- `Lint Rule Suppression` (library)
- `Lint Rule Platform` (library)
- `Lint Rule Throws` (library)
- `Lint Rule Concurrency` (library)
- `Lint Rule Scope` (library)
- `Lint Rule Package` (library)
- `Lint Rule Test Support` (library)
- `Lint Rule` (library)
- `Lint Engine` (library)
- `swift-linter` (executable)

## Traits

- `Rule`
- `Reporter`
- `Runner`
- `Command`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Lint

- `Lint.Brand` (enum)
- `Lint.Configuration` (struct)
- `Lint.Configuration.Error` (enum)
- `Lint.Configuration.Rules` (struct)
- `Lint.Configuration.Rules.Effective` (struct)
- `Lint.Driver` (enum)
- `Lint.Driver.Dispatch` (enum)
- `Lint.Driver.Dispatch.Prebuilt` (enum)
- `Lint.Driver.Dispatch.Prebuilt.Error` (enum)
- `Lint.Driver.Error` (enum)
- `Lint.Driver.Manifest` (enum)
- `Lint.Driver.Nested` (enum)
- `Lint.Driver.Nested.Error` (enum)
- `Lint.File` (enum)
- `Lint.File.Single` (enum)
- `Lint.File.Single.Channel` (struct)
- `Lint.File.Single.Channel.Error` (enum)
- `Lint.File.Single.Classification` (enum)
- `Lint.File.Single.Classifier` (enum)
- `Lint.File.Single.Detection` (enum)
- `Lint.File.Single.Error` (enum)
- `Lint.File.Single.Eval` (enum)
- `Lint.File.Single.Extractor` (enum)
- `Lint.File.Single.Runner` (enum)
- `Lint.File.Single.State` (enum)
- `Lint.File.Single.State.Error` (enum)
- `Lint.Filter` (struct)
- `Lint.Filter.Prefix` (typealias)
- `Lint.Finding` (struct)
- `Lint.License` (enum)
- `Lint.License.Header` (struct)
- `Lint.License.Header.Recognition` (enum)
- `Lint.License.Header.Refusal` (enum)
- `Lint.Manifest` (struct)
- `Lint.Manifest.Coder` (struct)
- `Lint.Manifest.Rules` (struct)
- `Lint.Profile` (struct)
- `Lint.Profile.Applicability` (struct)
- `Lint.Profile.Error` (enum)
- `Lint.Profile.Target` (struct)
- `Lint.Reporter` (enum)
- `Lint.Rule` (struct)
- `Lint.Rule.Bundle` (enum)
- `Lint.Rule.Bundle.Baked` (struct)
- `Lint.Rule.Bundle.Baked.Channel` (enum)
- `Lint.Rule.Bundle.Baked.Channel.Error` (enum)
- `Lint.Rule.Configuration` (struct)
- `Lint.Rule.Configuration.Mode` (enum)
- `Lint.Rule.Control` (struct)
- `Lint.Rule.Control.Expectation` (enum)
- `Lint.Rule.Control.ID` (typealias)
- `Lint.Rule.Coverage` (enum)
- `Lint.Rule.ID` (typealias)
- `Lint.Rule.Observation` (struct)
- `Lint.Rule.Observation.Applicability` (enum)
- `Lint.Rule.Outcome` (struct)
- `Lint.Rule.Outcome.Tally` (struct)
- `Lint.Rule.Reason` (enum)
- `Lint.Rule.Repair` (enum)
- `Lint.Rule.Repair.Edit` (enum)
- `Lint.Rule.Repair.Proposal` (enum)
- `Lint.Rule.Severity` (struct)
- `Lint.Rule.Site` (struct)
- `Lint.Rule.Suppression` (struct)
- `Lint.Rule.Suppression.Directive` (enum)
- `Lint.Run` (enum)
- `Lint.Run.Capture` (enum)
- `Lint.Run.Control` (enum)
- `Lint.Run.Control.Evidence` (struct)
- `Lint.Run.Error` (enum)
- `Lint.Run.Observation` (struct)
- `Lint.Run.Outcome` (struct)
- `Lint.Run.Policy` (enum)
- `Lint.Run.Policy.Channel` (enum)
- `Lint.Run.Policy.Channel.Error` (enum)
- `Lint.Run.Repair` (enum)
- `Lint.Run.Repair.Proposal` (struct)
- `Lint.Run.Summary` (struct)
- `Lint.Scope` (enum)
- `Lint.Scope.Declaration` (enum)
- `Lint.Scope.Target` (enum)
- `Lint.Source` (enum)
- `Lint.Source.Index` (struct)
- `Lint.Source.Index.Environment` (struct)
- `Lint.Source.Index.Import` (struct)
- `Lint.Source.Index.Import.Clause` (struct)
- `Lint.Source.Index.Kind` (enum)
- `Lint.Source.Index.License` (typealias)
- `Lint.Source.Name` (struct)
- `Lint.Source.Parsed` (struct)
- `Lint.Source.Walker` (enum)
- `Lint.Suppression` (struct)
- `Lint.Suppression.Entry` (struct)
- `Lint.Syntax` (enum)
- `Lint.Syntax.Conditional` (enum)
- `Lint.Syntax.Identifier` (enum)
- `Lint.Syntax.Scope` (enum)
- `Lint.Visibility` (enum)

### Lint_Engine

- `Lint.Dependency` (struct)
- `Lint.Dependency.Version` (struct)
- `Lint.Runner` (enum)
- `Lint.Runner.Command` (enum)
- `Lint.Runner.Command.Error` (enum)

### Lint_Place

- `Lint` (enum)
- `Lint.Place` (struct)
- `Lint.Place.License` (enum)
- `Lint.Place.Repository` (struct)
- `Lint.Place.Surroundings` (struct)

### Lint_Reporter

- `Lint.Reporter.Format` (enum)
- `Lint.Reporter.Format.Channel` (enum)
- `Lint.Reporter.Format.Channel.Error` (enum)
- `Lint.Reporter.SARIF` (enum)
- `Lint.Reporter.Structured` (enum)
- `Lint.Reporter.Text` (enum)
- `Lint.Reporter.Text.Summary` (enum)

### Lint_Rule_Scope

- `Lint.Rule.Scope` (enum)
- `Lint.Rule.Scope.File` (enum)
- `Lint.Rule.Scope.Index` (struct)

### Lint_Rule_Structure

- `Lint.Rule.Comment` (enum)

### Lint_Rule_Test_Support

- `Lint.Source.Fixture` (struct)
- `Lint.Source.Fixture.Failure` (struct)
