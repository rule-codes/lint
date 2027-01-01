#if Check
    extension Lint.Check.Engine.ID {
        public struct Coder: JSON.Coding {
            public init() {}
        }
    }

    extension Lint.Check.Engine.ID.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Engine.ID
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { .string }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Engine.ID {
            Lint.Check.Engine.ID(try JSON.String().parse(&input))
        }

        public func serialize(_ output: borrowing Lint.Check.Engine.ID, into buffer: inout Buffer) throws(JSON.Error) {
            try JSON.String().serialize(output.token, into: &buffer)
        }
    }
#endif
