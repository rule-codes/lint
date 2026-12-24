public import Lint_Place

#if Rule
    public import Lint
    internal import Lint_Rule_Definitions
    public import SwiftSyntax

    extension Lint.Rule {
        public static let `extension noncopyable constraint` = Lint.Rule(.`extension noncopyable constraint`) { source in
            guard !source.file.name.id.contains(" where ") else { return [] }
            let visitor = MemoryExtensionNoncopyableConstraintVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    @usableFromInline
    internal let memoryExtensionConstraintInexpressibleTypes: Swift::Set<Swift::String> = [
        "UnsafePointer",
        "UnsafeMutablePointer",
        "UnsafeRawPointer",
        "UnsafeMutableRawPointer",
        "UnsafeBufferPointer",
        "UnsafeMutableBufferPointer",
        "Array",
        "ArraySlice",
        "ContiguousArray",
        "CollectionOfOne",
        "EmptyCollection",
        "KeyValuePairs",
        "ReversedCollection",
        "Range",
        "ClosedRange",
        "PartialRangeFrom",
        "PartialRangeThrough",
        "PartialRangeUpTo",
        "Optional",
        "Dictionary",
        "Set",
        "String",
        "Substring",
        "Result",
    ]

    @usableFromInline
    internal let memoryExtensionConstraintInexpressibleQualifiedTypes: Swift::Set<Swift::String> = []

    public final class MemoryExtensionNoncopyableConstraintVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        public static func extendedTypeLeafName(_ type: TypeSyntax) -> Swift::String? {
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                return identifier.name.text
            }
            if let member = type.as(MemberTypeSyntax.self) {
                return member.name.text
            }
            return nil
        }

        private func extendedTypeQualifiedName(_ type: TypeSyntax) -> Swift::String? {
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                return identifier.name.text
            }
            if let member = type.as(MemberTypeSyntax.self) {
                guard let base = extendedTypeQualifiedName(member.baseType) else {
                    return nil
                }
                return "\(base).\(member.name.text)"
            }
            return nil
        }

        private func extensionTargetIsSyntacticallyNonGeneric(_ node: ExtensionDeclSyntax) -> Bool {
            if extendedTypeHasGenericArguments(node.extendedType) {
                return false
            }
            if node.genericWhereClause != nil {
                return false
            }
            return true
        }

        private func extendedTypeHasGenericArguments(_ type: TypeSyntax) -> Bool {
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                return identifier.genericArgumentClause != nil
            }
            if let member = type.as(MemberTypeSyntax.self) {
                if member.genericArgumentClause != nil {
                    return true
                }
                return extendedTypeHasGenericArguments(member.baseType)
            }
            return false
        }

        override public func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            if extensionTargetIsSyntacticallyNonGeneric(node) {
                return .visitChildren
            }
            if let qualified = extendedTypeQualifiedName(node.extendedType),
                memoryExtensionConstraintInexpressibleQualifiedTypes.contains(qualified)
            {
                return .visitChildren
            }
            if let leaf = Self.extendedTypeLeafName(node.extendedType),
                memoryExtensionConstraintInexpressibleTypes.contains(leaf)
            {
                return .visitChildren
            }
            let argumentNames = MemoryExtensionNameCollector()
            argumentNames.walk(node.extendedType)
            let finder = MemoryExtensionNoncopyableOwnershipFinder(extendedNames: argumentNames.names)
            finder.walk(node.memberBlock)
            guard finder.found else {
                return .visitChildren
            }
            let packFinder = MemoryExtensionPackExpansionFinder(viewMode: .sourceAccurate)
            packFinder.walk(node)
            guard !packFinder.found else {
                return .visitChildren
            }
            guard !memoryWhereClauseHasNoncopyable(node.genericWhereClause) else {
                return .visitChildren
            }
            guard !memoryWhereClauseHasPositiveCopyable(node.genericWhereClause) else {
                return .visitChildren
            }
            guard !memoryExtensionWhereClauseExcludesNoncopyable(node.genericWhereClause) else {
                return .visitChildren
            }
            matches.append(Lint.Rule.Site(node.extendedType))
            return .visitChildren
        }
    }

    private let memoryExtensionCopyableImplyingProtocols: Swift::Set<Swift::String> = [
        "AdditiveArithmetic", "Numeric", "SignedNumeric", "BinaryInteger", "FixedWidthInteger",
        "SignedInteger", "UnsignedInteger", "FloatingPoint", "BinaryFloatingPoint", "Strideable",
        "RawRepresentable", "Sequence", "Collection", "BidirectionalCollection",
        "RandomAccessCollection", "MutableCollection", "RangeReplaceableCollection",
        "StringProtocol", "Codable", "Encodable", "Decodable", "CaseIterable", "AnyObject",
    ]

    private func memoryExtensionWhereClauseExcludesNoncopyable(
        _ clause: GenericWhereClauseSyntax?
    ) -> Swift::Bool {
        guard let clause else { return false }
        for requirement in clause.requirements {
            if requirement.requirement.is(SameTypeRequirementSyntax.self) {
                return true
            }
            guard let conformance = requirement.requirement.as(ConformanceRequirementSyntax.self) else {
                continue
            }
            let types: [TypeSyntax] =
                conformance.rightType.as(CompositionTypeSyntax.self).map { $0.elements.map(\.type) }
                ?? [conformance.rightType]
            let names = types.compactMap { type in
                type.trimmedDescription.split(separator: ".").last.map(Swift::String.init)
            }
            if names.contains(where: memoryExtensionCopyableImplyingProtocols.contains) {
                return true
            }
        }
        return false
    }
#endif
