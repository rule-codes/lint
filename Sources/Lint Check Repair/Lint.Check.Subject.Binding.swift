#if Check
    import Product_Macro

    extension Lint.Check.Subject {
        @Memberwise
        public struct Binding: Hashable, Sendable {
            public let identity: Swift.String
            public let digest: NIST.FIPS.`180`.Digest
        }
    }

    extension Lint.Check.Subject.Binding: JSON.Coded {

        public static var coder: Coder { Coder() }
    }
#endif
