public import Cardinal

extension Lint.Definition.Example {
    public enum Outcome: Hashable, Sendable {
        case breach(Cardinal)
        case passes
        case outside
        case missed(why: Swift::String)
    }
}
