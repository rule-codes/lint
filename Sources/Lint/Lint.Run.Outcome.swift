public import Cardinal
public import File_System
public import Lint_Place

extension Lint.Run {

    public struct Outcome: Sendable, Equatable {

        public let findings: [Lint.Finding]

        public let suppressed: [Lint.Finding]

        public let files: [File.Path]

        public let rules: [Lint.Rule.ID]

        public let observations: [Observation]

        public let repairs: [Repair.Proposal]

        public let controls: [Control.Evidence]

        @inlinable
        public init(
            findings: [Lint.Finding] = [],
            suppressed: [Lint.Finding] = [],
            files: [File.Path] = [],
            rules: [Lint.Rule.ID] = [],
            observations: [Observation] = [],
            repairs: [Repair.Proposal] = [],
            controls: [Control.Evidence] = []
        ) {
            self.findings = findings
            self.suppressed = suppressed
            self.files = files
            self.rules = rules
            self.observations = observations
            self.repairs = repairs
            self.controls = controls
        }
    }
}

extension Lint.Run.Outcome {
    @inlinable
    public var applicable: [Lint.Rule.ID] {
        let applicableRules = Set(observations.lazy.filter(\.applicability.isApplicable).map(\.rule))
        return rules.filter { applicableRules.contains($0) }
    }

    @inlinable
    public var summary: Lint.Run.Summary {
        Lint.Run.Summary(
            files: Cardinal(UInt(files.count)),
            rules: Cardinal(UInt(rules.count)),
            applicable: Cardinal(UInt(applicable.count)),
            observations: Cardinal(UInt(observations.count { $0.applicability.isApplicable })),
            measured: Cardinal(UInt(observations.count { $0.coverage == .measured })),
            unmeasured: Cardinal(
                UInt(
                    observations.count {
                        if case .unmeasured = $0.coverage { true } else { false }
                    }
                )
            ),
            findings: Cardinal(UInt(findings.count)),
            suppressed: Cardinal(UInt(suppressed.count)),
            repairs: Cardinal(UInt(repairs.count))
        )
    }

    public var violations: [Lint.Finding] {
        findings.filter { finding in
            switch finding.record.severity {
            case .error, .warning: true
            case .note, .remark: false
            }
        }
    }
}

extension Lint.Run.Outcome: Swift.Hashable {}
