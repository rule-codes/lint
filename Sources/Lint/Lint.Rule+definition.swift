extension Lint.Rule {
    public init(
        _ definition: Guidance.Rule<Lint.Place>,
        default severity: Diagnostic.Severity = .warning,
        sites: @escaping @Sendable (borrowing Lint.Source.Parsed) -> [Site]?
    ) {
        self.init(
            id: ID(definition.id),
            default: severity,
            definition: definition,
            controls: definition.examples.map { Control($0, of: definition.id) },
            observe: { source, severity in
                guard definition.applies(source.place), let sites = sites(source) else {
                    return Observation(findings: [], coverage: .measured, applicability: .inapplicable)
                }
                var findings: [Diagnostic.Record] = []
                for site in sites {
                    findings.append(
                        source.record(
                            at: site.position,
                            severity: severity,
                            identifier: definition.id,
                            message: definition.message(site.found, fix: site.fix)
                        )
                    )
                }
                return Observation(findings: findings, coverage: .measured)
            }
        )
    }
}
