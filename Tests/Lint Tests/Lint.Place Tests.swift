import Lint_Place
import Standard_Library_Extensions_Test_Support
import Testing

@Suite struct `Lint.Place Tests` {

    @Test
    func `a literal is the path of the place`() {
        let place: Lint.Place = "Sources/A/A.swift"
        #expect(place.path == "Sources/A/A.swift")
    }

    @Test(.hang)
    func `an empty literal is no place`() async {
        await #expect(processExitsWith: .failure) {
            _ = Lint.Place(stringLiteral: "")
        }
    }
}

extension `Lint.Place Tests` {
    @Test
    func `a path condition holds for a place whose path has the word`() {
        let condition = Guidance.Condition<Lint.Place>.path(containing: "Migration")
        #expect(condition("Sources/Store/Store.Migration.swift"))
        #expect(!condition("Sources/Store/Store.swift"))
    }
}
