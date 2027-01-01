import Lint_Place

#if !os(Windows)
    import Environment
    import File_System
    import Foundation
    import Standard_Library_Extensions_Test_Support
    import SwiftParser
    import Testing

    @testable import Lint

    extension `Lint.Driver.Process Tests` {

        private func withSwift<Value>(
            _ body: Swift.String,
            adding values: [Swift.String: Swift.String] = [:],
            _ run: () throws -> Value
        ) throws -> Value {
            _ = try script(body, named: "bin/swift")
            let path = Environment.read("PATH") ?? "/usr/bin:/bin"
            return try withEnvironment(values.merging(["PATH": "\(root.string)/bin:\(path)"]) { $1 }, run)
        }

        private func evaluate(source: Swift.String, at path: File.Path, arguments: [Swift.String] = []) throws -> Swift.Int32 {
            try Lint.File.Single.Eval.run(
                consumerPackageRoot: root,
                consumerLintSwiftPath: path,
                source: source,
                parsed: Parser.parse(source: source),
                arguments: arguments,
                nonce: "run"
            )
        }

        private static let header = "// swift-linter-tools-version: 0.1\n"
        private static let empty = "\(header)Lint.run(dependencies: []) {}\n"

        @Test(.hang)
        func `a nested Lint package without a prebuilt executable runs its Lint Runner through swift`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, a nested Lint package without a prebuilt executable runs its Lint Runner through swift`()
            }
        }

        private func `in its own process, a nested Lint package without a prebuilt executable runs its Lint Runner through swift`() throws {
            _ = try write("", to: "Lint/Package.swift")
            var told: [Swift.String] = []
            let status = try withSwift("[ \"$1 $2 $4 $5\" = 'run --package-path Lint Runner Sources' ] && exit 6") {
                Lint.Driver.dispatch.nested(at: root, arguments: ["Sources"]) { told.append($0) }
            }
            #expect(status == 6)
            #expect(told.isEmpty)
        }

        @Test(.hang)
        func `a nested Lint package that cannot be dispatched is told and gives one`() throws {
            _ = try write("", to: "Lint/Package.swift")
            _ = try write("", to: "Lint/Package.resolved/inner")
            var told: [Swift.String] = []
            let status = Lint.Driver.dispatch.nested(at: root, arguments: []) { told.append($0) }
            #expect(status == 1)
            #expect(told.count == 1)
            #expect(told.first?.contains("staleResolutionInvalidationFailed") == true)
        }

        @Test(.hang)
        func `a Lint.swift that does not load, or whose parent is no address, says which`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, a Lint.swift that does not load, or whose parent is no address, says which`()
            }
        }

        private func `in its own process, a Lint.swift that does not load, or whose parent is no address, says which`() throws {
            let linter = ["SWIFT_LINTER_PATH": "\(root.string)/linter"]
            func reason(_ body: Swift.String, _ values: [Swift.String: Swift.String]) throws -> Swift.String? {
                try withSwift(body, adding: values) {
                    do throws(Lint.Driver.Error) {
                        _ = try Lint.Driver.configuration(at: root)
                        return nil
                    } catch {
                        guard case .resolutionFailed(let description) = error else { return nil }
                        return description
                    }
                }
            }
            _ = try write("", to: "Lint.swift")
            #expect(try reason("exit 1", linter)?.hasPrefix("Lint.swift in \(root.string) failed to load") == true)
            #expect(try reason("exit 0", ["SWIFT_LINTER_PATH": ""])?.hasPrefix("SWIFT_LINTER_PATH is not set to a valid") == true)
            _ = try write("// parent: ftp://example.com/Lint.swift\n", to: "Lint.swift")
            let manifest = #"echo '{"enabled":[],"disabled":[],"excluded":[]}' > "$5""#
            #expect(try reason(manifest, linter)?.contains("only http://, https:// and file:// parents") == true)
        }

        @Test(.hang)
        func `a Lint.swift without a header that enables a rule is refused by its path`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, a Lint.swift without a header that enables a rule is refused by its path`()
            }
        }

        private func `in its own process, a Lint.swift without a header that enables a rule is refused by its path`() throws {
            _ = try write("", to: "Lint.swift")
            let manifest = #"echo '{"enabled":["one"],"disabled":[],"excluded":[]}' > "$5""#
            #expect {
                try self.withSwift(manifest, adding: ["SWIFT_LINTER_PATH": "\(self.root.string)/linter"]) {
                    try Lint.Driver.configuration(at: self.root)
                }
            } throws: { error in
                guard case Lint.Driver.Error.resolutionFailed(let description) = error else { return false }
                return description.hasPrefix("\(self.root.string)/Lint.swift enables rules (one)")
            }
        }

        @Test(.hang)
        func `the parent of a Lint.swift reaches the evaluation, and its manifest goes when the run ends`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, the parent of a Lint.swift reaches the evaluation, and its manifest goes when the run ends`()
            }
        }

        private func `in its own process, the parent of a Lint.swift reaches the evaluation, and its manifest goes when the run ends`() throws {
            let parent = try write("", to: "parent/Lint.swift")
            let evaluated = try File.Path.Temporary.deterministic(
                prefix: "swift-manifests-parent-eval-",
                key: "file://\(parent.string)",
                suffix: ""
            )
            defer { File.Path.Temporary.remove(evaluated) }
            _ = try write("// parent: file://\(parent.string)\n\(Self.empty)", to: "Lint.swift")
            let channel = Lint.File.Single.Channel.parent.variable
            let runner = try script("cp \"$\(channel)\" '\(root.string)/seen' && exit 8", named: "runner")
            let values = [
                Lint.Driver.Dispatch.Prebuilt.variable: runner.string,
                "SWIFT_LINTER_PATH": "\(root.string)/linter",
            ]
            let manifest = #"echo '{"enabled":["one"],"disabled":["two"],"excluded":["Generated"]}' > "$5""#
            let state = Lint.File.Single.State.directory(consumerPackageRoot: root)
            let status = try withSwift(manifest, adding: values) {
                try Lint.File.Single.dispatch(at: root, arguments: [], nonce: "run")
            }
            #expect(status == 8)
            #expect(
                try Lint.File.Single.Channel.parent.resolve(raw: "\(root.string)/seen")
                    == Lint.Manifest(enabled: ["one"], disabled: ["two"], excluded: ["Generated"])
            )
            #expect(!File(state / "parent-manifest-run.json").stat.exists)

            File.Path.Temporary.remove(state)
            _ = try write("a file, not a folder", to: ".swift-lint")
            #expect {
                try self.withSwift(manifest, adding: values) { try Lint.File.Single.dispatch(at: self.root, arguments: []) }
            } throws: { error in
                guard case Lint.File.Single.Error.materializationFailed(let reason) = error else { return false }
                return reason.hasPrefix("write parent manifest")
            }
        }

        @Test(.hang)
        func `a parent that cannot be read leaves the evaluation without one`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, a parent that cannot be read leaves the evaluation without one`()
            }
        }

        private func `in its own process, a parent that cannot be read leaves the evaluation without one`() throws {
            _ = try write("// parent: ftp://example.com/Lint.swift\n\(Self.empty)", to: "Lint.swift")
            let runner = try script("[ -z \"$\(Lint.File.Single.Channel.parent.variable)\" ] && exit 9", named: "runner")
            let status = try withEnvironment([
                Lint.Driver.Dispatch.Prebuilt.variable: runner.string,
                "SWIFT_LINTER_PATH": "\(root.string)/linter",
            ]) {
                try Lint.File.Single.dispatch(at: root, arguments: [])
            }
            #expect(status == 9)
        }

        @Test(.hang)
        func `an evaluation runs its own package through swift, resolved anew`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, an evaluation runs its own package through swift, resolved anew`()
            }
        }

        private func `in its own process, an evaluation runs its own package through swift, resolved anew`() throws {
            _ = try write(Self.empty, to: "Lint.swift")
            _ = try write("{ }", to: ".swift-lint/eval/Package.resolved")
            let body = """
                grep -q 'rule-codes/lint", branch: "main", traits: \\["Runner"\\]' "$3/Package.swift" || exit 1
                grep -q Lint.run "$3/Sources/$4/main.swift" || exit 2
                [ ! -e "$3/Package.resolved" ] || exit 3
                [ "$1 $2 $4 $5" = 'run --package-path Lint Eval Sources' ] && exit 10
                """
            let status = try withSwift(body) { try Lint.File.Single.dispatch(at: root, arguments: ["Sources"]) }
            #expect(status == 10)
        }

        @Test(.hang)
        func `an evaluation that cannot start says what stopped it`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, an evaluation that cannot start says what stopped it`()
            }
        }

        private func `in its own process, an evaluation that cannot start says what stopped it`() throws {
            let manifest = try write(Self.empty, to: "Lint.swift")
            func refused(at path: File.Path, arguments: [Swift.String] = []) throws -> Lint.File.Single.Error? {
                do {
                    _ = try withSwift("exit 0") { try evaluate(source: Self.empty, at: path, arguments: arguments) }
                    return nil
                } catch let error as Lint.File.Single.Error {
                    return error
                }
            }
            guard case .readFailed(let path, _) = try refused(at: root / "absent.swift") else {
                Issue.record("expected readFailed")
                return
            }
            #expect(path == root / "absent.swift")
            guard case .spawnFailed(let package, _) = try refused(at: manifest, arguments: ["a\0b"]) else {
                Issue.record("expected spawnFailed")
                return
            }
            #expect(package == root)

            let absent = [Lint.Driver.Dispatch.Prebuilt.variable: "\(root.string)/absent"]
            #expect {
                try self.withEnvironment(absent) { try self.evaluate(source: Self.empty, at: manifest) }
            } throws: { error in
                guard case Lint.File.Single.Error.spawnFailed(self.root, _) = error else { return false }
                return true
            }

            File.Path.Temporary.remove(root / ".swift-lint")
            _ = try write("", to: ".swift-lint/eval/Package.swift/inner")
            guard case .materializationFailed(let unwritten) = try refused(at: manifest) else {
                Issue.record("expected materializationFailed")
                return
            }
            #expect(unwritten.contains("Package.swift"))

            File.Path.Temporary.remove(root / ".swift-lint")
            _ = try write("a file, not a folder", to: ".swift-lint")
            guard case .materializationFailed(let state) = try refused(at: manifest) else {
                Issue.record("expected materializationFailed")
                return
            }
            #expect(state.hasPrefix("create state directory"))
        }

        @Test(.hang)
        func `dispatch refuses a package without Lint.swift, and one without the header`() throws {
            #expect {
                try Lint.File.Single.dispatch(at: self.root, arguments: [])
            } throws: { error in
                guard case Lint.File.Single.Error.readFailed(let path, _) = error else { return false }
                return path == self.root / "Lint.swift"
            }
            let manifest = try write("Lint.run(dependencies: []) {}\n", to: "Lint.swift")
            #expect(throws: Lint.File.Single.Error.missingToolsVersion(path: manifest)) {
                try Lint.File.Single.dispatch(at: self.root, arguments: [])
            }
        }

        @Test(.hang)
        func `the runner that the environment names takes a whole bundle, and leaves the rest to evaluation`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, the runner that the environment names takes a whole bundle, and leaves the rest to evaluation`()
            }
        }

        private func `in its own process, the runner that the environment names takes a whole bundle, and leaves the rest to evaluation`() throws {
            let runner = try script(
                """
                if [ "$1" = --inventory ]; then echo '{"bundles": [{"bundle": "alpha"}]}'; exit 0; fi
                [ -z "$\(Lint.File.Single.Channel.selection.variable)" ] || exit 1
                [ "$\(Lint.Rule.Bundle.Baked.Channel.variable)" = alpha ] && exit 11
                """,
                named: "runner"
            )
            let evaluator = try script("exit 12", named: "evaluator")
            let values = [
                "SWIFT_LINTER_RUNNER": runner.string,
                Lint.Driver.Dispatch.Prebuilt.variable: evaluator.string,
            ]
            for (bundle, expected) in [("alpha", 11), ("beta", 12)] as [(Swift.String, Swift.Int32)] {
                _ = try write("\(Self.header)Lint.run(dependencies: []) { Lint.Rule.Bundle.\(bundle) }\n", to: "Lint.swift")
                let status = try withEnvironment(values) { try Lint.File.Single.dispatch(at: root, arguments: []) }
                #expect(status == expected)
            }
        }

        @Test(.hang)
        func `the selection a runner reads goes when its run ends`() throws {
            let runner = try script("grep -q one \"$\(Lint.File.Single.Channel.selection.variable)\" && exit 13", named: "runner")
            let status = try Lint.File.Single.Runner.run(
                binary: runner.string,
                consumerPackageRoot: root,
                arguments: [],
                selection: Lint.Manifest(disabled: ["one"]),
                bundle: "alpha",
                nonce: "run"
            )
            #expect(status == 13)
            let state = Lint.File.Single.State.directory(consumerPackageRoot: root)
            #expect(!File(state / "selection-manifest-run.json").stat.exists)
        }

        @Test(.hang)
        func `a runner that cannot start, or whose selection cannot be written, is refused`() throws {
            func run(selection: Lint.Manifest?, arguments: [Swift.String]) throws -> Swift.Int32 {
                try Lint.File.Single.Runner.run(
                    binary: "true",
                    consumerPackageRoot: root,
                    arguments: arguments,
                    selection: selection,
                    bundle: "alpha",
                    nonce: "run"
                )
            }
            #expect {
                try run(selection: nil, arguments: ["a\0b"])
            } throws: { error in
                guard case Lint.File.Single.Error.spawnFailed(self.root, let description) = error else { return false }
                return description.hasPrefix("standard-runner spawn failed")
            }
            _ = try write("a file, not a folder", to: ".swift-lint")
            #expect {
                try run(selection: Lint.Manifest(), arguments: [])
            } throws: { error in
                guard case Lint.File.Single.Error.materializationFailed(let reason) = error else { return false }
                return reason.hasPrefix("write selection manifest")
            }
        }

        @Test(
            .hang,
            arguments: [
                ("[]", "inventory object"),
                (#"{"rules": []}"#, "inventory object"),
                (#"{"bundles": [{"name": "alpha"}]}"#, "bundle entry"),
            ]
        )
        func `an inventory without bundles or their names is malformed`(inventory: Swift.String, expected: Swift.String) throws {
            let runner = try script("echo '\(inventory)'", named: "runner")
            #expect {
                try Lint.File.Single.Runner.inventory(binary: runner.string)
            } throws: { error in
                guard case Lint.File.Single.Error.inventoryFailed(runner.string, let description) = error else { return false }
                return description.hasPrefix("malformed inventory") && description.contains(expected)
            }
        }

        @Test(.hang)
        func `a runner that no process can name has no inventory`() {
            #expect {
                try Lint.File.Single.Runner.inventory(binary: "a\0b")
            } throws: { error in
                guard case Lint.File.Single.Error.inventoryFailed("a\0b", let description) = error else { return false }
                return description.hasPrefix("spawn failed")
            }
        }

        @Test(.hang)
        func `the parent manifest that the environment names becomes a configuration`() async {
            await #expect(processExitsWith: .success) {
                try `Lint.Driver.Process Tests`().`in its own process, the parent manifest that the environment names becomes a configuration`()
            }
        }

        private func `in its own process, the parent manifest that the environment names becomes a configuration`() throws {
            let manifest = try write(#"{"enabled":[],"disabled":["one"],"excluded":["Generated"]}"#, to: "parent.json")
            let configuration = try withEnvironment([Lint.File.Single.Channel.parent.variable: manifest.string]) {
                try Lint.File.Single.configuration(parentOf: [:])
            }
            #expect(configuration?.excluded == ["Generated"])
            #expect(configuration?.rules.disabled == ["one"])
        }
    }
#endif
