import Environment
import File_System
import Lint_Place
import Manifest_Executable
import Package_Manager_Model
import Path
import Testing

@testable import Lint

extension `Lint.File.Single Tests`.Test {
    @Suite
    struct Eval {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Lint.File.Single Tests`.Test.Eval.Unit {
    private static func freshEvalRoot(key: Swift.String) throws(File.Path.Error) -> File.Path {
        try File.Path.Temporary.unique(
            prefix: "lint-eval-invalidate-",
            key: key,
            suffix: ""
        )
    }

    @Test
    func `A prior materialization's Package.resolved is removed before dispatch`() throws {
        let evalRoot: File.Path = try Self.freshEvalRoot(key: "stale-lockfile")
        defer { File.Path.Temporary.remove(evalRoot) }
        try File.Directory(evalRoot).create.recursive()
        let resolvedManifestPath: File.Path = evalRoot / "Package.resolved"
        try File(resolvedManifestPath).write.atomic(
            "{ \"pins\": [ \"stale-revision-predating-sarif-support\" ] }"
        )
        #expect(File(resolvedManifestPath).stat.exists)

        try Lint.File.Single.Eval.invalidate(resolutionAt: evalRoot)

        #expect(!File(resolvedManifestPath).stat.exists)
    }

    @Test
    func `A prior materialization's cached workspace-state is also removed`() throws {

        let evalRoot: File.Path = try Self.freshEvalRoot(key: "stale-workspace-state")
        defer { File.Path.Temporary.remove(evalRoot) }
        let buildDirectory: File.Path = evalRoot / ".build"
        try File.Directory(buildDirectory).create.recursive()
        let resolvedManifestPath: File.Path = evalRoot / "Package.resolved"
        let workspaceStatePath: File.Path = buildDirectory / "workspace-state.json"
        try File(resolvedManifestPath).write.atomic(
            "{ \"pins\": [ \"stale-revision-predating-sarif-support\" ] }"
        )
        try File(workspaceStatePath).write.atomic(
            "{ \"object\": { \"pins\": [ \"stale-revision-predating-sarif-support\" ] } }"
        )
        #expect(File(workspaceStatePath).stat.exists)

        try Lint.File.Single.Eval.invalidate(resolutionAt: evalRoot)

        #expect(!File(resolvedManifestPath).stat.exists)
        #expect(!File(workspaceStatePath).stat.exists)
    }

    @Test
    func `Invalidation leaves the rest of the build cache untouched`() throws {

        let evalRoot: File.Path = try Self.freshEvalRoot(key: "preserve-object-cache")
        defer { File.Path.Temporary.remove(evalRoot) }
        let buildDirectory: File.Path = evalRoot / ".build"
        try File.Directory(buildDirectory).create.recursive()
        try File(evalRoot / "Package.resolved").write.atomic("{ }")
        try File(buildDirectory / "workspace-state.json").write.atomic("{ }")
        let unrelatedArtifact: File.Path = buildDirectory / "build.db"
        try File(unrelatedArtifact).write.atomic("unrelated compiled-artifact cache\n")

        try Lint.File.Single.Eval.invalidate(resolutionAt: evalRoot)

        #expect(File(unrelatedArtifact).stat.exists)
    }
}

extension `Lint.File.Single Tests`.Test.Eval.`Edge Case` {
    private static func freshEvalRoot(key: Swift.String) throws(File.Path.Error) -> File.Path {
        try File.Path.Temporary.unique(
            prefix: "lint-eval-invalidate-edge-",
            key: key,
            suffix: ""
        )
    }

    @Test
    func `First-ever materialization has no lockfile to remove, and is not an error`() throws {

        let evalRoot: File.Path = try Self.freshEvalRoot(key: "never-materialized")
        defer { File.Path.Temporary.remove(evalRoot) }

        try Lint.File.Single.Eval.invalidate(resolutionAt: evalRoot)
    }

    @Test
    func `Invalidation is idempotent across repeated calls`() throws {
        let evalRoot: File.Path = try Self.freshEvalRoot(key: "idempotent")
        defer { File.Path.Temporary.remove(evalRoot) }
        let buildDirectory: File.Path = evalRoot / ".build"
        try File.Directory(buildDirectory).create.recursive()
        let resolvedManifestPath: File.Path = evalRoot / "Package.resolved"
        let workspaceStatePath: File.Path = buildDirectory / "workspace-state.json"
        try File(resolvedManifestPath).write.atomic("{ }")
        try File(workspaceStatePath).write.atomic("{ }")

        try Lint.File.Single.Eval.invalidate(resolutionAt: evalRoot)
        try Lint.File.Single.Eval.invalidate(resolutionAt: evalRoot)

        #expect(!File(resolvedManifestPath).stat.exists)
        #expect(!File(workspaceStatePath).stat.exists)
    }
}

extension `Lint.File.Single Tests`.Test.Eval.Unit {
    @Test
    func `SARIF selection survives eval without a parent manifest`() {
        let environment = Lint.File.Single.Eval.environment(
            inheriting: Environment.Snapshot([
                "SWIFT_LINTER_FORMAT": "sarif"
            ]),
            parent: nil
        )
        #expect(
            environment["SWIFT_LINTER_FORMAT"]
                == "sarif"
        )
    }

    @Test
    func `Parent overlay preserves SARIF and adds only its channel`() {
        let parent = File.Path("/tmp/swift-linter-parent.json")
        let environment = Lint.File.Single.Eval.environment(
            inheriting: Environment.Snapshot([
                "SWIFT_LINTER_FORMAT": "sarif"
            ]),
            parent: parent
        )
        #expect(
            environment["SWIFT_LINTER_FORMAT"]
                == "sarif"
        )
        #expect(environment[Lint.File.Single.Channel.parent.variable] == parent.string)
    }
}

extension `Lint.File.Single Tests`.Test.Eval.Unit {
    private static func root(testFile: Swift.String = #filePath) -> Swift.String {
        var components = testFile.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "/" || $0 == "\\" })
            .map(Swift.String.init)
        _ = components.popLast()
        _ = components.popLast()
        _ = components.popLast()
        return components.joined(separator: "/")
    }

    @Test
    func `The SARIF eval fixture generates the exact engine manifest`() throws {
        let root = Self.root()
        let consumer = File.Path("\(root)/Tests/Fixtures/report-format-eval")
        let source = try Lint.File.Single.contents(of: consumer / "Lint.swift")
        let extracted = try Lint.File.Single.Extractor.dependencies(
            from: source,
            sourcePath: consumer / "Lint.swift",
            consumerPackageRoot: consumer
        )
        #expect(extracted.isEmpty)

        let identified = try File.Path(root)
        let linter = try Lint.File.Single.Eval.linterDependency(path: Path::Path(validating: root))
        #expect(linter.source == .path(try Path::Path(validating: root)))
        #expect(linter.name == Package.Name(Lint.File.Single.Eval.pathIdentity(identified)))
        #expect(linter.products == ["Lint Engine"])
        #expect(linter.traits == ["Runner"])

        let configuration = Lint.File.Single.Eval.configuration(
            consumerPackageRoot: consumer,
            consumerLintSwiftPath: consumer / "Lint.swift",
            evalRoot: consumer / ".swift-lint" / "eval",
            dependencies: [linter] + extracted,
            arguments: [consumer.string],
            environment: [:]
        )
        #expect(configuration.name == "Lint Eval")
        #expect(configuration.dependencies.count == 1)
        #expect(configuration.dependencies.first?.source == .path(try Path::Path(validating: root)))
        #expect(configuration.dependencies.first?.name == Package.Name(Lint.File.Single.Eval.pathIdentity(identified)))
        #expect(configuration.dependencies.first?.products == ["Lint Engine"])
        #expect(configuration.platforms == [".macOS(.v27)"])
        #expect(configuration.swiftLanguageModes == [".v6"])
        #expect(
            configuration.ecosystemSettings == [
                ".enableUpcomingFeature(\"ExistentialAny\")",
                ".enableUpcomingFeature(\"InternalImportsByDefault\")",
                ".enableUpcomingFeature(\"MemberImportVisibility\")",
                ".enableUpcomingFeature(\"NonisolatedNonsendingByDefault\")",
            ]
        )
        #expect(configuration.arguments == [consumer.string])
        #expect(configuration.toolsVersion == Version.Tools(major: 6, minor: 4))
    }

    @Test
    func `Without a linter path the eval manifest depends on the published engine`() throws {
        let linter = try Lint.File.Single.Eval.publishedEngineDependency(branch: Lint.File.Single.Eval.branch(of: nil))
        #expect(linter.name == "lint")
        #expect(linter.products == ["Lint Engine"])
        #expect(linter.traits == ["Runner"])
        #expect(linter.source != .path(try Path::Path(validating: Self.root())))
    }
}

extension `Lint.File.Single Tests`.Test.Eval.Unit {
    @Test
    func `a path dependency is named by its directory, as SwiftPM identifies it`() {
        #expect(Lint.File.Single.Eval.pathIdentity("/work/swift-linter") == "swift-linter")
        #expect(Lint.File.Single.Eval.pathIdentity("/tmp/engine-checkout/") == "engine-checkout")
        #if os(Windows)
            #expect(Lint.File.Single.Eval.pathIdentity("D:\\a\\swift-linter\\swift-linter") == "swift-linter")
        #endif
    }
}

extension `Lint.File.Single Tests`.Test.Eval.Unit {
    @Test
    func `the published engine is taken at the branch that is asked for, and else at main`() throws {
        func engine(_ branch: Swift.String?) throws -> Package.Dependency {
            try Lint.File.Single.Eval.publishedEngineDependency(branch: Lint.File.Single.Eval.branch(of: branch))
        }
        #expect(try engine(nil) == engine("main"))
        #expect(try engine("next") != engine("main"))
    }
}

extension `Lint.File.Single Tests`.Test.Eval.`Edge Case` {
    @Test
    func `a linter path or branch that is none is refused with its name`() throws {
        #expect(throws: Lint.File.Single.Error.materializationFailed(reason: "SWIFT_LINTER_BRANCH `a..b` is not a Git branch name")) {
            try Lint.File.Single.Eval.branch(of: "a..b")
        }
        #expect(try Lint.File.Single.Eval.path(of: nil) == nil)
        #expect(try Lint.File.Single.Eval.path(of: "/work/linter") == "/work/linter")
        #expect {
            try Lint.File.Single.Eval.path(of: "")
        } throws: { error in
            guard case Lint.File.Single.Error.materializationFailed(let reason) = error else { return false }
            return reason.hasPrefix("SWIFT_LINTER_PATH `` is not a valid path")
        }
    }

    @Test
    func `a resolution that cannot be removed is told, not passed over`() throws {
        let evalRoot: File.Path = try Self.freshEvalRoot(key: "blocked")
        defer { File.Path.Temporary.remove(evalRoot) }
        try File.Directory(evalRoot / "Package.resolved" / "inner").create.recursive()
        #expect {
            try Lint.File.Single.Eval.invalidate(resolutionAt: evalRoot)
        } throws: { error in
            guard case Lint.File.Single.Error.materializationFailed(let reason) = error else { return false }
            return reason.contains("invalidate stale eval resolution")
        }
    }
}
