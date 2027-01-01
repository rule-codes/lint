#if Check
    extension Lint.Check.Repair.Capability: JSON.Coded {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("state", JSON.String()),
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

    extension Lint.Check.Repair.Capability.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Repair.Capability
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Repair.Capability {
            let (state, reason) = try object.parse(&input)
            switch (state, reason) {
            case ("automatic", nil): return .automatic
            case ("guarded", nil): return .guarded
            case ("transactional", nil): return .transactional
            case ("unavailable", let reason?): return .unavailable(reason)
            default: throw .typeMismatch(expected: "repair capability", got: state)
            }
        }

        public func serialize(
            _ output: borrowing Lint.Check.Repair.Capability,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            switch copy output {
            case .automatic: try object.serialize(("automatic", nil), into: &buffer)
            case .guarded: try object.serialize(("guarded", nil), into: &buffer)
            case .transactional: try object.serialize(("transactional", nil), into: &buffer)
            case .unavailable(let reason): try object.serialize(("unavailable", reason), into: &buffer)
            }
        }
    }
#endif
