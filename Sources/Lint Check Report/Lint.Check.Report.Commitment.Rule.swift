#if Check
    internal import JSON_Macros

    extension Lint.Check.Report.Commitment {
        @Coded
        public struct Rule: Equatable, Sendable {
            public let id: Lint.Check.Rule.ID
            public let controls: [Swift.String]

            public init(id: Lint.Check.Rule.ID, controls: [Swift.String]) {
                self.id = id
                self.controls = controls.sorted()
            }
        }
    }
#endif
