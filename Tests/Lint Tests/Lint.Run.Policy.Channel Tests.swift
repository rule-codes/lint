import Environment
import Lint_Place
import Standard_Library_Extensions_Test_Support
import Testing

@testable import Lint

enum `Lint.Run.Policy.Channel Tests` {}

extension `Lint.Run.Policy.Channel Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.Run.Policy.Channel Tests`.Test {
    @Test(.hang)
    func `unset reads nil`() async {
        await #expect(processExitsWith: .success) {
            try Environment.write.unset(Lint.Run.Policy.Channel.variable)
            let policy = try Lint.Run.Policy.Channel.read()
            #expect(policy == nil)
        }
    }

    @Test(.hang, arguments: Lint.Run.Policy.allCases)
    func `vocabulary round trips`(policy: Lint.Run.Policy) async {
        await #expect(processExitsWith: .success) { [value = policy.rawValue as Swift.String] in
            try Environment.write(Lint.Run.Policy.Channel.variable, to: value)
            let decoded = try Lint.Run.Policy.Channel.read()
            #expect(decoded?.rawValue == value)
        }
    }

    @Test(.hang)
    func `invalid value throws`() async {
        await #expect(processExitsWith: .success) {
            try Environment.write(Lint.Run.Policy.Channel.variable, to: "warnings-as-errors")
            #expect(throws: Lint.Run.Policy.Channel.Error.invalid(value: "warnings-as-errors")) {
                try Lint.Run.Policy.Channel.read()
            }
        }
    }
}
