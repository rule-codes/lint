#if Check
    extension Lint.Check.Artifact.Provenance.Owner {
        public struct Coder: JSON.Coding {
            public init() {}
        }
    }

    extension Lint.Check.Artifact.Provenance.Owner.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Artifact.Provenance.Owner
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { .string }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Artifact.Provenance.Owner {
            Lint.Check.Artifact.Provenance.Owner(try JSON.String().parse(&input))
        }

        public func serialize(_ output: borrowing Lint.Check.Artifact.Provenance.Owner, into buffer: inout Buffer) throws(JSON.Error) {
            try JSON.String().serialize(output.identity, into: &buffer)
        }
    }
#endif
