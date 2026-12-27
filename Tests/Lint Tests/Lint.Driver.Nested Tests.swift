import File_System
import Lint_Place
import Testing

@testable import Lint

enum `Lint.Driver.Nested Tests` {}

extension `Lint.Driver.Nested Tests` {
    @Suite struct Test {

        private static func makeTemporaryRoot(key: Swift.String) throws -> File.Path {
            let root = try File.Path.Temporary.unique(
                prefix: "swift-manifests-nested-package-test-",
                key: key,
                suffix: ""
            )
            if File(root).stat.exists {
                try File.System.Delete.delete(at: root, contents: true ? .deleted : .kept)
            }
            try File.System.Create.Directory.create(at: root, intermediates: true ? .created : .required)
            return root
        }

        @Test(.timeLimit(.minutes(1)))
        func `detect flips from false to true when Lint Package_swift appears`() throws {
            let root = try Self.makeTemporaryRoot(key: "detectFlipsWhenLintPackageAppears")
            defer { try? File.System.Delete.delete(at: root, contents: true ? .deleted : .kept) }

            #expect(Lint.Driver.Nested.detect(at: root.string) == false)

            let lintDirectory = root / "Lint"
            try File.System.Create.Directory.create(at: lintDirectory, intermediates: true ? .created : .required)
            try File(lintDirectory / "Package.swift").write.atomic(
                "// swift-tools-version: 6.4\n"
            )

            #expect(Lint.Driver.Nested.detect(at: root.string) == true)
        }

        @Test(.timeLimit(.minutes(1)))
        func `detect returns false for a Lint directory without Package_swift`() throws {
            let root = try Self.makeTemporaryRoot(key: "detectLintDirectoryWithoutPackage")
            defer { try? File.System.Delete.delete(at: root, contents: true ? .deleted : .kept) }

            let lintDirectory = root / "Lint"
            try File.System.Create.Directory.create(at: lintDirectory, intermediates: true ? .created : .required)
            try File(lintDirectory / "README.md").write.atomic("not a manifest\n")

            #expect(Lint.Driver.Nested.detect(at: root.string) == false)
        }

        @Test
        func `detect returns false for a non-existent consumer root`() {
            let nonExistentRoot = "/nonexistent/path/that/should/not/exist"
            let detected = Lint.Driver.Nested.detect(at: nonExistentRoot)
            #expect(detected == false)
        }

        @Test(.timeLimit(.minutes(1)))
        func `A stale Package_resolved is removed before dispatch`() throws {
            let root = try Self.makeTemporaryRoot(key: "invalidateRemovesStaleResolvedManifest")
            defer { try? File.System.Delete.delete(at: root, contents: true ? .deleted : .kept) }

            let lintDirectory = root / "Lint"
            try File.System.Create.Directory.create(at: lintDirectory, intermediates: true ? .created : .required)
            let resolvedManifestPath = lintDirectory / "Package.resolved"
            try File(resolvedManifestPath).write.atomic(
                "{ \"pins\": [ \"stale-revision\" ] }"
            )
            #expect(File(resolvedManifestPath).stat.exists)

            try Lint.Driver.Nested.invalidateStaleResolution(
                consumerPackageRoot: root.string,
                lintPackagePath: lintDirectory
            )

            #expect(!File(resolvedManifestPath).stat.exists)
        }

        @Test(.timeLimit(.minutes(1)))
        func `A stale cached workspace-state is also removed`() throws {
            let root = try Self.makeTemporaryRoot(key: "invalidateRemovesStaleWorkspaceState")
            defer { try? File.System.Delete.delete(at: root, contents: true ? .deleted : .kept) }

            let lintDirectory = root / "Lint"
            let buildDirectory = lintDirectory / ".build"
            try File.System.Create.Directory.create(at: buildDirectory, intermediates: true ? .created : .required)
            let resolvedManifestPath = lintDirectory / "Package.resolved"
            let workspaceStatePath = buildDirectory / "workspace-state.json"
            try File(resolvedManifestPath).write.atomic("{ \"pins\": [ \"stale-revision\" ] }")
            try File(workspaceStatePath).write.atomic(
                "{ \"object\": { \"pins\": [ \"stale-revision\" ] } }"
            )
            #expect(File(workspaceStatePath).stat.exists)

            try Lint.Driver.Nested.invalidateStaleResolution(
                consumerPackageRoot: root.string,
                lintPackagePath: lintDirectory
            )

            #expect(!File(resolvedManifestPath).stat.exists)
            #expect(!File(workspaceStatePath).stat.exists)
        }

        @Test(.timeLimit(.minutes(1)))
        func `Invalidation leaves the rest of the build cache untouched`() throws {
            let root = try Self.makeTemporaryRoot(key: "invalidatePreservesObjectCache")
            defer { try? File.System.Delete.delete(at: root, contents: true ? .deleted : .kept) }

            let lintDirectory = root / "Lint"
            let buildDirectory = lintDirectory / ".build"
            try File.System.Create.Directory.create(at: buildDirectory, intermediates: true ? .created : .required)
            try File(lintDirectory / "Package.resolved").write.atomic("{ }")
            try File(buildDirectory / "workspace-state.json").write.atomic("{ }")
            let unrelatedArtifact = buildDirectory / "build.db"
            try File(unrelatedArtifact).write.atomic("unrelated compiled-artifact cache\n")

            try Lint.Driver.Nested.invalidateStaleResolution(
                consumerPackageRoot: root.string,
                lintPackagePath: lintDirectory
            )

            #expect(File(unrelatedArtifact).stat.exists)
        }

        @Test(.timeLimit(.minutes(1)))
        func `First-ever dispatch has no resolution state to remove, and is not an error`() throws {
            let root = try Self.makeTemporaryRoot(key: "invalidateFirstEverDispatch")
            defer { try? File.System.Delete.delete(at: root, contents: true ? .deleted : .kept) }

            let lintDirectory = root / "Lint"

            try Lint.Driver.Nested.invalidateStaleResolution(
                consumerPackageRoot: root.string,
                lintPackagePath: lintDirectory
            )
        }

        @Test(.timeLimit(.minutes(1)))
        func `Invalidation is idempotent across repeated calls`() throws {
            let root = try Self.makeTemporaryRoot(key: "invalidateIsIdempotent")
            defer { try? File.System.Delete.delete(at: root, contents: true ? .deleted : .kept) }

            let lintDirectory = root / "Lint"
            let buildDirectory = lintDirectory / ".build"
            try File.System.Create.Directory.create(at: buildDirectory, intermediates: true ? .created : .required)
            try File(lintDirectory / "Package.resolved").write.atomic("{ }")
            try File(buildDirectory / "workspace-state.json").write.atomic("{ }")

            try Lint.Driver.Nested.invalidateStaleResolution(
                consumerPackageRoot: root.string,
                lintPackagePath: lintDirectory
            )
            try Lint.Driver.Nested.invalidateStaleResolution(
                consumerPackageRoot: root.string,
                lintPackagePath: lintDirectory
            )

            #expect(!File(lintDirectory / "Package.resolved").stat.exists)
            #expect(!File(buildDirectory / "workspace-state.json").stat.exists)
        }

        @Test(.timeLimit(.minutes(1)))
        func `dispatch clears a stale Package_resolved before spawning`() throws {
            let root = try Self.makeTemporaryRoot(key: "dispatchClearsStalePin")
            defer { try? File.System.Delete.delete(at: root, contents: true ? .deleted : .kept) }

            let lintDirectory = root / "Lint"
            let buildDirectory = lintDirectory / ".build"
            try File.System.Create.Directory.create(at: buildDirectory, intermediates: true ? .created : .required)
            let resolvedManifestPath = lintDirectory / "Package.resolved"
            let workspaceStatePath = buildDirectory / "workspace-state.json"
            try File(resolvedManifestPath).write.atomic("{ \"pins\": [ \"stale-revision\" ] }")
            try File(workspaceStatePath).write.atomic(
                "{ \"object\": { \"pins\": [ \"stale-revision\" ] } }"
            )

            _ = Result { () throws(Lint.Driver.Nested.Error) in try Lint.Driver.Nested.dispatch(at: root.string, arguments: []) }

            #expect(!File(resolvedManifestPath).stat.exists)
            #expect(!File(workspaceStatePath).stat.exists)
        }
    }
}

extension `Lint.Driver.Nested Tests`.Test {
    @Test
    func `dispatch runs the Lint executable by default`() {
        let invocation = Lint.Driver.Nested.invocation(
            lintPackagePath: "/consumer/Lint",
            executable: "Lint",
            arguments: ["--strict"]
        )
        #expect(invocation == ["swift", "run", "--package-path", "/consumer/Lint", "Lint", "--strict"])
    }

    @Test
    func `dispatch runs a caller-chosen executable that cannot collide with a Lint library target`() {
        let invocation = Lint.Driver.Nested.invocation(
            lintPackagePath: "/consumer/Lint",
            executable: "Lint Runner",
            arguments: []
        )
        #expect(invocation == ["swift", "run", "--package-path", "/consumer/Lint", "Lint Runner"])
    }
}

extension `Lint.Driver.Nested Tests`.Test {
    @Test
    func `a root that is no path has no nested package, and dispatch refuses it`() {
        #expect(!Lint.Driver.Nested.detect(at: "/tmp/a\0b"))
        #expect {
            try Lint.Driver.Nested.dispatch(at: "/tmp/a\0b", arguments: [])
        } throws: { error in
            guard case Lint.Driver.Nested.Error.spawnFailed("/tmp/a\0b", _) = error else { return false }
            return true
        }
    }

    @Test
    func `an argument that no process can take is refused before anything runs`() throws {
        let root = try Self.makeTemporaryRoot(key: "dispatchArgument")
        defer { File.Path.Temporary.remove(root) }
        #expect {
            try Lint.Driver.Nested.dispatch(at: root.string, arguments: ["a\0b"])
        } throws: { error in
            guard case Lint.Driver.Nested.Error.spawnFailed(root.string, _) = error else { return false }
            return true
        }
    }

    @Test
    func `a resolution that cannot be removed is told`() throws {
        let root = try Self.makeTemporaryRoot(key: "invalidateBlocked")
        defer { File.Path.Temporary.remove(root) }
        try File.Directory(root / "Lint" / "Package.resolved" / "inner").create.recursive()
        #expect {
            try Lint.Driver.Nested.dispatch(at: root.string, arguments: [])
        } throws: { error in
            guard case Lint.Driver.Nested.Error.staleResolutionInvalidationFailed(root.string, let description) = error else { return false }
            return description.contains("Package.resolved")
        }
    }
}
