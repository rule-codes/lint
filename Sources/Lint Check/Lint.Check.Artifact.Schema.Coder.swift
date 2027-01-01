#if Check
    extension Lint.Check.Artifact.Schema {
        public struct Coder: JSON.Coding {
            public init() {}
        }
    }

    extension Lint.Check.Artifact.Schema.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Artifact.Schema
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { .string }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Artifact.Schema {
            Lint.Check.Artifact.Schema(try JSON.String().parse(&input))
        }

        public func serialize(_ output: borrowing Lint.Check.Artifact.Schema, into buffer: inout Buffer) throws(JSON.Error) {
            try JSON.String().serialize(output.token, into: &buffer)
        }
    }
#endif
