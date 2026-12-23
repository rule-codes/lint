extension Lint.Place {
    public enum License: Hashable, Sendable {
        case unread
        case absent
        case text(Swift::String)
    }
}
