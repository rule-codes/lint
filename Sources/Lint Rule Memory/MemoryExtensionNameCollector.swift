#if Rule
    internal import SwiftSyntax

    internal final class MemoryExtensionNameCollector: SyntaxVisitor {
        var names: Swift::Set<Swift::String> = []
        init() { super.init(viewMode: .sourceAccurate) }
        override func visit(_ node: GenericArgumentSyntax) -> SyntaxVisitorContinueKind {
            let mentions = MemoryExtensionIdentifierCollector()
            mentions.walk(node)
            names.formUnion(mentions.names)
            return .skipChildren
        }
    }
#endif
