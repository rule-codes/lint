public import Lint_Place

extension Lint.Rule {

    @frozen public struct Outcome: Sendable, Equatable {
        public let control: Swift::String
        public let expected: Tally
        public let actual: Tally

        @inlinable
        public init(control: Swift::String, expected: Tally, actual: Tally) {
            self.control = control
            self.expected = expected
            self.actual = actual
        }
    }
}

extension Lint.Rule.Outcome {

    public var holds: Swift::Bool {
        expected == actual
    }
}

extension Lint.Rule.Outcome: CustomStringConvertible {

    public var description: Swift::String {
        var result: Swift::String = ""
        result.reserveCapacity(control.utf8.count + 96)
        result += control
        result += ": expected "
        expected.append(to: &result)
        result += ", got "
        actual.append(to: &result)
        return result
    }
}

extension Lint.Rule.Outcome: Swift.Hashable {}
