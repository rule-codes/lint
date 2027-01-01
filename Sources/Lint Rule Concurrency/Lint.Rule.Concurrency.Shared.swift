#if Rule
    internal import Path
    internal import Lint
    internal import Lint_Place
    internal import SwiftSyntax

    internal func concurrencyIsSourceFile(_ file: Path::Path) -> Swift::Bool {
        let path = file.portable
        guard path.hasPrefix("Sources/") || path.contains("/Sources/") else { return false }
        return !path.split(separator: "/").contains { $0.hasSuffix("Test Support") }
    }

    internal func concurrencyRefinesSendable(_ name: Swift::String, index: Lint.Source.Index) -> Swift::Bool {
        var pending = [name]
        var seen: Swift::Set<Swift::String> = []
        while let next = pending.popLast() {
            let leaf = next.split(separator: ".").suffix(1).joined()
            guard seen.insert(leaf).inserted else { continue }
            if leaf == "Sendable" || leaf == "Actor" || leaf == "SendableMetatype" { return true }
            pending.append(contentsOf: index.conformances[leaf] ?? [])
        }
        return false
    }

    internal func concurrencyDeclaresProtocol(_ name: Swift::String, index: Lint.Source.Index) -> Swift::Bool {
        let leaf = name.split(separator: ".").suffix(1).joined()
        return index.requirements[name] != nil || index.requirements[leaf] != nil
    }

    internal func concurrencyLeafName(_ type: TypeSyntax) -> Swift::String? {
        if let identifier = type.as(IdentifierTypeSyntax.self) { return identifier.name.text }
        if let member = type.as(MemberTypeSyntax.self) { return member.name.text }
        if let attributed = type.as(AttributedTypeSyntax.self) { return concurrencyLeafName(attributed.baseType) }
        return nil
    }

    internal func concurrencyGenericArguments(_ type: TypeSyntax) -> [TypeSyntax] {
        if let attributed = type.as(AttributedTypeSyntax.self) { return concurrencyGenericArguments(attributed.baseType) }
        if let member = type.as(MemberTypeSyntax.self) { return concurrencyTypes(in: member.genericArgumentClause) }
        return concurrencyTypes(in: type.as(IdentifierTypeSyntax.self)?.genericArgumentClause)
    }

    internal func concurrencyTypes(in clause: GenericArgumentClauseSyntax?) -> [TypeSyntax] {
        clause?.arguments.compactMap { $0.argument.as(TypeSyntax.self) } ?? []
    }

    internal func concurrencyUncheckedSendable(_ clause: InheritanceClauseSyntax?) -> InheritedTypeSyntax? {
        clause?.inheritedTypes.first { inherited in
            guard let attributed = inherited.type.as(AttributedTypeSyntax.self),
                concurrencyLeafName(attributed.baseType) == "Sendable"
            else { return false }
            return attributed.attributes.contains { element in
                element.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "unchecked"
            }
        }
    }

    internal func concurrencyAssignment(
        _ sequence: SequenceExprSyntax?
    ) -> (target: ExprSyntax, compound: Swift::Bool, value: [ExprSyntax])? {
        guard let elements = sequence?.elements, let target = elements.first, let sign = elements.dropFirst().first else { return nil }
        let compound: Swift::Bool
        if sign.is(AssignmentExprSyntax.self) {
            compound = false
        } else if let binary = sign.as(BinaryOperatorExprSyntax.self), concurrencyIsCompoundAssignment(binary.operator.text) {
            compound = true
        } else {
            return nil
        }
        return (target, compound, Swift::Array(elements.dropFirst(2)))
    }

    internal func concurrencyIsCompoundAssignment(_ text: Swift::String) -> Swift::Bool {
        text.hasSuffix("=") && !["==", "!=", "<=", ">=", "===", "!=="].contains(text)
    }

    internal func concurrencyLines(_ tree: SourceFileSyntax) -> [Swift::Substring] {
        let text = tree.description
        return text.split(omittingEmptySubsequences: false) { ["\n", "\r\n", "\r"].contains($0) }
    }

    internal func concurrencyStatesSafety(above line: Swift::Int, in lines: [Swift::Substring]) -> Swift::Bool {
        for above in zip(1..., lines).prefix(while: { $0.0 < line }).map(\.1).reversed() {
            let trimmed = above.drop { $0 == " " || $0 == "\t" }
            if trimmed.hasPrefix("// SAFETY:") { return true }
            guard trimmed.hasPrefix("//") || trimmed.hasPrefix("@") else { return false }
        }
        return false
    }
#endif
