public import Lint_Place
internal import SwiftSyntax

extension Lint.Rule {
    public func located(in repository: Lint.Place.Repository) -> Lint.Rule {
        Lint.Rule(
            id: self.id,
            default: self.severity.default,
            suppression: self.suppression,
            definition: self.definition,
            controls: self.controls,
            observe: { source, severity in self.observe(source.located(in: repository), severity) },
            repair: { source in self.repair(source.located(in: repository)) }
        )
    }
}

extension Lint.Source.Parsed {
    borrowing func located(in repository: Lint.Place.Repository) -> Self {
        var index = self.index
        index.repository = index.repository ?? repository
        return Self(file: file, path: path, tree: tree, converter: converter, types: types, index: index)
    }
}
