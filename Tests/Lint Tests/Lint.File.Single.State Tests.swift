import File_System
import Lint_Place
import Testing

@testable import Lint

enum `Lint.File.Single.State Tests` {}

extension `Lint.File.Single.State Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.File.Single.State Tests`.Test {
    private static func freshRoot(key: Swift.String) throws(File.Path.Error) -> File.Path {
        try File.Path.Temporary.unique(prefix: "lint-state-root-", key: key, suffix: "")
    }

    @Test
    func `Creating the state directory stamps it self-ignoring`() throws {
        let root: File.Path = try Self.freshRoot(key: "stamp")
        defer { File.Path.Temporary.remove(root) }
        let directory: File.Path = try Lint.File.Single.State.create(consumerPackageRoot: root)

        #expect(directory == Lint.File.Single.State.directory(consumerPackageRoot: root))
        let marker: Swift.String = try Lint.File.Single.contents(of: directory / ".gitignore")
        #expect(marker == "*\n")
    }

    @Test
    func `Creation is idempotent, so a directory predating the stamp acquires it`() throws {
        let root: File.Path = try Self.freshRoot(key: "idempotent")
        defer { File.Path.Temporary.remove(root) }

        let directory: File.Path = Lint.File.Single.State.directory(consumerPackageRoot: root)
        try File.Directory(directory).create.recursive()

        _ = try Lint.File.Single.State.create(consumerPackageRoot: root)
        _ = try Lint.File.Single.State.create(consumerPackageRoot: root)

        let marker: Swift.String = try Lint.File.Single.contents(of: directory / ".gitignore")
        #expect(marker == "*\n")
    }

    @Test
    func `A channel write stamps the directory it writes into`() throws {
        let root: File.Path = try Self.freshRoot(key: "channel")
        defer { File.Path.Temporary.remove(root) }
        let channel: Lint.File.Single.Channel = .selection

        let target: File.Path = try channel.write(
            Lint.Manifest(),
            consumerPackageRoot: root,
            nonce: ""
        )

        #expect(
            target.string.hasPrefix(
                Lint.File.Single.State.directory(consumerPackageRoot: root).string
            )
        )
        let marker: Swift.String = try Lint.File.Single.contents(
            of: Lint.File.Single.State.directory(consumerPackageRoot: root) / ".gitignore"
        )
        #expect(marker == "*\n")
    }
}

extension `Lint.File.Single.State Tests`.Test.`Edge Case` {
    @Test
    func `a state directory that cannot be made or stamped is refused with the path at fault`() throws {
        let root = try File.Path.Temporary.unique(prefix: "lint-state-root-", key: "blocked", suffix: "")
        defer { File.Path.Temporary.remove(root) }
        let directory = Lint.File.Single.State.directory(consumerPackageRoot: root)
        func refused() -> File.Path? {
            do throws(Lint.File.Single.State.Error) {
                _ = try Lint.File.Single.State.create(consumerPackageRoot: root)
                return nil
            } catch {
                guard case .creationFailed(let path, _) = error else { return nil }
                return path
            }
        }
        try File.Directory(directory / ".gitignore" / "inner").create.recursive()
        #expect(refused() == directory / ".gitignore")
        File.Path.Temporary.remove(directory)
        try File(directory).write.atomic("a file, not a folder")
        #expect(refused() == directory)
    }
}
