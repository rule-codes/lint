public import Cardinal
public import Lint_Place

extension Lint.Run {

    public struct Summary: Sendable, Equatable {

        public let files: Cardinal

        public let rules: Cardinal

        public let applicable: Cardinal

        public let observations: Cardinal

        public let measured: Cardinal

        public let unmeasured: Cardinal

        public let findings: Cardinal

        public let suppressed: Cardinal

        public let repairs: Cardinal

        @inlinable
        public init(
            files: Cardinal,
            rules: Cardinal,
            applicable: Cardinal,
            observations: Cardinal,
            measured: Cardinal,
            unmeasured: Cardinal,
            findings: Cardinal,
            suppressed: Cardinal,
            repairs: Cardinal
        ) {
            self.files = files
            self.rules = rules
            self.applicable = applicable
            self.observations = observations
            self.measured = measured
            self.unmeasured = unmeasured
            self.findings = findings
            self.suppressed = suppressed
            self.repairs = repairs
        }
    }
}

extension Lint.Run.Summary: Swift.Hashable {}
