#if Check
    extension Lint.Check.Subject.Binding {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("identity", JSON.String()),
                JSON.Member("digest", JSON.String())
            )

            public init() {}
        }
    }

    extension Lint.Check.Subject.Binding.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Subject.Binding
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Subject.Binding {
            let (identity, digest) = try object.parse(&input)
            guard let parsed = NIST.FIPS.`180`.Digest(hex: digest) else {
                throw .typeMismatch(expected: "lowercase hex digest", got: "other")
            }
            return Lint.Check.Subject.Binding(identity: identity, digest: parsed)
        }

        public func serialize(
            _ output: borrowing Lint.Check.Subject.Binding,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            try object.serialize((output.identity, output.digest.hex), into: &buffer)
        }
    }
#endif
