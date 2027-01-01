#if Check
    extension Lint.Check.Repair.Evidence.Disposition: JSON.Coded {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("status", JSON.String()),
                JSON.Member(
                    "edits",
                    JSON.Optional(JSON.Array(Edit()), nulls: .omitted),
                    absent: .some(nil)
                ),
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

    extension Lint.Check.Repair.Evidence.Disposition.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Repair.Evidence.Disposition
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(
            _ input: inout JSON.Span.Stream
        ) throws(JSON.Error) -> Lint.Check.Repair.Evidence.Disposition {
            let (status, edits, reason) = try object.parse(&input)
            switch (status, edits, reason) {
            case ("unchanged", nil, nil): return .unchanged
            case ("edits", let edits?, nil): return .edits(edits)
            case ("refused", nil, let reason?): return .refused(reason)
            default: throw .typeMismatch(expected: "repair disposition", got: status)
            }
        }

        public func serialize(
            _ output: borrowing Lint.Check.Repair.Evidence.Disposition,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            switch copy output {
            case .unchanged: try object.serialize(("unchanged", nil, nil), into: &buffer)
            case .edits(let edits): try object.serialize(("edits", edits, nil), into: &buffer)
            case .refused(let reason): try object.serialize(("refused", nil, reason), into: &buffer)
            }
        }
    }
#endif
