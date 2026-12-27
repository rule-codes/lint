import File_System
import JSON
import Lint
import Lint_Place
import Path
import Testing

@Suite struct `Lint.Manifest.Coder Tests` {

    @Test
    func `a manifest survives its JSON`() throws {
        let manifest = Lint.Manifest(enabled: ["one"], disabled: ["two"], excluded: ["Generated"])
        var bytes: [Swift.UInt8] = []
        try Lint.Manifest.coder.serialize(manifest, into: &bytes)
        #expect(try Lint.Manifest.coder.parse(Swift.String(decoding: bytes, as: UTF8.self)) == manifest)
    }

    @Test
    func `the shape of a manifest is three lists of text`() {
        guard case .object(let members) = Lint.Manifest.coder.shape else {
            Issue.record("expected an object")
            return
        }
        #expect(members.map(\.key) == ["enabled", "disabled", "excluded"])
        #expect(members.allSatisfy { $0.shape == .array(.string) })
    }

    @Test
    func `an excluded text that is no path is refused`() {
        #expect(throws: JSON.Error.typeMismatch(expected: "File.Path string", got: "invalid path: ")) {
            try Lint.Manifest.coder.parse(#"{"enabled":[],"disabled":[],"excluded":[""]}"#)
        }
    }
}
