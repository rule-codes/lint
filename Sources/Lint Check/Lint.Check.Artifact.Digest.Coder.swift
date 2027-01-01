#if Check
    extension Lint.Check.Artifact.Digest {
        public struct Coder: JSON.Coding {
            public init() {}
        }
    }

    extension Lint.Check.Artifact.Digest.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Artifact.Digest
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { .string }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Artifact.Digest {
            Lint.Check.Artifact.Digest(try JSON.String().parse(&input))
        }

        public func serialize(_ output: borrowing Lint.Check.Artifact.Digest, into buffer: inout Buffer) throws(JSON.Error) {
            try JSON.String().serialize(output.hex, into: &buffer)
        }
    }
#endif
