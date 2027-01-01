internal import Guidance
internal import Rule

extension Rule::Rule.Basis {
    init(_ basis: Guidance.Rule<Lint.Place>.Basis) {
        self =
            switch basis {
            case .judgement(let citation): .judgement(citation)
            case .test(let name): .test(name)
            case .link(let address): .link(address)
            case .unstated: .unstated
            }
    }
}
