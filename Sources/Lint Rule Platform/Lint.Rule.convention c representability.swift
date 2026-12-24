#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `convention c representability` = Lint.Rule(.`convention c representability`) { source in
            let visitor = PlatformConventionCRepresentabilityVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal func platformConventionCRepresentabilityHasConventionC(
        _ attributes: AttributeListSyntax
    )
        -> Swift::Bool
    {
        for attribute in attributes {
            guard let attr = attribute.as(AttributeSyntax.self) else { continue }
            guard attr.attributeName.trimmedDescription == "convention" else { continue }
            if let arguments = attr.arguments,
                case .argumentList(let labeled) = arguments
            {
                if let first = labeled.first,
                    let identifier = first.expression.as(DeclReferenceExprSyntax.self),
                    identifier.baseName.text == "c"
                {
                    return true
                }
            }
        }
        return false
    }

    internal func platformConventionCRepresentabilityIsUnsafePointerToUserType(
        _ type: TypeSyntax
    )
        -> Swift::Bool
    {
        var current = type
        while let optional = current.as(OptionalTypeSyntax.self) {
            current = optional.wrappedType
        }
        while let iuo = current.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
            current = iuo.wrappedType
        }
        while let attributed = current.as(AttributedTypeSyntax.self) {
            current = attributed.baseType
        }
        guard let identifier = current.as(IdentifierTypeSyntax.self) else {
            return false
        }
        guard
            identifier.name.text == "UnsafeMutablePointer"
                || identifier.name.text == "UnsafePointer"
        else { return false }
        guard let genericArgs = identifier.genericArgumentClause,
            let argument = genericArgs.arguments.first,
            let argumentType = argument.argument.as(TypeSyntax.self)
        else { return false }
        if platformConventionCRepresentabilityIsCInteropReference(argumentType) { return false }
        if platformConventionCRepresentabilityIsStdlibPrimitive(argumentType) { return false }
        if platformConventionCRepresentabilityIsImportedCSpelling(argumentType) { return false }
        return true
    }

    private func platformConventionCRepresentabilityIsStdlibPrimitive(
        _ type: TypeSyntax
    )
        -> Swift::Bool
    {
        guard let identifier = type.as(IdentifierTypeSyntax.self) else { return false }
        return platformConventionCRepresentabilityStdlibPrimitiveNames.contains(identifier.name.text)
    }

    private func platformConventionCRepresentabilityIsImportedCSpelling(
        _ type: TypeSyntax
    )
        -> Swift::Bool
    {
        guard let identifier = type.as(IdentifierTypeSyntax.self),
            identifier.genericArgumentClause == nil,
            let first = identifier.name.text.first
        else { return false }
        return first.isLowercase
    }

    private let platformConventionCRepresentabilityStdlibPrimitiveNames: Swift::Set<Swift::String> = [
        "Int8", "Int16", "Int32", "Int64",
        "UInt8", "UInt16", "UInt32", "UInt64",
        "Int", "UInt",
        "Float", "Double",
        "Bool",
        "UnsafeRawPointer", "UnsafeMutableRawPointer", "OpaquePointer",
    ]

    private func platformConventionCRepresentabilityIsCInteropReference(
        _ type: TypeSyntax
    )
        -> Swift::Bool
    {
        guard let member = type.as(MemberTypeSyntax.self) else { return false }
        var base = member.baseType
        while let nested = base.as(MemberTypeSyntax.self) { base = nested.baseType }
        guard let root = base.as(IdentifierTypeSyntax.self) else { return false }
        return platformPlatformConditionalCLibraryModules.contains(root.name.text)
    }

    internal final class PlatformConventionCRepresentabilityVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        override func visit(_ node: AttributedTypeSyntax) -> SyntaxVisitorContinueKind {
            guard platformConventionCRepresentabilityHasConventionC(node.attributes) else {
                return .visitChildren
            }
            guard let function = node.baseType.as(FunctionTypeSyntax.self) else {
                return .visitChildren
            }
            for parameter in function.parameters {
                guard
                    platformConventionCRepresentabilityIsUnsafePointerToUserType(
                        parameter.type
                    )
                else { continue }
                matches.append(Lint.Rule.Site(parameter.type))
            }
            return .visitChildren
        }
    }
#endif
