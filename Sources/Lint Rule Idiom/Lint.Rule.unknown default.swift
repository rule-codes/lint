#if Rule
    public import Lint
    public import Lint_Place
    internal import Lint_Rule_Scope
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `unknown default` = Lint.Rule(.`unknown default`) { source in
            let caseNames = Swift::Set(Lint.Syntax.collect(EnumCaseElementSyntax.self, in: source.tree).map(\.name.text))
            return Lint.Syntax.collect(SwitchCaseListSyntax.self, in: source.tree)
                .filter { idiomSwitchesOverLocalEnum($0, caseNames: caseNames) }
                .flatMap { cases in cases.compactMap { $0.as(SwitchCaseSyntax.self) } }
                .filter { idiomIsDefaultLikeLabel($0.label) }
                .compactMap(\.attribute)
                .filter { $0.attributeName.trimmedDescription == "unknown" }
                .map { Lint.Rule.Site($0) }
        }
    }

    private func idiomIsDefaultLikeLabel(_ label: SwitchCaseSyntax.Label) -> Swift::Bool {
        switch label {
        case .default: true
        case .case(let label): label.caseItems.allSatisfy { idiomIsWildcard($0.pattern) }
        }
    }

    private func idiomIsWildcard(_ pattern: PatternSyntax) -> Swift::Bool {
        pattern.as(ExpressionPatternSyntax.self)?.expression.is(DiscardAssignmentExprSyntax.self) == true
    }

    private func idiomSwitchesOverLocalEnum(_ cases: SwitchCaseListSyntax, caseNames: Swift::Set<Swift::String>) -> Swift::Bool {
        var named: [Swift::String] = []
        for element in cases {
            guard case .switchCase(let switchCase) = element,
                case .case(let label) = switchCase.label
            else { continue }
            for item in label.caseItems {
                for token in item.pattern.tokens(viewMode: .sourceAccurate) {
                    if token.tokenKind == .period, let next = token.nextToken(viewMode: .sourceAccurate),
                        case .identifier(let name) = next.tokenKind
                    {
                        named.append(name)
                    }
                }
            }
        }
        return !named.isEmpty && named.allSatisfy(caseNames.contains)
    }
#endif
