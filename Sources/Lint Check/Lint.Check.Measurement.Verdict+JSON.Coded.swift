#if Check
    extension Lint.Check.Measurement.Verdict: JSON.Coded {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("state", JSON.String()),
                JSON.Member(
                    "findings",
                    JSON.Optional(JSON.Array(Lint.Check.Finding.coder), nulls: .omitted),
                    absent: .some(nil)
                ),
                JSON.Member(
                    "reasons",
                    JSON.Optional(JSON.Array(Lint.Check.Reason.coder), nulls: .omitted),
                    absent: .some(nil)
                )
            )

            public init() {}
        }

        public static var coder: Coder { Coder() }
    }

    extension Lint.Check.Measurement.Verdict.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Measurement.Verdict
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Measurement.Verdict {
            let (state, findings, reasons) = try object.parse(&input)
            switch (state, findings, reasons) {
            case ("clean", nil, nil): return .clean
            case ("findings", let findings?, nil) where !findings.isEmpty: return .findings(findings)
            case ("unmeasured", nil, let reasons?) where !reasons.isEmpty: return .unmeasured(reasons)
            case ("not-requested", nil, nil): return .notRequested
            default: throw .typeMismatch(expected: "measurement verdict", got: state)
            }
        }

        public func serialize(
            _ output: borrowing Lint.Check.Measurement.Verdict,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            switch copy output {
            case .clean: try object.serialize(("clean", nil, nil), into: &buffer)
            case .findings(let findings): try object.serialize(("findings", findings, nil), into: &buffer)
            case .unmeasured(let reasons): try object.serialize(("unmeasured", nil, reasons), into: &buffer)
            case .notRequested: try object.serialize(("not-requested", nil, nil), into: &buffer)
            }
        }
    }
#endif
