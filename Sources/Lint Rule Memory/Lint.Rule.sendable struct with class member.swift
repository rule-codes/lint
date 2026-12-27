#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import Lint_Rule_Scope
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `sendable struct with class member` = Lint.Rule(.`sendable struct with class member`, default: .error) { source in
            let collector = MemoryStructSendableClassMemberClassCollector(viewMode: .sourceAccurate)
            collector.walk(source.tree)
            let visitor = MemoryStructSendableClassMemberVisitor(declaredClassNames: collector.names)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    @usableFromInline
    internal let memoryStructSendableClassMemberKnownClassNames: Swift::Set<Swift::String> = [
        "NSObject", "Thread", "DispatchQueue", "AnyObject",
    ]

    internal final class MemoryStructSendableClassMemberClassCollector: SyntaxVisitor {
        var names: Swift::Set<Swift::String> = []

        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            names.insert(node.name.text)
            return .visitChildren
        }
    }

    internal func memoryStructSendableClassMemberIsClassType(
        _ name: Swift::String,
        in declared: Swift::Set<Swift::String>
    ) -> Swift::Bool {
        declared.contains(name) || memoryStructSendableClassMemberKnownClassNames.contains(name)
    }

    internal func memoryStructSendableClassMemberUncheckedSendable(
        _ clause: InheritanceClauseSyntax?
    )
        -> Swift::Bool
    {
        clause?.inheritedTypes.contains { inherited in
            Lint.Syntax.isUnchecked(inherited) && memoryTypeIsStandard(inherited.type, named: "Sendable")
        } == true
    }

    internal func memoryStructSendableClassMemberIsComputed(_ node: VariableDeclSyntax) -> Swift::Bool {
        node.bindings.contains { $0.accessorBlock != nil }
    }
#endif
