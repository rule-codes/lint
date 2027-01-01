import Lint_Place
public import SwiftSyntax

extension Lint.Source {

    internal final class IndexCollector: SyntaxVisitor {

        var index = Lint.Source.Index()

        private func qualifiedName(_ name: Swift::String, _ node: Syntax) -> Swift::String {
            var components = [name]
            var current = node.parent
            while let candidate = current {
                if let decl = Lint.Scope.Declaration.nominal(candidate) {
                    components.insert(decl.name.text, at: 0)
                } else if let decl = candidate.as(ExtensionDeclSyntax.self) {
                    components.insert(Lint.Source.Index.spelling(of: decl.extendedType), at: 0)
                    break
                }
                current = candidate.parent
            }
            return components.joined(separator: ".")
        }

        private func record(
            _ node: Syntax,
            kind: Lint.Source.Index.Kind,
            name: TokenSyntax,
            generics: GenericParameterClauseSyntax?,
            inheritance: InheritanceClauseSyntax?
        ) {
            let qualified = qualifiedName(name.text, node)
            recordDeclaration(kind, qualified: qualified, name: name.text, generics: generics)
            index.parameters[qualified, default: []].formUnion(
                generics?.parameters.map { Lint.Syntax.Identifier.unescaped($0.name.text) } ?? []
            )
            if qualified == name.text {
                index.roots.insert(Lint.Syntax.Identifier.unescaped(name.text))
            }
            let hasValueGeneric =
                generics?.parameters.contains { $0.specifier?.tokenKind == .keyword(.let) } ?? false
            if hasValueGeneric {
                index.valueGenerics.insert(qualified)
                index.valueGenerics.insert(name.text)
            }
            recordConformances(of: qualified, inheritance)
            recordConformances(of: name.text, inheritance)
        }

        private func recordDeclaration(
            _ kind: Lint.Source.Index.Kind,
            qualified: Swift::String,
            name: Swift::String,
            generics: GenericParameterClauseSyntax?
        ) {
            let parameters = generics?.parameters.map(\.name.text) ?? []
            for key in Swift::Set([qualified, name]) {
                index.kinds[key, default: []].insert(kind)
                if !parameters.isEmpty, index.generics[key]?.isEmpty ?? true { index.generics[key] = parameters }
            }
        }

        private func recordConformances(of type: Swift::String, _ clause: InheritanceClauseSyntax?) {
            guard let clause else { return }
            let leaves = clause.inheritedTypes.map {
                Lint.Source.Index.leaf(of: Lint.Source.Index.spelling(of: $0.type))
            }
            index.conformances[type, default: []].formUnion(leaves)
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            record(Syntax(node), kind: .`struct`, name: node.name, generics: node.genericParameterClause, inheritance: node.inheritanceClause)
            return .visitChildren
        }

        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            record(Syntax(node), kind: .`enum`, name: node.name, generics: node.genericParameterClause, inheritance: node.inheritanceClause)
            return .visitChildren
        }

        private func recordClass(_ node: ClassDeclSyntax) {
            let qualified = qualifiedName(node.name.text, Syntax(node))
            let first = node.inheritanceClause?.inheritedTypes.first.map { Lint.Source.Index.spelling(of: $0.type) }
            index.classes[qualified, default: []].formUnion(first.map { [$0] } ?? [])
            for member in Lint.Syntax.Conditional.members(node.memberBlock) {
                let modifiers = member.decl.asProtocol((any WithModifiersSyntax).self)?.modifiers
                guard modifiers?.contains(where: { $0.name.tokenKind == .keyword(.override) }) ?? false else { continue }
                index.overrides[qualified, default: []].formUnion(Lint.Source.Index.signatures(of: member.decl))
            }
        }

        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            recordClass(node)
            record(Syntax(node), kind: .`class`, name: node.name, generics: node.genericParameterClause, inheritance: node.inheritanceClause)
            return .visitChildren
        }

        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            record(Syntax(node), kind: .`actor`, name: node.name, generics: node.genericParameterClause, inheritance: node.inheritanceClause)
            index.conformances[qualifiedName(node.name.text, Syntax(node)), default: []].insert("Actor")
            index.conformances[node.name.text, default: []].insert("Actor")
            return .visitChildren
        }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            let type = Lint.Source.Index.spelling(of: node.extendedType)
            recordConformances(of: type, node.inheritanceClause)
            recordConformances(of: Lint.Source.Index.leaf(of: type), node.inheritanceClause)
            return .visitChildren
        }

        private func recordMember(_ name: TokenSyntax, _ node: Syntax) {
            let visibility = Lint.Visibility.effective(of: node)
            guard visibility == .public || visibility == .package else { return }
            guard let owner = Lint.Source.Index.owner(of: node) else { return }
            index.members[owner, default: []].insert(Lint.Syntax.Identifier.unescaped(name.text))
        }

        private func recordReferences(
            _ name: Swift::String,
            of body: some SyntaxProtocol,
            from node: Syntax,
            parameters: FunctionParameterListSyntax? = nil
        ) {
            let owner = Lint.Source.Index.owner(of: node).map { Lint.Source.Index.leaf(of: $0) }
            let shadowing = Swift::Set(
                parameters?.map { Lint.Syntax.Identifier.unescaped(($0.secondName ?? $0.firstName).text) } ?? []
            )
            index.references[Lint.Syntax.Identifier.unescaped(name), default: []].formUnion(
                Lint.Source.Index.references(in: body, of: owner, shadowing: shadowing)
            )
        }

        override func visit(_ node: InitializerDeclSyntax) -> SyntaxVisitorContinueKind {
            if let body = node.body, let owner = Lint.Source.Index.owner(of: Syntax(node)) {
                recordReferences(
                    Lint.Source.Index.leaf(of: owner),
                    of: body,
                    from: Syntax(node),
                    parameters: node.signature.parameterClause.parameters
                )
            }
            return .visitChildren
        }

        override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
            recordMember(node.name, Syntax(node))
            if let body = node.body {
                recordReferences(node.name.text, of: body, from: Syntax(node), parameters: node.signature.parameterClause.parameters)
            }
            let isStatic = node.modifiers.contains { $0.name.text == "static" }
            if !isStatic, Lint.Source.Index.Environment.isWork(node), let owner = Lint.Source.Index.owner(of: Syntax(node)) {
                index.environment.working.insert(owner)
            }
            return .visitChildren
        }

        override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
            for binding in node.bindings {
                guard let pattern = binding.pattern.as(IdentifierPatternSyntax.self) else { continue }
                recordMember(pattern.identifier, Syntax(node))
                recordValue(pattern.identifier, binding, of: node)
                if let accessors = binding.accessorBlock {
                    recordReferences(pattern.identifier.text, of: accessors, from: Syntax(node))
                }
            }
            return .visitChildren
        }

        private func recordValue(_ name: TokenSyntax, _ binding: PatternBindingSyntax, of node: VariableDeclSyntax) {
            guard let type = binding.typeAnnotation?.type, node.parent?.is(MemberBlockItemSyntax.self) == true,
                let owner = Lint.Source.Index.owner(of: Syntax(node))
            else { return }
            if Lint.Source.Index.Environment.isValues(owner) {
                let spelled = Lint.Source.Index.Environment.isWork(type) ? "any" : Lint.Source.Index.Environment.held(type)
                index.environment.values[Lint.Syntax.Identifier.unescaped(name.text), default: []].insert(spelled)
                return
            }
            let stored = binding.accessorBlock == nil && !node.modifiers.contains { $0.name.text == "static" }
            guard stored else { return }
            if Lint.Source.Index.Environment.isWork(type) {
                index.environment.working.insert(owner)
            } else {
                index.environment.holds[owner, default: []].insert(Lint.Source.Index.Environment.held(type))
            }
        }

        override func visit(_ node: AttributeSyntax) -> SyntaxVisitorContinueKind {
            guard Lint.Source.Index.spelling(of: node.attributeName).hasSuffix("Dependency"),
                case .argumentList(let arguments) = node.arguments, let first = arguments.first?.expression
            else { return .visitChildren }
            let name = first.as(KeyPathExprSyntax.self)?.components.last?.component.as(KeyPathPropertyComponentSyntax.self)
            index.environment.reads.insert(
                name.map { Lint.Syntax.Identifier.unescaped($0.declName.baseName.text) } ?? Lint.Source.Index.Environment.unnamed
            )
            return .visitChildren
        }

        override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
            index.roots.insert(Lint.Syntax.Identifier.unescaped(node.name.text))
            recordDeclaration(.protocol, qualified: qualifiedName(node.name.text, Syntax(node)), name: node.name.text, generics: nil)
            let names = node.memberBlock.members.compactMap {
                $0.decl.as(AssociatedTypeDeclSyntax.self)?.name.text
            }
            index.associatedTypes[node.name.text, default: []].formUnion(names)
            let members = node.memberBlock.members.flatMap { member -> [Swift::String] in
                if let variable = member.decl.as(VariableDeclSyntax.self) {
                    return variable.bindings.compactMap { $0.pattern.as(IdentifierPatternSyntax.self)?.identifier.text }
                }
                if let function = member.decl.as(FunctionDeclSyntax.self) { return [function.name.text] }
                if let subscriptDecl = member.decl.as(SubscriptDeclSyntax.self) { return [subscriptDecl.subscriptKeyword.text] }
                return []
            }
            let qualified = qualifiedName(node.name.text, Syntax(node))
            index.requirements[node.name.text, default: []].formUnion(members)
            index.requirements[qualified, default: []].formUnion(members)
            index.refinements[qualified, default: []].formUnion(
                node.inheritanceClause?.inheritedTypes.map { Lint.Source.Index.spelling(of: $0.type) } ?? []
            )
            recordConformances(of: node.name.text, node.inheritanceClause)
            return .visitChildren
        }
    }
}
