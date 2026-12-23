public import Lint_Place
public import SwiftSyntax

extension Lint.Rule {
    public struct Site: Hashable, Sendable {
        public let position: AbsolutePosition
        public let found: Swift::String?
        public let here: Swift::String?
        public let fix: Swift::String?
        public let named: Swift::String?
        public let values: [Swift::String: Swift::String]
        public let severity: Diagnostic.Severity?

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
            self.named = nil
            self.values = [:]
            self.severity = nil
        }

        public init(
            _ node: some SyntaxProtocol,
            case name: Swift::String,
            _ values: [Swift::String: Swift::String] = [:],
            severity: Diagnostic.Severity? = nil
        ) {
            self.init(at: node.positionAfterSkippingLeadingTrivia, case: name, values, severity: severity)
        }

        public init(
            at position: AbsolutePosition,
            case name: Swift::String,
            _ values: [Swift::String: Swift::String] = [:],
            severity: Diagnostic.Severity? = nil
        ) {
            self.position = position
            self.found = nil
            self.here = nil
            self.fix = nil
            self.named = name
            self.values = values
            self.severity = severity
        }
    }
}
