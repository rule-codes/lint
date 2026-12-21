public import Cardinal

extension Lint.Rule.Outcome {

    @frozen public struct Tally: Sendable, Equatable {
        public let count: Cardinal
        public let applicability: Lint.Rule.Observation.Applicability

        @inlinable
        public init(count: Cardinal, applicability: Lint.Rule.Observation.Applicability) {
            self.count = count
            self.applicability = applicability
        }
    }
}

extension Lint.Rule.Outcome.Tally: CustomStringConvertible {

    public var description: Swift::String {
        "\(count) (\(applicability))"
    }
}
