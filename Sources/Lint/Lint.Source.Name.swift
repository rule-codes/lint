public import Lint_Place

extension Lint.Source {

    public struct Name: Sendable, Hashable {

        public let text: Swift::String

        @inlinable
        public init(_ text: Swift::String) {
            self.text = text
        }
    }
}

extension Lint.Source.Name: ExpressibleByStringLiteral {

    @inlinable
    public init(stringLiteral value: Swift::String) {
        self.text = value
    }
}

extension Lint.Source.Name: CustomStringConvertible {

    @inlinable
    public var description: Swift::String {
        text
    }
}
