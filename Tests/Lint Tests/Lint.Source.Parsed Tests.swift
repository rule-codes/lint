import Lint_Place
import Testing

@testable import Lint

@Suite struct `Lint.Source.Parsed Tests` {

    @Test(
        arguments: [
            (0, 1, .internal), (1, 0, .internal), (1, 1, .internal), (2, 1, .public), (2, 18, .public), (2, 21, .private), (2, 39, .private),
            (2, 40, .internal), (3, 1, .internal), (4, 1, .internal), (.max, 1, .internal),
        ] as [(UInt, UInt, Lint.Visibility)]
    )
    func `a location has the visibility of the declaration that stands there, and is internal beside the code`(
        line: UInt,
        column: UInt,
        visibility: Lint.Visibility
    ) {
        let source = Lint.Source.Parsed.fixture("\npublic func a() {}; private func b() {}\n")
        let location = Source.Location(
            fileID: "Test.swift",
            filePath: nil,
            line: Text.Line.Number(line),
            column: Text.Line.Column(_unchecked: Cardinal(column))
        )
        #expect(source.visibility(at: location) == visibility)
    }

    @Test
    func `the first and the last line of a source have their declaration's visibility`() {
        let source = Lint.Source.Parsed.fixture("public func a() {}\npublic func b() {}")
        for line: Text.Line.Number in [1, 2] {
            #expect(source.visibility(at: Source.Location(fileID: "Test.swift", filePath: nil, line: line, column: 1)) == .public)
        }
    }

    @Test
    func `a source keeps the repository it knows, and takes one where it knows none`() {
        let first = Lint.Place.Repository("first", kind: "atom")
        let second = Lint.Place.Repository("second", kind: "atom")
        let source = Lint.Source.Parsed.fixture("let a = 1").located(in: first)
        #expect(source.place.repository == first)
        #expect(source.located(in: second).place.repository == first)
    }
}
