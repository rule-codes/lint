#if Rule
    public import Lint
    public import Lint_Place
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `lifecycle order` = Lint.Rule(.`lifecycle order`) { source in
            closureParameterSites(in: source.tree, positions: closureLifecycleOrderPositions)
        }
    }

    internal let setupTierLabels: Swift::Set<Swift::String> = [
        "setup",
        "prepare",
        "onStart",
        "before",
        "configure",
        "arrange",
    ]

    internal let completionTierLabels: Swift::Set<Swift::String> = [
        "completion",
        "onError",
        "onComplete",
        "onCompletion",
        "onFinish",
        "finalize",
        "finally",
        "cleanup",
        "teardown",
        "close",
        "dispose",
    ]

    internal let bodyTierLabels: Swift::Set<Swift::String> = [
        "body",
        "perform",
        "operation",
        "work",
        "action",
        "transform",
    ]

    private func closureLifecycleOrderPositions(_ parameters: FunctionParameterListSyntax) -> [AbsolutePosition] {
        var positions: [AbsolutePosition] = []
        var pending: [Tier: [AbsolutePosition]] = [:]
        for parameter in parameters {
            guard isClosureType(parameter.type), let current = tier(of: parameter) else { continue }
            for later in Tier.allCases.drop(while: { $0 != current }).dropFirst() {
                positions += pending.removeValue(forKey: later) ?? []
            }
            pending[current, default: []].append(
                parameter.firstName.positionAfterSkippingLeadingTrivia
            )
        }
        return positions
    }
#endif
