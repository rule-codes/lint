#if Command
    import Command
    import Lint_Place

    await Command.main(Lint.CLI.self, initial: Lint.CLI())
#else
    fatalError("swift-linter was built without its command: build it with --traits Command")
#endif
