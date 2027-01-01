#if Check
    internal import JSON_Version
    public import Version

    extension Lint.Check.Profile {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("schema", JSON.Number<Swift.Int>()),
                JSON.Member("revision", Version.Opaque.coder),
                JSON.Member("engines", JSON.Array(Lint.Check.Profile.Engine.coder))
            )

            public init() {}
        }
    }

    extension Lint.Check.Profile.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Profile
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Profile {
            let (schema, revision, engines) = try object.parse(&input)
            guard schema == Lint.Check.Profile.schema else {
                throw .typeMismatch(expected: "source profile schema 2", got: "other schema")
            }
            return Lint.Check.Profile(revision: revision, engines: engines)
        }

        public func serialize(
            _ output: borrowing Lint.Check.Profile,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            try object.serialize((Lint.Check.Profile.schema, output.revision, output.engines), into: &buffer)
        }
    }
#endif
