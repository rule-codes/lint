public import Lint_Place
public import SwiftSyntax

extension Lint.Scope {

    public enum Declaration {}
}

extension Lint.Scope.Declaration {

    public static let topLevel: Swift::String = "(top level)"

    public static func identity(of node: some SyntaxProtocol) -> Swift::String {
        var components: [Swift::String] = []
        var current: Syntax? = Syntax(node).parent
        while let ancestor = current {
            if let component = component(of: ancestor) {
                components.append(component)
            }
            current = ancestor.parent
        }
        guard !components.isEmpty else { return topLevel }
        return components.reversed().joined(separator: ".")
    }

    public static func qualified(type node: Syntax) -> Swift::String? {
        guard let own = Self.component(type: node) else { return nil }
        var components: [Swift::String] = [own]
        var current: Syntax? = node.parent
        while let ancestor = current {
            if let component = Self.component(type: ancestor) {
                components.append(component)
            }
            current = ancestor.parent
        }
        return components.reversed().joined(separator: ".")
    }

    public static func component(type node: Syntax) -> Swift::String? {
        if let decl = Self.type(node) { return unescaped(decl.name.text) }
        if let decl = node.as(ExtensionDeclSyntax.self) { return name(type: decl.extendedType) }
        return nil
    }

    public static func type(_ node: some SyntaxProtocol) -> (any DeclGroupSyntax & NamedDeclSyntax)? {
        if let node = node.as(ProtocolDeclSyntax.self) { return node }
        return nominal(node)
    }

    public static func nominal(
        _ node: some SyntaxProtocol
    ) -> (any DeclGroupSyntax & NamedDeclSyntax & WithGenericParametersSyntax)? {
        let node = Syntax(node)
        switch node.kind {
        case .structDecl: return StructDeclSyntax(node)
        case .classDecl: return ClassDeclSyntax(node)
        case .enumDecl: return EnumDeclSyntax(node)
        case .actorDecl: return ActorDeclSyntax(node)
        default: return nil
        }
    }

    public static func implementation(_ node: some SyntaxProtocol) -> (any DeclGroupSyntax)? {
        if let node = node.as(ExtensionDeclSyntax.self) { return node }
        return nominal(node)
    }

    public static func written(_ declaration: some DeclGroupSyntax) -> Swift::String {
        var written = ""
        if let named = Self.type(declaration) { written = named.name.text }
        if let group = declaration.as(ExtensionDeclSyntax.self) { written = group.extendedType.trimmedDescription }
        return written
    }

    public static func isCallable(_ node: some SyntaxProtocol) -> Swift::Bool {
        switch node.kind {
        case .functionDecl, .initializerDecl, .deinitializerDecl, .subscriptDecl, .accessorDecl: true
        default: false
        }
    }

    public static func parameters(of node: some SyntaxProtocol) -> FunctionParameterListSyntax? {
        if let function = node.as(FunctionDeclSyntax.self) { return function.signature.parameterClause.parameters }
        if let initializer = node.as(InitializerDeclSyntax.self) { return initializer.signature.parameterClause.parameters }
        return node.as(SubscriptDeclSyntax.self)?.parameterClause.parameters
    }

    public static func name(type: TypeSyntax) -> Swift::String {
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            return unescaped(identifier.name.text)
        }
        if let member = type.as(MemberTypeSyntax.self) {
            return name(type: member.baseType) + "." + unescaped(member.name.text)
        }
        return type.trimmedDescription
    }

    public static func leaf(_ type: TypeSyntax) -> Swift::String {
        var current = type
        while true {
            if let attributed = current.as(AttributedTypeSyntax.self) {
                current = attributed.baseType
            } else if let optional = current.as(OptionalTypeSyntax.self) {
                current = optional.wrappedType
            } else if let unwrapped = current.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
                current = unwrapped.wrappedType
            } else {
                break
            }
        }
        if let identifier = current.as(IdentifierTypeSyntax.self) {
            return unescaped(identifier.name.text)
        }
        if let member = current.as(MemberTypeSyntax.self) {
            return unescaped(member.name.text)
        }
        return current.trimmedDescription
    }

    public static func component(of node: Syntax) -> Swift::String? {
        if let type = component(type: node) { return type }
        if let decl = node.as(FunctionDeclSyntax.self) {
            return unescaped(decl.name.text) + signature(decl.signature.parameterClause)
        }
        if let decl = node.as(InitializerDeclSyntax.self) {
            return "init" + signature(decl.signature.parameterClause)
        }
        if let decl = node.as(SubscriptDeclSyntax.self) {
            return "subscript" + signature(decl.parameterClause)
        }
        if node.is(DeinitializerDeclSyntax.self) {
            return "deinit"
        }
        if let decl = node.as(VariableDeclSyntax.self),
            let pattern = decl.bindings.first?.pattern.as(IdentifierPatternSyntax.self)
        {
            return unescaped(pattern.identifier.text)
        }
        return nil
    }

    internal static func signature(_ clause: FunctionParameterClauseSyntax) -> Swift::String {
        var labels = ""
        for parameter in clause.parameters {
            labels += unescaped(parameter.firstName.text) + ":"
        }
        return "(" + labels + ")"
    }

    fileprivate static func unescaped(_ text: Swift::String) -> Swift::String {
        Lint.Syntax.Identifier.unescaped(text)
    }
}
