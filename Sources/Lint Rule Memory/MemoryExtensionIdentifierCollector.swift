#if Rule
    internal import SwiftSyntax

    internal final class MemoryExtensionIdentifierCollector: SyntaxVisitor {
        var names: Swift::Set<Swift::String> = []
        init() { super.init(viewMode: .sourceAccurate) }
        override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
            names.insert(node.name.text)
            return .visitChildren
        }
    }
#endif
