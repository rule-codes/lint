#if Rule
    internal import SwiftSyntax

    internal func memoryWhereClauseHasPositiveCopyable(
        _ clause: GenericWhereClauseSyntax?
    )
        -> Swift::Bool
    {
        guard let clause else { return false }
        for requirement in clause.requirements {
            guard let conformance = requirement.requirement.as(ConformanceRequirementSyntax.self) else {
                continue
            }
            if memoryTypeMentionsPositiveCopyable(conformance.rightType) {
                return true
            }
        }
        return false
    }

    internal func memoryWhereClauseHasNoncopyable(
        _ clause: GenericWhereClauseSyntax?
    )
        -> Swift::Bool
    {
        guard let clause else { return false }
        for requirement in clause.requirements {
            guard let conformance = requirement.requirement.as(ConformanceRequirementSyntax.self) else {
                continue
            }
            if memoryTypeMentionsSuppressedCopyable(conformance.rightType) {
                return true
            }
        }
        return false
    }

    internal func memoryTypeMentionsSuppressedCopyable(_ type: TypeSyntax) -> Swift::Bool {
        if let suppressed = type.as(SuppressedTypeSyntax.self) {
            return memoryTypeMentionsPositiveCopyable(suppressed.type)
        }
        if let composition = type.as(CompositionTypeSyntax.self) {
            for element in composition.elements {
                if memoryTypeMentionsSuppressedCopyable(element.type) {
                    return true
                }
            }
        }
        return false
    }

    internal func memoryTypeMentionsPositiveCopyable(_ type: TypeSyntax) -> Swift::Bool {
        if let identifier = type.as(IdentifierTypeSyntax.self),
            identifier.name.text == "Copyable"
        {
            return true
        }
        if let member = type.as(MemberTypeSyntax.self),
            member.name.text == "Copyable",
            let base = member.baseType.as(IdentifierTypeSyntax.self),
            base.name.text == "Swift"
        {
            return true
        }
        if let composition = type.as(CompositionTypeSyntax.self) {
            for element in composition.elements {
                if memoryTypeMentionsPositiveCopyable(element.type) {
                    return true
                }
            }
        }
        return false
    }

    internal func memoryTypeIsStandard(_ type: TypeSyntax, named name: Swift::String) -> Bool {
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

    internal func memoryTriviaHasAdjacentComment(
        _ trivia: Trivia,
        matching isWanted: (Swift::String) -> Swift::Bool
    ) -> Swift::Bool {
        var endsLine = false
        for piece in Swift::Array(trivia).reversed() {
            switch piece {
            case .newlines(let count), .carriageReturns(let count), .carriageReturnLineFeeds(let count):
                if count > 1 || endsLine { return false }
                endsLine = true

            case .lineComment(let text):
                endsLine = false
                let trimmed = text.dropFirst(2)
                let body = trimmed.drop(while: { $0 == " " || $0 == "\t" })
                if isWanted(Swift::String(body)) {
                    return true
                }
                continue

            case .docLineComment, .docBlockComment, .blockComment:
                endsLine = false
                continue

            case .spaces, .tabs:
                continue

            default:
                continue
            }
        }
        return false
    }
#endif
