public import Lint_Place

extension Lint.Rule.Repair {

    public enum Proposal: Sendable, Equatable {
        case unchanged
        case edits([Edit<Path::Path, Swift::String>])
        case refused(Lint.Rule.Reason)
    }
}

extension Lint.Rule.Repair.Proposal: Swift.Hashable {}
