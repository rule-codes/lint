#if Rule
    internal import SwiftSyntax

    internal final class MemoryExtensionNameMentionFinder: SyntaxVisitor {
        var found = false
        private let names: Swift::Set<Swift::String>
        init(names: Swift::Set<Swift::String>) {
            self.names = names
            super.init(viewMode: .sourceAccurate)
        }
        override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
            if names.contains(node.name.text) { found = true }
            return .visitChildren
        }
    }
#endif
