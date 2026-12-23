public import Cardinal
public import Lint_Place

extension Lint.Rule.Outcome {

    @frozen public struct Tally: Sendable, Equatable {
        public let count: Cardinal
        public let applicability: Lint.Rule.Observation.Applicability

        @inlinable
        public init(count: Cardinal, applicability: Lint.Rule.Observation.Applicability) {
            self.count = count
            self.applicability = applicability
        }

        @inlinable
        public init(findings: Swift::Int, applicability: Lint.Rule.Observation.Applicability) {
            self.init(count: Cardinal(UInt(findings)), applicability: applicability)
        }
    }
}

extension Lint.Rule.Outcome.Tally: CustomStringConvertible {

    public var description: Swift::String {
        var result: Swift::String = ""
        append(to: &result)
        return result
    }

    internal func append(to result: inout Swift::String) {
        result += count.description
        result += applicability == .applicable ? " (applicable)" : " (inapplicable)"
    }
}

extension Lint.Rule.Outcome.Tally: Swift.Hashable {}
