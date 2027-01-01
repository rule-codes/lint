#if Check
    extension Lint.Check.Rule.Coverage: JSON.Coded {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("status", JSON.String()),
                JSON.Member(
                    "reason",
                    JSON.Optional(Lint.Check.Reason.coder, nulls: .omitted),
                    absent: .some(nil)
                )
            )

            public init() {}
        }

        public static var coder: Coder { Coder() }
    }

    extension Lint.Check.Rule.Coverage.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Rule.Coverage
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Rule.Coverage {
            let (status, reason) = try object.parse(&input)
            switch (status, reason) {
            case ("measured", nil): return .measured
            case ("unmeasured", let reason?): return .unmeasured(reason)
            default: throw .typeMismatch(expected: "coverage status", got: status)
            }
        }

        public func serialize(
            _ output: borrowing Lint.Check.Rule.Coverage,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            switch copy output {
            case .measured: try object.serialize(("measured", nil), into: &buffer)
            case .unmeasured(let reason): try object.serialize(("unmeasured", reason), into: &buffer)
            }
        }
    }
#endif
