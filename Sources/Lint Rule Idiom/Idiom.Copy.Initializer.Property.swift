#if Rule
    internal import SwiftSyntax

    extension Idiom.Copy.Initializer {
        struct Property {
            let name: Swift::String
            let type: TypeSyntax?
            let defaults: Swift::Bool
            let access: Access
        }
    }
#endif
