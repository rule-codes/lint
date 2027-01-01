internal import Guidance
internal import Rule

extension Rule::Rule.Check {
    init(_ check: Guidance.Rule<Lint.Place>.Check) {
        self =
            switch check {
            case .detector(let sees, .cheap): .detector(sees: sees, repair: .cheap)
            case .detector(let sees, .expensive(let why)): .detector(sees: sees, repair: .expensive(why: why))
            case .none(let why): .none(why: why)
            case .wanted(let issue): .wanted(issue: issue)
            }
    }
}
