public import Lint_Place

extension Guidance.Rule<Lint.Place> {
    public static var `universal`: [Self] {
        [
            .`typed throws cannot use self error`,
            .`sending return conditional sendable state`,
            .`undeclared module import`,
            .`noncopyable error`,
            .`sendable struct with class member`,
            .`mock factory zero collision`,
            .`blocking call in async`,
            .`extension noncopyable constraint`,
            .`conflicting dependency url`,
            .`convention c representability`,
            .`borrowing self short circuit`,
            .`unchecked sendable categorization`,
            .`malformed suppression directive`,
            .`literal conformance shadows validating init`,
            .`enumerated with subscript`,
            .`unchecked sendable noncopyable`,
            .`redundant refinement`,
            .`comment`,
        ]
    }
}
