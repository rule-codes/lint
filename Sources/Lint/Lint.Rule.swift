public import Lint_Place

extension Lint {

    public struct Rule: Sendable {

        public let id: Lint.Rule.ID

        public let severity: Severity

        public let suppression: Suppression

        public let definition: Lint.Definition?

        public let controls: [Control]

        public let observe: @Sendable (borrowing Lint.Source.Parsed, Diagnostic.Severity) -> Observation

        public let repair: @Sendable (borrowing Lint.Source.Parsed) -> Repair.Proposal

        @inlinable
        public init(
            id: Lint.Rule.ID,
            default severity: Diagnostic.Severity,
            suppression: Lint.Rule.Suppression = .none,
            definition: Lint.Definition? = nil,
            controls: [Lint.Rule.Control] = [],
            observe:
                @escaping @Sendable (borrowing Lint.Source.Parsed, Diagnostic.Severity) ->
                Observation,
            repair:
                @escaping @Sendable (borrowing Lint.Source.Parsed) -> Repair.Proposal = {
                    _ in .refused(.repairUnavailable)
                }
        ) {
            self.id = id
            self.severity = Severity(default: severity)
            self.suppression = suppression
            self.definition = definition
            self.controls = controls
            self.observe = observe
            self.repair = repair
        }
    }
}

extension Lint.Rule {
    @inlinable
    public static func measured(
        _ findings:
            @escaping @Sendable (borrowing Lint.Source.Parsed, Diagnostic.Severity) ->
            [Diagnostic.Record]
    ) -> @Sendable (borrowing Lint.Source.Parsed, Diagnostic.Severity) -> Observation {
        { source, severity in
            Observation(findings: findings(source, severity), coverage: .measured)
        }
    }
}

extension Lint.Rule {

    @inlinable
    public func filtered(toPaths filter: Lint.Filter) -> Lint.Rule {
        Lint.Rule(
            id: self.id,
            default: self.severity.default,
            suppression: self.suppression,
            definition: self.definition,
            controls: self.controls,
            observe: { (source: borrowing Lint.Source.Parsed, severity) in
                guard filter.matches(sourcePath: source.path) else {
                    return Lint.Rule.Observation(
                        findings: [],
                        coverage: .measured,
                        applicability: .inapplicable
                    )
                }
                return self.observe(source, severity)
            },
            repair: { (source: borrowing Lint.Source.Parsed) in
                guard filter.matches(sourcePath: source.path) else { return .unchanged }
                return self.repair(source)
            }
        )
    }

    @inlinable
    public func with(default severity: Diagnostic.Severity) -> Lint.Rule {
        Lint.Rule(
            id: self.id,
            default: severity,
            suppression: self.suppression,
            definition: self.definition,
            controls: self.controls,
            observe: self.observe,
            repair: self.repair
        )
    }

    @inlinable
    public func pinned(to severity: Diagnostic.Severity) -> Lint.Rule {
        Lint.Rule(
            id: self.id,
            default: severity,
            suppression: self.suppression,
            definition: self.definition,
            controls: self.controls,
            observe: { (source: borrowing Lint.Source.Parsed, _) in
                self.observe(source, severity)
            },
            repair: self.repair
        )
    }

    @inlinable
    public static func combining(
        id: Lint.Rule.ID,
        default severity: Diagnostic.Severity,
        suppression: Lint.Rule.Suppression = .none,
        controls: [Lint.Rule.Control] = [],
        _ rules: [Lint.Rule]
    ) -> Lint.Rule {
        Lint.Rule(
            id: id,
            default: severity,
            suppression: suppression,
            controls: controls,
            observe: { (source: borrowing Lint.Source.Parsed, severity) in
                var out: [Diagnostic.Record] = []
                var applicable = false
                for rule in rules {
                    let observation = rule.observe(source, severity)
                    applicable = applicable || observation.applicability.isApplicable
                    out.append(contentsOf: observation.findings)
                    if case .unmeasured(let reason) = observation.coverage {
                        return Lint.Rule.Observation(
                            findings: out,
                            coverage: .unmeasured(reason),
                            applicability: applicable ? .applicable : .inapplicable
                        )
                    }
                }
                return Lint.Rule.Observation(
                    findings: out,
                    coverage: .measured,
                    applicability: applicable ? .applicable : .inapplicable
                )
            },
            repair: { (source: borrowing Lint.Source.Parsed) in
                var edits: [Lint.Rule.Repair.Edit<Path::Path, Swift::String>] = []
                var touched: Swift::Set<Path::Path> = []
                for rule in rules {
                    switch rule.repair(source) {
                    case .unchanged:
                        continue

                    case .refused(let reason):
                        return .refused(reason)

                    case .edits(let childEdits):
                        let paths = Swift::Set(childEdits.flatMap(\.paths))
                        if let shared = paths.intersection(touched).lazy.map(\.portable).min() {
                            return .refused(.ambiguousRepair(shared))
                        }
                        touched.formUnion(paths)
                        edits.append(contentsOf: childEdits)
                    }
                }
                return edits.isEmpty ? .unchanged : .edits(edits)
            }
        )
    }
}

extension Lint.Rule {

    public typealias ID = Tagged<Lint.Rule, Swift::String>
}

extension Lint.Rule {
    public init(
        _ definition: Lint.Definition,
        default severity: Diagnostic.Severity = .warning,
        suppression: Suppression = .none,
        repair: @escaping @Sendable (borrowing Lint.Source.Parsed) -> Repair.Proposal = { _ in .refused(.repairUnavailable) },
        sites: @escaping @Sendable (borrowing Lint.Source.Parsed) -> [Site]?
    ) {
        self.init(
            definition,
            default: severity,
            suppression: suppression,
            repair: repair,
            observe: { source, severity in
                guard let sites = sites(source) else {
                    return Observation(findings: [], coverage: .measured, applicability: .inapplicable)
                }
                var findings: [Diagnostic.Record] = []
                for site in sites {
                    findings.append(
                        source.record(
                            at: site.position,
                            severity: site.severity ?? severity,
                            identifier: definition.rule.id,
                            message: site.named.map { definition.rule.message(case: $0, site.values) }
                                ?? definition.rule.message(site.found, here: site.here, fix: site.fix)
                        )
                    )
                }
                return Observation(findings: findings, coverage: .measured)
            }
        )
    }

    public init(
        _ definition: Lint.Definition,
        default severity: Diagnostic.Severity = .warning,
        suppression: Suppression = .none,
        repair: @escaping @Sendable (borrowing Lint.Source.Parsed) -> Repair.Proposal = { _ in .refused(.repairUnavailable) },
        observe: @escaping @Sendable (borrowing Lint.Source.Parsed, Diagnostic.Severity) -> Observation
    ) {
        switch definition.rule.check {
        case .detector, .none:
            self.init(
                id: ID(definition.rule.id),
                default: severity,
                suppression: suppression,
                definition: definition,
                controls: definition.examples.filter { !$0.place.surroundings.onDisk }.map { Control($0, of: definition.rule.id) },
                observe: { source, severity in
                    guard definition.applies(source.place) else {
                        return Observation(findings: [], coverage: .measured, applicability: .inapplicable)
                    }
                    return observe(source, severity)
                },
                repair: repair
            )

        case .wanted:
            self.init(
                id: ID(definition.rule.id),
                default: severity,
                suppression: suppression,
                definition: definition,
                observe: { _, _ in Observation(findings: [], coverage: .measured, applicability: .inapplicable) }
            )
        }
    }

    internal var isWanted: Swift::Bool {
        switch definition?.rule.check {
        case .wanted?: true
        case .detector?, .none?, nil: false
        }
    }
}

extension Lint.Rule {
    public func located(in repository: Lint.Place.Repository) -> Lint.Rule {
        Lint.Rule(
            id: self.id,
            default: self.severity.default,
            suppression: self.suppression,
            definition: self.definition,
            controls: self.controls,
            observe: { source, severity in self.observe(source.located(in: repository), severity) },
            repair: { source in self.repair(source.located(in: repository)) }
        )
    }
}

extension Lint.Rule {
    @available(*, deprecated, renamed: "Lint.Rule.init(_:default:suppression:repair:sites:)")
    public init(
        _ definition: Guidance.Rule<Lint.Place>,
        default severity: Diagnostic.Severity = .warning,
        suppression: Suppression = .none,
        repair: @escaping @Sendable (borrowing Lint.Source.Parsed) -> Repair.Proposal = { _ in .refused(.repairUnavailable) },
        sites: @escaping @Sendable (borrowing Lint.Source.Parsed) -> [Site]?
    ) {
        self.init(Lint.Definition(definition), default: severity, suppression: suppression, repair: repair, sites: sites)
    }

    @available(*, deprecated, renamed: "Lint.Rule.init(_:default:suppression:repair:observe:)")
    public init(
        _ definition: Guidance.Rule<Lint.Place>,
        default severity: Diagnostic.Severity = .warning,
        suppression: Suppression = .none,
        repair: @escaping @Sendable (borrowing Lint.Source.Parsed) -> Repair.Proposal = { _ in .refused(.repairUnavailable) },
        observe: @escaping @Sendable (borrowing Lint.Source.Parsed, Diagnostic.Severity) -> Observation
    ) {
        self.init(Lint.Definition(definition), default: severity, suppression: suppression, repair: repair, observe: observe)
    }
}
