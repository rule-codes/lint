public import Lint_Place

extension Lint.Rule.Repair {

    public enum Edit<Path, Contents> {
        case rewrite(path: Path, contents: Contents)
        case create(path: Path, contents: Contents)
        case move(from: Path, to: Path)
        case delete(path: Path)
    }
}

extension Lint.Rule.Repair.Edit: Sendable where Path: Sendable, Contents: Sendable {}

extension Lint.Rule.Repair.Edit: Equatable where Path: Equatable, Contents: Equatable {}

extension Lint.Rule.Repair.Edit: Hashable where Path: Hashable, Contents: Hashable {}

extension Lint.Rule.Repair.Edit {

    public var paths: [Path] {
        switch self {
        case .rewrite(let path, _), .create(let path, _), .delete(let path):
            [path]

        case .move(let source, let destination):
            [source, destination]
        }
    }
}
