public import Lint_Place

extension Lint.Rule {

    public struct Severity: Sendable {

        public let `default`: Diagnostic.Severity

        @inlinable
        public init(default severity: Diagnostic.Severity) {
            self.default = severity
        }
    }
}

extension Lint.Rule.Severity: Swift.Equatable {}
extension Lint.Rule.Severity: Swift.Hashable {}
