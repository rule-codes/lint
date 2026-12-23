public import Lint_Place

extension Lint.License.Header {

    @frozen public enum Recognition: Sendable, Equatable {
        case absent
        case complete(Lint.License.Header)
        case refused(Refusal)
    }
}

extension Lint.License.Header.Recognition: Swift.Hashable {}
