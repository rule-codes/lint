#if Rule
    public import Lint
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `noncopyable error` = Lint.Rule(
            id: "noncopyable error",
            default: .warning,
            controls: [
                .init(
                    id: "noncopyable error conformance",
                    source: "struct Failure: Error, ~Copyable {}",
                    path: "Sources/Memory Core/NoncopyableError.swift",
                    expectation: .findings(1)
                ),
                .init(
                    id: "noncopyable error copyable",
                    source: "struct Failure: Error {}",
                    path: "Sources/Memory Core/CopyableError.swift",
                    expectation: .clean
                ),
                .init(
                    id: "noncopyable error conditional copyable",
                    source: "enum Either<Left: ~Copyable, Right: ~Copyable>: ~Copyable {}\n"
                        + "extension Either: Copyable where Left: Copyable, Right: Copyable {}\n"
                        + "extension Either: Swift.Error where Left: Swift.Error, Right: Swift.Error {}",
                    path: "Sources/Either/Either.swift",
                    expectation: .clean
                ),
                .init(
                    id: "noncopyable error conditional on one parameter",
                    source: "enum Either<Left: ~Copyable, Right: ~Copyable>: ~Copyable {}\n"
                        + "extension Either: Error where Left: Error {}",
                    path: "Sources/Either/Either.swift",
                    expectation: .findings(1)
                ),
                .init(
                    id: "noncopyable error conditional pack",
                    source: "struct Coproduct<each Element: ~Copyable>: ~Copyable {}\n"
                        + "extension Coproduct: Swift::Error where repeat each Element: Swift::Error {}",
                    path: "Sources/Coproduct/Coproduct.swift",
                    expectation: .clean
                ),
                .init(
                    id: "noncopyable error nonerror",
                    source: "struct Token: ~Copyable {}",
                    path: "Sources/Memory Core/NoncopyableToken.swift",
                    expectation: .clean
                ),
            ],
            observe: Lint.Rule.measured { source, severity in
                let collector = MemoryErrorNoncopyableExtensionCollector(viewMode: .sourceAccurate)
                collector.walk(source.tree)
                let visitor = MemoryErrorNoncopyableVisitor(
                    source: source.file,
                    severity: severity,
                    converter: source.converter,
                    errorConditions: collector.errorConditions
                )
                visitor.walk(source.tree)
                return visitor.matches
            }
        )
    }

    @usableFromInline
    internal let memoryErrorNoncopyableMessage: Swift::String =
        "[noncopyable error] [MEM-COPY-002]: `Error`-conforming types MUST NOT "
        + "suppress `Copyable`. `Swift.Error`'s existential boxing requires `Copyable`. "
        + "A `~Copyable` Error type fails to compile or to interoperate with the "
        + "throwing protocol surface. Use a non-throwing `Outcome` enum (`.success`/"
        + "`.failure`) carrying the move-only value, or hold the move-only state in "
        + "a copyable handle and reference it from the error."

    internal final class MemoryErrorNoncopyableExtensionCollector: SyntaxVisitor {
        var errorConditions: [Swift::String: [GenericWhereClauseSyntax?]] = [:]

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            guard let clause = node.inheritanceClause,
                clause.inheritedTypes.contains(where: { memoryErrorNoncopyableIsError($0.type) })
            else { return .visitChildren }
            errorConditions[node.extendedType.trimmedDescription, default: []].append(node.genericWhereClause)
            return .visitChildren
        }
    }

    internal func memoryErrorNoncopyableIsError(_ type: TypeSyntax) -> Bool {
        memoryErrorNoncopyableIsStandard(type, named: "Error")
    }

    internal func memoryErrorNoncopyableIsStandard(_ type: TypeSyntax, named name: Swift::String) -> Bool {
        var current = type
        while let attributed = current.as(AttributedTypeSyntax.self) {
            current = attributed.baseType
        }
        if let identifier = current.as(IdentifierTypeSyntax.self) {
            return identifier.name.text == name
        }
        if let member = current.as(MemberTypeSyntax.self), member.name.text == name,
            let base = member.baseType.as(IdentifierTypeSyntax.self)
        {
            return base.name.text == "Swift"
        }
        return false
    }
#endif
