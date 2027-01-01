#if Check
    extension Lint.Check.Artifact.Provenance {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("status", JSON.String()),
                JSON.Member(
                    "binding",
                    JSON.Optional(Lint.Check.Artifact.Provenance.Generated.coder, nulls: .omitted),
                    absent: .some(nil)
                )
            )

            public init() {}
        }
    }

    extension Lint.Check.Artifact.Provenance.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Artifact.Provenance
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Artifact.Provenance {
            let (status, binding) = try object.parse(&input)
            switch (status, binding) {
            case ("authored", nil): return .authored
            case ("generated", let binding?): return .generated(binding)
            default: throw .typeMismatch(expected: "authored or generated provenance", got: status)
            }
        }

        public func serialize(
            _ output: borrowing Lint.Check.Artifact.Provenance,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            switch copy output {
            case .authored: try object.serialize(("authored", nil), into: &buffer)
            case .generated(let binding): try object.serialize(("generated", binding), into: &buffer)
            }
        }
    }
#endif
