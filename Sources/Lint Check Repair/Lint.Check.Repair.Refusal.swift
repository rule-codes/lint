#if Check
    extension Lint.Check.Repair {
        public struct Refusal: Sendable {
            public let reason: Lint.Check.Reason

            public init(_ reason: Lint.Check.Reason) { self.reason = reason }
        }
    }
#endif
