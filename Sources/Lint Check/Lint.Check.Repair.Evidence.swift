#if Check
    internal import JSON_Macros
    public import Lint_Place
    internal import Product_Macro

    extension Lint.Check.Repair {
        @Coded
        @Memberwise
        public struct Evidence: Hashable, Sendable {
            public let file: Swift.String
            public let rule: Lint.Check.Rule.ID
            public let disposition: Disposition
        }
    }

    extension Lint.Check.Repair.Evidence {
        public static func refusals(for findings: [Lint.Check.Finding]) -> [Self] {
            var keys: Swift::Set<Swift::String> = []
            var evidence: [Self] = []
            for finding in findings {
                guard case .unavailable(let reason) = finding.repair,
                    let file = finding.diagnostic.location.file.path?.string,
                    keys.insert(file + "\u{0}" + finding.rule.engine.token + "\u{0}" + finding.rule.token)
                        .inserted
                else { continue }
                evidence.append(.init(file: file, rule: finding.rule, disposition: .refused(reason)))
            }
            return evidence
        }
    }

    extension Lint.Check.Repair.Evidence {
        public typealias Edit = Lint.Rule.Repair.Edit<Swift.String, Swift.String>
    }
#endif
