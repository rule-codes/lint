import Environment
import Lint_Place
import Standard_Library_Extensions_Test_Support
import Testing

@testable import Lint

enum `Lint.Rule.Bundle.Baked.Channel Tests` {}

extension `Lint.Rule.Bundle.Baked.Channel Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.Rule.Bundle.Baked.Channel Tests`.Test {
    @Test(.hang)
    func `unset reads nil`() async {
        await #expect(processExitsWith: .success) {
            try Environment.write.unset(Lint.Rule.Bundle.Baked.Channel.variable)
            let bundle = try Lint.Rule.Bundle.Baked.Channel.read()
            #expect(bundle == nil)
        }
    }

    @Test(.hang, arguments: ["alpha", "beta", "universal"])
    func `any name round trips`(name: Swift.String) async {
        await #expect(processExitsWith: .success) { [name] in
            try Environment.write(Lint.Rule.Bundle.Baked.Channel.variable, to: name)
            let decoded = try Lint.Rule.Bundle.Baked.Channel.read()
            #expect(decoded?.token == name)
        }
    }

    #if !os(Windows)
        @Test(.hang)
        func `empty value throws`() async {
            await #expect(processExitsWith: .success) {
                try Environment.write(Lint.Rule.Bundle.Baked.Channel.variable, to: "")
                #expect(throws: Lint.Rule.Bundle.Baked.Channel.Error.invalid(value: "")) {
                    try Lint.Rule.Bundle.Baked.Channel.read()
                }
            }
        }
    #endif
}
