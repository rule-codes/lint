public import Lint_Place

extension Lint.Definition {
    public static var memory: [Self] {
        [
            .`unchecked sendable revalidation anchor`,
            .`unsafe assignment granularity`,
            .`nonisolated unsafe without invariant`,
            .`pointer advanced by`,
            .`unsafe storage visibility`,
            .`unsafe pointer in public signature`,
            .`unmarked secret`,
        ]
    }
}
