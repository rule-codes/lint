#if Check
    extension Lint.Check.Artifact.Purpose {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("role", JSON.String()),
                JSON.Member(
                    "control",
                    JSON.Optional(Lint.Check.Artifact.Purpose.Control.coder, nulls: .omitted),
                    absent: .some(nil)
                )
            )

            public init() {}
        }
    }

    extension Lint.Check.Artifact.Purpose.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Artifact.Purpose
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Artifact.Purpose {
            let (role, control) = try object.parse(&input)
            switch (role, control) {
            case ("governed-source", nil): return .governedSource
            case ("generated-policy", nil): return .generatedPolicy
            case ("control", let control?): return .control(control)
            default: throw .typeMismatch(expected: "artifact purpose", got: role)
            }
        }

        public func serialize(
            _ output: borrowing Lint.Check.Artifact.Purpose,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            switch copy output {
            case .governedSource: try object.serialize(("governed-source", nil), into: &buffer)
            case .generatedPolicy: try object.serialize(("generated-policy", nil), into: &buffer)
            case .control(let control): try object.serialize(("control", control), into: &buffer)
            }
        }
    }
#endif
