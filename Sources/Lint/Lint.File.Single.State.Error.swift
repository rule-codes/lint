public import File_System
public import Lint_Place

extension Lint.File.Single.State {

    public enum Error: Swift.Error, Equatable, Sendable {
        case creationFailed(path: File.Path, description: Swift.String)
    }
}

extension Lint.File.Single.State.Error: Swift.Hashable {}
