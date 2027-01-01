#if Check
    internal import JSON_Macros
    internal import Product_Macro

    extension Lint.Check {
        @Coded
        @Memberwise
        public struct Reason: Swift.Error, Hashable, Sendable {
            public let code: Swift.String
            public let detail: Swift.String
        }
    }

    extension Lint.Check.Reason: CustomStringConvertible {
        public var description: Swift.String { "\(code): \(detail)" }
    }
#endif
