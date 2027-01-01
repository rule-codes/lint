import Lint_Place

#if !os(Windows)
    import Environment
    import File_System
    import Foundation
    import Kernel
    import Process
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Lint

    @Suite
    final class `Lint.Driver.Process Tests` {

        let root: File.Path

        init() throws {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent("lint-driver-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            root = try File.Path(folder.resolvingSymlinksInPath().path)
        }

        deinit { File.Path.Temporary.remove(root) }

        func write(_ text: Swift.String, to name: Swift.String) throws -> File.Path {
            let url = URL(fileURLWithPath: root.string).appendingPathComponent(name)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.write(to: url, atomically: true, encoding: .utf8)
            return try File.Path(url.path)
        }

        func script(_ body: Swift.String, named name: Swift.String) throws -> File.Path {
            let text = try write("#!/bin/sh\n\(body)\n", to: "\(name).text")
            let target = root.string + "/" + name
            let path = try File.Path(target)
            let copy = try Process.Spawn.run(.init(executable: "/bin/cp", arguments: [text.string, path.string]))
            try #require(copy.status == .exited(code: 0))
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path.string)
            return path
        }

        func withEnvironment<Value>(_ values: [Swift.String: Swift.String], _ body: () throws -> Value) throws -> Value {
            let previous = Environment.Snapshot.current().values
            for (name, value) in values { try Environment.write(name, to: value) }
            defer {
                for name in values.keys {
                    do throws(Kernel.Environment.Error) {
                        if let value = previous[name] {
                            try Environment.write(name, to: value)
                        } else {
                            try Environment.write.unset(name)
                        }
                    } catch {
                        Issue.record("environment cleanup failed: \(error)")
                    }
                }
            }
            return try body()
        }

        @Test
        func `a package without a Lint folder has nothing to dispatch`() {
            #expect(Lint.Driver.dispatch.nested(at: root, arguments: []) == nil)
        }

        @Test
        func `a nested Lint package runs the prebuilt executable and gives its exit code`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, a nested Lint package runs the prebuilt executable and gives its exit code`()
            }
        }

        private func `in its own process, a nested Lint package runs the prebuilt executable and gives its exit code`() throws {
            _ = try write("", to: "Lint/Package.swift")
            let runner = try script("exit $1", named: "runner")
            let status = try withEnvironment([Lint.Driver.Dispatch.Prebuilt.variable: runner.string]) {
                Lint.Driver.dispatch.nested(at: root, arguments: ["3"])
            }
            #expect(status == 3)
        }

        @Test
        func `a prebuilt executable that is absent is told and gives one`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, a prebuilt executable that is absent is told and gives one`()
            }
        }

        private func `in its own process, a prebuilt executable that is absent is told and gives one`() throws {
            _ = try write("", to: "Lint/Package.swift")
            var told: [Swift.String] = []
            let status = try withEnvironment([Lint.Driver.Dispatch.Prebuilt.variable: "\(root.string)/absent"]) {
                Lint.Driver.dispatch.nested(at: root, arguments: []) { told.append($0) }
            }
            #expect(status == 1)
            #expect(told.count == 1)
            let untold = try withEnvironment([Lint.Driver.Dispatch.Prebuilt.variable: "\(root.string)/absent"]) {
                Lint.Driver.dispatch.nested(at: root, arguments: [])
            }
            #expect(untold == 1)
        }

        @Test
        func `a Lint.swift that needs evaluation runs with the linter that the environment names`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, a Lint.swift that needs evaluation runs with the linter that the environment names`()
            }
        }

        private func `in its own process, a Lint.swift that needs evaluation runs with the linter that the environment names`() throws {
            _ = try write("// swift-linter-tools-version: 0.1\n\nLint.run(dependencies: []) { .enable(.rule) }\n", to: "Lint.swift")
            let runner = try script("[ \"$1\" = Sources ] && exit 5", named: "runner")
            let status = try withEnvironment([
                Lint.Driver.Dispatch.Prebuilt.variable: runner.string,
                "SWIFT_LINTER_PATH": "\(root.string)/linter",
            ]) {
                try Lint.File.Single.dispatch(at: root, arguments: ["Sources"])
            }
            #expect(status == 5)
        }

        @Test
        func `a Lint.swift that names a baked bundle runs the runner with the bundle and what it leaves out`() throws {
            _ = try write(
                """
                // swift-linter-tools-version: 0.1

                Lint.run(dependencies: []) { Lint.Rule.Bundle.alpha.excluding(rules: ["one"]) }
                """,
                to: "Lint.swift"
            )
            let runner = try script(
                """
                if [ "$1" = --inventory ]; then echo '{"bundles": [{"bundle": "alpha"}]}'; exit 0; fi
                [ "$\(Lint.Rule.Bundle.Baked.Channel.variable)" = alpha ] || exit 1
                grep -q one "$\(Lint.File.Single.Channel.selection.variable)" || exit 2
                exit 7
                """,
                named: "runner"
            )
            #expect(try Lint.File.Single.dispatch(at: root, arguments: [], localRunner: runner.string) == 7)
        }

        @Test
        func `a runner whose inventory cannot be read is refused`() throws {
            let silent = try script("echo nothing", named: "silent")
            let failing = try script("exit 4", named: "failing")
            #expect {
                try Lint.File.Single.Runner.inventory(binary: silent.string)
            } throws: { error in
                guard case Lint.File.Single.Error.inventoryFailed(_, let description) = error else { return false }
                return description.contains("malformed inventory")
            }
            #expect {
                try Lint.File.Single.Runner.inventory(binary: failing.string)
            } throws: { error in
                guard case Lint.File.Single.Error.inventoryFailed(_, let description) = error else { return false }
                return description.contains("exited with")
            }
        }

        @Test
        func `a header in Lint.swift is detected, and a package without one has no parent configuration`() throws {
            #expect(Lint.File.Single.Detection.detect(at: root) == nil)
            let manifest = try write("// swift-linter-tools-version: 0.1\n", to: "Lint.swift")
            #expect(Lint.File.Single.Detection.detect(at: root) == manifest)
            #expect(try Lint.File.Single.configuration(parentOf: [:]) == nil)
        }

        @Test
        func `the parents of a Lint.swift fold into one manifest`() {
            let folded = Lint.File.Single.Eval.foldParents([
                Lint.Manifest(enabled: ["one"], disabled: ["two"], excluded: ["A"]),
                Lint.Manifest(enabled: ["three"], excluded: ["B"]),
            ])
            #expect(folded == Lint.Manifest(enabled: ["one", "three"], disabled: ["two"], excluded: ["A", "B"]))
        }

        @Test
        func `a dependency is taken beside the linter, or from its checkouts when only these hold it`() throws {
            _ = try write("", to: "work/linter/.build/checkouts/json/Package.swift")
            _ = try write("", to: "work/file-system/Package.swift")
            let linter: File.Path = root / "work" / "linter"
            let json: File.Path = linter / ".build" / "checkouts" / "json"
            let files: File.Path = root / "work" / "file-system"
            let absent: File.Path = root / "work" / "absent"
            #expect(Lint.Driver.Manifest.checkout(File.Path.Component(unchecked: "json"), beside: linter) == json)
            #expect(Lint.Driver.Manifest.checkout(File.Path.Component(unchecked: "file-system"), beside: linter) == files)
            #expect(Lint.Driver.Manifest.checkout(File.Path.Component(unchecked: "absent"), beside: linter) == absent)
            #expect(Lint.Driver.Manifest.checkout(File.Path.Component(unchecked: "json"), beside: "/") == "/json")
        }

        @Test
        func `a package without Lint.swift has no rules, and one with it needs a linter`() throws {
            #expect(try Lint.Driver.configuration(at: root).rules.entries.isEmpty)
            let manifest = try write("", to: "Lint.swift")
            #expect(Lint.Driver.manifest.path(at: root) == manifest)
            #expect(throws: Lint.Driver.Error.self) { try Lint.Driver.configuration(at: root) }
            #expect(throws: Lint.Driver.Error.self) { try Lint.Driver.configuration(at: root, manifestOverride: manifest) }
            #expect(throws: Lint.Driver.Error.self) { try Lint.Driver.configuration(at: root, manifestOverride: root / "absent.swift") }
            #expect {
                try Lint.Driver.configuration(at: root, manifestOverride: "Package.swift")
            } throws: { error in
                guard case Lint.Driver.Error.resolutionFailed(let description) = error else { return false }
                return description.contains("Package.swift in . cannot be resolved")
            }
        }

        #if os(macOS) || os(Linux)
            @Test(.hang)
            func `a Lint.swift without a header is evaluated against the linter that the environment names`() async {
                await #expect(processExitsWith: .success) {
                    try `Lint.Driver.Process Tests`().`in its own process, a Lint.swift without a header is evaluated against the linter that the environment names`()
                }
            }

            private func `in its own process, a Lint.swift without a header is evaluated against the linter that the environment names`() throws {
                try standIns()
                _ = try write("import Lint_Engine\n\nlet manifest = Manifest(disabled: \"one\", excluded: \"Generated\")\n", to: "consumer/Lint.swift")
                let configuration = try withEnvironment(["SWIFT_LINTER_PATH": "\(root.string)/linter"]) {
                    try Lint.Driver.configuration(at: root / "consumer")
                }
                #expect(configuration.rules.disabled == ["one"])
                #expect(configuration.excluded == ["Generated"])
            }

            private func standIns() throws {
                func package(_ name: Swift.String, _ product: Swift.String, dependencies: Swift.String = "", products: Swift.String = "", traits: Swift.String = "") -> Swift.String {
                    """
                    // swift-tools-version: 6.1
                    import PackageDescription
                    let package = Package(
                        name: "\(name)",
                        products: [.library(name: "\(product)", targets: ["\(product)"])],
                        traits: [\(traits)],
                        dependencies: [\(dependencies)],
                        targets: [.target(name: "\(product)", dependencies: [\(products)])]
                    )
                    """
                }
                _ = try write(package("json", "JSON"), to: "json/Package.swift")
                _ = try write(
                    """
                    public struct JSON {
                        let text: String
                        public init(text: String) { self.text = text }
                        public func serialize() -> String { text }
                        public struct Error: Swift.Error {}
                        public protocol Coded {
                            var json: JSON { get throws(Error) }
                        }
                    }
                    """,
                    to: "json/Sources/JSON/JSON.swift"
                )
                _ = try write(package("file-system", "File System"), to: "file-system/Package.swift")
                _ = try write(
                    """
                    import Foundation

                    public struct File {
                        public struct Path {
                            let text: String
                            public init(_ text: String) throws { self.text = text }
                        }
                        public struct Write {
                            let path: Path
                            public func atomic(_ text: String) throws { try text.write(toFile: path.text, atomically: true, encoding: .utf8) }
                        }
                        public let write: Write
                        public init(_ path: Path) { write = Write(path: path) }
                    }
                    """,
                    to: "file-system/Sources/File System/File.swift"
                )
                _ = try write(
                    package(
                        "linter",
                        "Lint Engine",
                        dependencies: ".package(path: \"../json\")",
                        products: ".product(name: \"JSON\", package: \"json\")",
                        traits: ".trait(name: \"Runner\")"
                    ),
                    to: "linter/Package.swift"
                )
                _ = try write(
                    """
                    public import JSON

                    public struct Manifest: JSON.Coded, Sendable {
                        let disabled: String
                        let excluded: String
                        public init(disabled: String, excluded: String) {
                            self.disabled = disabled
                            self.excluded = excluded
                        }
                        public var json: JSON {
                            get throws(JSON.Error) {
                                JSON(text: #"{"enabled":[],"disabled":["\\#(disabled)"],"excluded":["\\#(excluded)"]}"#)
                            }
                        }
                    }
                    """,
                    to: "linter/Sources/Lint Engine/Manifest.swift"
                )
            }
        #endif
    }
#endif
