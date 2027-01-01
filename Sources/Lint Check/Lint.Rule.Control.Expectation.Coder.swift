#if Check
    internal import Cardinal

    extension Lint.Rule.Control.Expectation: JSON.Coded {
        public static var coder: Coder { Coder() }
    }

    extension Lint.Rule.Control.Expectation {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("status", JSON.String()),
                JSON.Member("count", JSON.Optional(JSON.Number<Swift.Int>(), nulls: .omitted), absent: .some(nil))
            )

            public init() {}
        }
    }

    extension Lint.Rule.Control.Expectation.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Rule.Control.Expectation
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(
            _ input: inout JSON.Span.Stream
        ) throws(JSON.Error) -> Lint.Rule.Control.Expectation {
            let (status, count) = try object.parse(&input)
            switch (status, count) {
            case ("clean", nil): return .clean
            case ("findings", let count?) where count >= 0: return .findings(Cardinal(count.magnitude))
            default: throw .typeMismatch(expected: "control expectation", got: status)
            }
        }

        public func serialize(
            _ output: borrowing Lint.Rule.Control.Expectation,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            switch copy output {
            case .clean: try object.serialize(("clean", nil), into: &buffer)
            case .findings: try object.serialize(("findings", output.count), into: &buffer)
            }
        }
    }
#endif
