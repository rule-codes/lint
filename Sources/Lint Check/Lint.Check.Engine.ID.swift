#if Check
    extension Lint.Check.Engine {
        public struct ID: Hashable, Sendable {
            public let token: Swift.String

            public init(_ token: Swift.String) {
                self.token = token
            }
        }
    }

    extension Lint.Check.Engine.ID: JSON.Coded {

        public static var coder: Coder { Coder() }
    }
#endif
