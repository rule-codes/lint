#if Check
    public import JSON
    import Path

    extension Lint.Check.Profile.Engine {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("id", Lint.Check.Engine.ID.coder),
                JSON.Member("executable", JSON.String()),
                JSON.Member("tool", Lint.Check.Profile.Digest.coder),
                JSON.Member("configuration", Lint.Check.Profile.Digest.coder),
                JSON.Member("configurationPath", JSON.String()),
                JSON.Member("environment", JSON.Dictionary(JSON.String())),
                JSON.Member("artifactKinds", JSON.Array(Lint.Check.Artifact.Kind.coder)),
                JSON.Member("rules", JSON.Array(Lint.Check.Rule.ID.coder))
            )

            public init() {}
        }
    }

    extension Lint.Check.Profile.Engine.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Profile.Engine
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Profile.Engine {
            let output = try object.parse(&input)
            let path: Path::Path
            do throws(Path::Path.Error) { path = try Path::Path(validating: output.4) } catch {
                throw .typeMismatch(expected: "a configuration path", got: "\"\(output.4)\" (\(error))")
            }
            return Lint.Check.Profile.Engine(
                id: output.0,
                executable: output.1,
                tool: output.2,
                environment: output.5,
                artifactKinds: output.6,
                rules: output.7,
                configuration: .init(digest: output.3, path: path)
            )
        }

        public func serialize(
            _ output: borrowing Lint.Check.Profile.Engine,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            let engine = copy output
            try object.serialize(
                (
                    engine.id,
                    engine.executable,
                    engine.tool,
                    engine.configuration.digest,
                    engine.configuration.path.description,
                    engine.environment,
                    engine.artifactKinds,
                    engine.rules
                ),
                into: &buffer
            )
        }
    }
#endif
