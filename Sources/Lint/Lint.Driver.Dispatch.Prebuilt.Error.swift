internal import Environment
public import Lint_Place
internal import Process

extension Lint.Driver.Dispatch.Prebuilt {
    public enum Error: Swift.Error, Swift.Sendable {

        case spawnFailed(executable: Swift.String, description: Swift.String)
    }
}

extension Lint.Driver.Dispatch.Prebuilt.Error: Swift.Equatable {}
extension Lint.Driver.Dispatch.Prebuilt.Error: Swift.Hashable {}
