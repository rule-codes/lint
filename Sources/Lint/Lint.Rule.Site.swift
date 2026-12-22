public import SwiftSyntax

extension Lint.Rule {
    public struct Site: Hashable, Sendable {
        public let position: AbsolutePosition
        public let found: Swift::String?
        public let fix: Swift::String?

        public init(_ node: some SyntaxProtocol, found: Swift::String? = nil, fix: Swift::String? = nil) {
            self.position = node.positionAfterSkippingLeadingTrivia
            self.found = found
            self.fix = fix
        }
    }
}
