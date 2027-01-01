internal import File_System
public import JSON
public import Lint_Place

extension Lint.Manifest {

    public struct Coder: Sendable {

        public let object = JSON.Object(
            JSON.Member("enabled", JSON.Array(JSON.String())),
            JSON.Member("disabled", JSON.Array(JSON.String())),
            JSON.Member("excluded", JSON.Array(JSON.String()))
        )

        public init() {}
    }
}

extension Lint.Manifest.Coder {

    private static let cached = Lint.Manifest.Coder().object.shape
}

extension Lint.Manifest.Coder: JSON.Coding {

    public typealias Input = JSON.Span.Stream
    public typealias Output = Lint.Manifest
    public typealias Failure = JSON.Error

    public var shape: JSON.Shape { Self.cached }

    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Manifest {
        let output = try object.parse(&input)
        let excluded: [File.Path] = try output.2.map {
            (string: Swift.String) throws(JSON.Error) -> File.Path in
            do throws(Path::Path.Error) {
                return try File.Path(string)
            } catch {
                throw JSON.Error.typeMismatch(
                    expected: "File.Path string",
                    got: "invalid path: \(string)"
                )
            }
        }
        return Lint.Manifest(
            enabled: Set(output.0.map { Lint.Rule.ID($0) }),
            disabled: Set(output.1.map { Lint.Rule.ID($0) }),
            excluded: excluded
        )
    }

    public func serialize(
        _ output: borrowing Lint.Manifest,
        into buffer: inout Buffer
    ) throws(JSON.Error) {
        try object.serialize(
            (
                output.rules.enabled.map(\.underlying),
                output.rules.disabled.map(\.underlying),
                output.excluded.map(\.portable)
            ),
            into: &buffer
        )
    }
}
