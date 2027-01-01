public import Lint_Place

extension Lint.Definition {
    public static var concurrency: [Self] {
        [
            .`detached task`,
            .`discarded task`,
            .`isolation assumption`,
            .`legacy lock`,
            .`lock value escape`,
            .`nonstandard lock`,
            .`retained self in task loop`,
            .`state split across await`,
            .`unchecked sendable without reason`,
            .`unconditional unchecked sendable`,
        ]
    }
}
