internal import SwiftSyntax

extension Lint.Source.Parsed {
    public var place: Lint.Place {
        Lint.Place(path.underlying, imports: Lint.Source.imports(in: tree.statements))
    }
}
