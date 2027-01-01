#if Rule
    internal import Lint
    internal import Lint_Place
    internal import Lint_Rule_Scope
    internal import SwiftSyntax

    internal struct `Concurrency Stored Locks` {
        struct Stored {
            let position: AbsolutePosition
            let kind: `Concurrency Lock Kind`
        }

        private(set) var stored: [Stored] = []
        private(set) var boxes: [AbsolutePosition] = []

        init(in tree: SourceFileSyntax) {
            Lint.Syntax.walk(in: tree) { node in
                if let declaration = node.as(VariableDeclSyntax.self) {
                    collect(declaration)
                } else if let type = node.as(ClassDeclSyntax.self) {
                    collect(type)
                }
                return .visitChildren
            }
        }

        private mutating func collect(_ node: VariableDeclSyntax) {
            guard concurrencyIsKept(node) else { return }
            for binding in node.bindings where concurrencyIsStored(binding) {
                guard let kind = `Concurrency Lock Kind`(binding: binding) else { continue }
                stored.append(Stored(position: node.positionAfterSkippingLeadingTrivia, kind: kind))
            }
        }

        private mutating func collect(_ node: ClassDeclSyntax) {
            guard let parameters = node.genericParameterClause?.parameters.map(\.name.text) else { return }
            let bindings = node.memberBlock.members.compactMap { $0.decl.as(VariableDeclSyntax.self) }
                .filter { declaration in
                    !declaration.modifiers.contains { $0.name.tokenKind == .keyword(.static) || $0.name.tokenKind == .keyword(.class) }
                }
                .flatMap(\.bindings)
                .filter(concurrencyIsStored)
            guard !bindings.isEmpty, bindings.allSatisfy({ Self.boxes($0, parameters) }) else { return }
            boxes.append(node.name.positionAfterSkippingLeadingTrivia)
        }

        private static func boxes(_ binding: PatternBindingSyntax, _ parameters: [Swift::String]) -> Swift::Bool {
            guard let kind = `Concurrency Lock Kind`(binding: binding), kind != .other, kind != .dispatch else { return false }
            if let type = binding.typeAnnotation?.type {
                return holds(concurrencyGenericArguments(type), parameters)
            }
            let call = binding.initializer?.value.as(FunctionCallExprSyntax.self)
            let generic = call?.calledExpression.as(GenericSpecializationExprSyntax.self)
            return holds(concurrencyTypes(in: generic?.genericArgumentClause), parameters)
        }

        private static func holds(_ types: [TypeSyntax], _ parameters: [Swift::String]) -> Swift::Bool {
            let paths = Swift::Set(parameters.map { [$0] })
            return types.contains { concurrencyTypePath($0).map(paths.contains) == true }
        }
    }
#endif
