import File_System
import Lint_Place
import Standard_Library_Extensions_Test_Support
import Testing

@testable import Lint

enum `Lint.File.Single.Channel Tests` {}

extension `Lint.File.Single.Channel Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.File.Single.Channel Tests`.Test {
    private static func freshRoot(key: Swift.String) -> File.Path? {
        do throws(File.Path.Error) {
            return try File.Path.Temporary.unique(prefix: "lint-channel-root-", key: key, suffix: "")
        } catch {
            Issue.record("temporary root unavailable: \(error)")
            return nil
        }
    }

    private static func writeFixture(key: Swift.String, content: Swift.String) -> File.Path? {
        let path: File.Path
        do throws(File.Path.Error) {
            path = try File.Path.Temporary.unique(
                prefix: "lint-channel-file-",
                key: key,
                suffix: ".json"
            )
        } catch {
            Issue.record("temporary fixture path unavailable: \(error)")
            return nil
        }
        do throws(File.System.Write.Atomic.Error) {
            try File(path).write.atomic(content)
        } catch {
            Issue.record("fixture write failed: \(error)")
            return nil
        }
        return path
    }

    @Test
    func `An UNSET channel variable reads as nil (no overlay)`() throws(Lint.File.Single.Channel
        .Error)
    {

        let channel = Lint.File.Single.Channel(
            variable: "SWIFT_LINTER_TEST_DEFINITELY_UNSET_8F3A2B",
            basename: "test-manifest"
        )
        let manifest = try channel.read()
        #expect(manifest == nil)
    }

    @Test
    func `A SET-but-missing manifest HARD-ERRORS, never silently widens`() {

        let channel = Lint.File.Single.Channel.selection
        do throws(Lint.File.Single.Channel.Error) {
            _ = try channel.resolve(raw: "/nonexistent/swift-linter-test/selection-manifest.json")
            Issue.record(
                "resolve(raw:) must throw for a set-but-missing manifest, not return a value"
            )
        } catch {
            switch error {
            case .unreadable:
                break

            default:
                Issue.record("expected .unreadable, got \(error)")
            }
        }
    }

    @Test
    func `A SET-but-malformed manifest HARD-ERRORS as unparseable`() {
        guard let path = Self.writeFixture(key: "malformed", content: "this is not valid json {{{") else { return }
        defer { File.Path.Temporary.remove(path) }
        let channel = Lint.File.Single.Channel.parent
        do throws(Lint.File.Single.Channel.Error) {
            _ = try channel.resolve(raw: path.string)
            Issue.record("resolve(raw:) must throw for a malformed manifest")
        } catch {
            switch error {
            case .unparseable:
                break

            default:
                Issue.record("expected .unparseable, got \(error)")
            }
        }
    }

    @Test
    func `Write then resolve round-trips the manifest`() throws(Lint.File.Single.Channel.Error) {
        guard let root = Self.freshRoot(key: "roundtrip") else { return }
        defer { File.Path.Temporary.remove(root) }
        let manifest = Lint.Manifest(disabled: ["raw value access", "int public parameter"])
        let written = try Lint.File.Single.Channel.selection.write(
            manifest,
            consumerPackageRoot: root,
            nonce: "abc123"
        )
        let read = try Lint.File.Single.Channel.selection.resolve(raw: written.string)
        #expect(read == manifest)
    }

    @Test
    func `A manifest file in the channel's JSON reads as its rules and paths`() throws(Lint.File.Single.Channel.Error) {
        let content = #"{"enabled":["raw value access"],"disabled":["int public parameter"],"excluded":["/tmp/skipped"]}"#
        guard let path = Self.writeFixture(key: "fixture-text", content: content) else { return }
        defer { File.Path.Temporary.remove(path) }
        let read = try Lint.File.Single.Channel.parent.resolve(raw: path.string)
        #expect(
            read
                == Lint.Manifest(
                    enabled: ["raw value access"],
                    disabled: ["int public parameter"],
                    excluded: [File.Path("/tmp/skipped")]
                )
        )
    }

    @Test
    func `A manifest is written as the channel's JSON`() throws {
        guard let root = Self.freshRoot(key: "fixture-write") else { return }
        defer { File.Path.Temporary.remove(root) }
        let manifest = Lint.Manifest(
            enabled: ["raw value access"],
            disabled: ["int public parameter"],
            excluded: [File.Path("/tmp/skipped")]
        )
        let written = try Lint.File.Single.Channel.selection.write(
            manifest,
            consumerPackageRoot: root,
            nonce: "fixture"
        )
        let text = try Lint.File.Single.contents(of: written)
        #expect(
            text
                == #"{"enabled":["raw value access"],"disabled":["int public parameter"],"excluded":["/tmp/skipped"]}"#
        )
    }

    @Test
    func `The nonce makes the temp-file name unique per run`() throws(Path::Path.Error) {
        let root = File.Path("/tmp/swift-linter-nonce-test")
        let fixed = try Lint.File.Single.Channel.selection.path(
            consumerPackageRoot: root,
            nonce: ""
        )
        let unique = try Lint.File.Single.Channel.selection.path(
            consumerPackageRoot: root,
            nonce: "deadbeef"
        )
        #expect(fixed.string.hasSuffix("selection-manifest.json"))
        #expect(unique.string.hasSuffix("selection-manifest-deadbeef.json"))
        #expect(fixed != unique)
    }
}

extension `Lint.File.Single.Channel Tests`.Test.Unit {
    @Test
    func `A run's own nonce-named manifest is discarded at the end of the run`()
        throws(Lint.File.Single.Channel.Error)
    {
        let root: File.Path
        do throws(File.Path.Error) {
            root = try File.Path.Temporary.unique(
                prefix: "lint-channel-root-",
                key: "discard",
                suffix: ""
            )
        } catch {
            Issue.record("temporary root unavailable: \(error)")
            return
        }
        defer { File.Path.Temporary.remove(root) }
        let written = try Lint.File.Single.Channel.selection.write(
            Lint.Manifest(disabled: ["raw value access"]),
            consumerPackageRoot: root,
            nonce: "run-1"
        )
        #expect(File(written).stat.exists)
        Lint.File.Single.Channel.discard(written, nonce: "run-1")
        #expect(!File(written).stat.exists)
    }
}

extension `Lint.File.Single.Channel Tests`.Test.`Edge Case` {
    @Test
    func `The shared un-nonced manifest is kept`() throws(Lint.File.Single.Channel.Error) {
        let root: File.Path
        do throws(File.Path.Error) {
            root = try File.Path.Temporary.unique(
                prefix: "lint-channel-root-",
                key: "keep-shared",
                suffix: ""
            )
        } catch {
            Issue.record("temporary root unavailable: \(error)")
            return
        }
        defer { File.Path.Temporary.remove(root) }
        let written = try Lint.File.Single.Channel.selection.write(
            Lint.Manifest(disabled: ["raw value access"]),
            consumerPackageRoot: root,
            nonce: ""
        )
        Lint.File.Single.Channel.discard(written, nonce: "")
        #expect(File(written).stat.exists)
    }
}

extension `Lint.File.Single.Channel Tests`.Test.`Edge Case` {
    private static func refused(root: File.Path, nonce: Swift.String) -> Swift.String? {
        do throws(Lint.File.Single.Channel.Error) {
            _ = try Lint.File.Single.Channel.selection.write(Lint.Manifest(), consumerPackageRoot: root, nonce: nonce)
            return nil
        } catch {
            guard case .writeFailed("SWIFT_LINTER_SELECTION_MANIFEST", let description) = error else { return nil }
            return description
        }
    }

    @Test
    func `A manifest that cannot be written is refused with the step that failed`() throws {
        let root = try File.Path.Temporary.unique(prefix: "lint-channel-root-", key: "blocked", suffix: "")
        defer { File.Path.Temporary.remove(root) }
        let state = Lint.File.Single.State.directory(consumerPackageRoot: root)
        #expect(Self.refused(root: root, nonce: "a\0b")?.hasPrefix("compose manifest path") == true)
        let target = state / "selection-manifest-taken.json"
        try File.Directory(target / "inner").create.recursive()
        #expect(Self.refused(root: root, nonce: "taken")?.hasPrefix("write \(target.string)") == true)
        File.Path.Temporary.remove(state)
        try File(state).write.atomic("a file, not a folder")
        #expect(Self.refused(root: root, nonce: "run")?.hasPrefix("create state directory") == true)
    }

    @Test(.hang)
    func `Discarding never fails, whatever stands at the path`() throws {
        let root = try File.Path.Temporary.unique(prefix: "lint-channel-root-", key: "discard-folder", suffix: "")
        defer { File.Path.Temporary.remove(root) }
        try File.Directory(root / "folder" / "inner").create.recursive()
        Lint.File.Single.Channel.discard(root / "folder", nonce: "run")
        #expect(File.System.Stat.isDirectory(at: root / "folder" / "inner"))
        Lint.File.Single.Channel.discard(nil, nonce: "run")
    }

    @Test
    func `A variable that holds no path is refused as one`() {
        #expect {
            try Lint.File.Single.Channel.parent.resolve(raw: "")
        } throws: { error in
            guard case Lint.File.Single.Channel.Error.invalidPath("SWIFT_LINTER_PARENT_MANIFEST", "", _) = error else { return false }
            return true
        }
    }
}
