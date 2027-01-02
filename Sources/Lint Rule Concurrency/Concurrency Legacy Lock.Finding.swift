#if Rule
    internal import SwiftSyntax

    extension `Concurrency Legacy Lock` {
        struct Finding {
            let position: AbsolutePosition
            var voidLock: Swift::Bool = false
            var recursive: Swift::Bool = false
        }
    }
#endif
