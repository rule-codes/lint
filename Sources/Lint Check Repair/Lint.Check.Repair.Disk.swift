#if Check
    public import Byte
    import Product_Macro

    extension Lint.Check.Repair {
        @Memberwise
        public struct Disk: Sendable {
            public let exists: @Sendable (Swift.String) -> Swift.Bool
            public let read: @Sendable (Swift.String) -> Result<[Byte], Lint.Check.Reason>
            public let write: @Sendable (Swift.String, [Byte]) -> Result<Void, Lint.Check.Reason>
            public let move: @Sendable (Swift.String, Swift.String) -> Result<Void, Lint.Check.Reason>
            public let delete: @Sendable (Swift.String) -> Result<Void, Lint.Check.Reason>
        }
    }
#endif
