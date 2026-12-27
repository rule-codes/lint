#if Runner
    import Testing

    @testable import Lint_Engine

    enum `Lint.Runner.Command Tests` {}

    extension `Lint.Runner.Command Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Runner.Command Tests`.Test.Unit {
        @Test
        func `inventory alone is the inventory command`() throws {
            #expect(try Lint.Runner.Command.parse(["--inventory"]) == .inventory)
        }

        @Test
        func `profile with a profile and a path is the profile command`() throws {
            #expect(
                try Lint.Runner.Command.parse(["--profile", "gamma.json", "/tmp/empty"])
                    == .profile(path: "gamma.json", paths: ["/tmp/empty"])
            )
        }

        @Test
        func `plain paths are linted`() throws {
            #expect(
                try Lint.Runner.Command.parse(["Sources", "Tests/Fixtures"])
                    == .lint(paths: ["Sources", "Tests/Fixtures"])
            )
        }

        @Test
        func `profile-check is rejected as an unknown option before any linting`() {
            #expect(throws: Lint.Runner.Command.Error.unknownOption("--profile-check")) {
                try Lint.Runner.Command.parse(["--profile-check", "gamma.json"])
            }
        }

        @Test
        func `an unknown option is rejected`() {
            #expect(throws: Lint.Runner.Command.Error.unknownOption("--bogus")) {
                try Lint.Runner.Command.parse(["--bogus"])
            }
        }
    }

    extension `Lint.Runner.Command Tests`.Test.`Edge Case` {
        @Test
        func `no arguments lint the current directory`() throws {
            #expect(try Lint.Runner.Command.parse([]) == .lint(paths: []))
        }

        @Test
        func `profile without a path is a usage error`() {
            #expect(
                throws: Lint.Runner.Command.Error.usage(
                    "profile invocation requires --profile <profile.json> <path> ..."
                )
            ) {
                try Lint.Runner.Command.parse(["--profile", "gamma.json"])
            }
        }

        @Test
        func `inventory with further arguments is a usage error`() {
            #expect(throws: Lint.Runner.Command.Error.usage("--inventory takes no further arguments")) {
                try Lint.Runner.Command.parse(["--inventory", "Sources"])
            }
        }

        @Test
        func `a path after a leading path is never read as an option`() throws {
            #expect(
                try Lint.Runner.Command.parse(["Sources", "--bogus"]) == .lint(paths: ["Sources", "--bogus"])
            )
        }
    }
#endif
