public import SwiftSyntax

extension Lint.Rule {
    public struct Site: Hashable, Sendable {
        public let position: AbsolutePosition
        public let found: Swift::String?
        public let here: Swift::String?
        public let fix: Swift::String?

        public init(
            _ node: some SyntaxProtocol,
            found: Swift::String? = nil,
            here: Swift::String? = nil,
            fix: Swift::String? = nil
        ) {
            self.init(at: node.positionAfterSkippingLeadingTrivia, found: found, here: here, fix: fix)
        }

        public init(
            at position: AbsolutePosition,
            found: Swift::String? = nil,
            here: Swift::String? = nil,
            fix: Swift::String? = nil
        ) {
            self.position = position
            self.found = found
            self.here = here
            self.fix = fix
        }
    }
}
