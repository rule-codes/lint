public import Lint_Place
public import SwiftSyntax

extension Lint {

    public enum Visibility: Swift::String, Sendable, Hashable, Codable, Comparable, CaseIterable {
        case `public`
        case `package`
        case `internal`
        case `fileprivate`
        case `private`
    }
}

extension Lint.Visibility {

    @inlinable
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.ordinal < rhs.ordinal
    }

    @inlinable
    public var ordinal: Swift::Int {
        switch self {
        case .public: return 4
        case .package: return 3
        case .internal: return 2
        case .fileprivate: return 1
        case .private: return 0
        }
    }

    @inlinable
    public var token: Swift::String {
        switch self {
        case .public: "public"
        case .package: "package"
        case .internal: "internal"
        case .fileprivate: "fileprivate"
        case .private: "private"
        }
    }
}

extension Lint.Visibility {

    @inlinable
    public static func declared(in modifiers: DeclModifierListSyntax) -> Lint.Visibility? {
        for modifier in modifiers {
            if let level = level(of: modifier) { return level }
        }
        return nil
    }

    @inlinable
    public static func isDeclared(minimum: Lint.Visibility, in modifiers: DeclModifierListSyntax) -> Swift::Bool {
        modifiers.contains { modifier in level(of: modifier).map { $0 >= minimum } ?? false }
    }

    @inlinable
    public static func isDeclared(
        minimum: Lint.Visibility,
        in modifiers: DeclModifierListSyntax,
        orExtensionAround node: Syntax
    ) -> Swift::Bool {
        if isDeclared(minimum: minimum, in: modifiers) { return true }
        var current = node.parent
        while let candidate = current {
            if let decl = candidate.as(ExtensionDeclSyntax.self) { return isDeclared(minimum: minimum, in: decl.modifiers) }
            current = candidate.parent
        }
        return false
    }

    @usableFromInline
    static func level(of modifier: DeclModifierSyntax) -> Lint.Visibility? {
        switch modifier.name.tokenKind {
        case .keyword(.public), .keyword(.open): .public
        case .keyword(.package): .package
        case .keyword(.internal): .internal
        case .keyword(.fileprivate): .fileprivate
        case .keyword(.private): .private
        default: nil
        }
    }

    @inlinable
    public static func effective(of node: Syntax) -> Lint.Visibility {
        guard let modifiers = modifiers(of: node) else {
            return enclosingDeclaration(of: node).map(effective(of:)) ?? .internal
        }
        if node.is(ExtensionDeclSyntax.self) {
            return declared(in: modifiers) ?? .public
        }
        let container = enclosingDeclaration(of: node)
        let own = declared(in: modifiers) ?? defaultVisibility(in: container)
        return container.map { Swift::min(own, effective(of: $0)) } ?? own
    }

    @usableFromInline
    static func enclosingDeclaration(of node: Syntax) -> Syntax? {
        var cursor = node.parent
        while let candidate = cursor {
            if modifiers(of: candidate) != nil { return candidate }
            cursor = candidate.parent
        }
        return nil
    }

    @usableFromInline
    static func defaultVisibility(in container: Syntax?) -> Lint.Visibility {
        if let decl = container?.as(ExtensionDeclSyntax.self) {
            declared(in: decl.modifiers) ?? .internal
        } else if let decl = container?.as(ProtocolDeclSyntax.self) {
            declared(in: decl.modifiers) ?? .internal
        } else {
            .internal
        }
    }

    @usableFromInline
    static func modifiers(of node: Syntax) -> DeclModifierListSyntax? {
        switch node.kind {
        case .structDecl, .classDecl, .enumDecl, .actorDecl, .extensionDecl, .protocolDecl, .functionDecl, .initializerDecl,
            .subscriptDecl, .variableDecl, .typeAliasDecl, .associatedTypeDecl:
            node.asProtocol((any WithModifiersSyntax).self)?.modifiers

        default: nil
        }
    }
}
