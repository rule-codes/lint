#if Check
    extension Lint.Check.Artifact.Verdict {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("status", JSON.String()),
                JSON.Member(
                    "reasons",
                    JSON.Optional(JSON.Array(Lint.Check.Reason.coder), nulls: .omitted),
                    absent: .some(nil)
                )
            )

            public init() {}
        }
    }

    extension Lint.Check.Artifact.Verdict.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Artifact.Verdict
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Artifact.Verdict {
            let (status, reasons) = try object.parse(&input)
            switch (status, reasons) {
            case ("clean", nil): return .clean
            case ("findings", let reasons?) where !reasons.isEmpty: return .findings(reasons)
            case ("unmeasured", let reasons?) where !reasons.isEmpty: return .unmeasured(reasons)
            default: throw .typeMismatch(expected: "artifact verdict", got: status)
            }
        }

        public func serialize(
            _ output: borrowing Lint.Check.Artifact.Verdict,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            switch copy output {
            case .clean: try object.serialize(("clean", nil), into: &buffer)
            case .findings(let reasons): try object.serialize(("findings", reasons), into: &buffer)
            case .unmeasured(let reasons): try object.serialize(("unmeasured", reasons), into: &buffer)
            }
        }
    }
#endif
