import Lint_Place

#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Lint
    import Lint_Rule_Scope
    import SwiftParser
    import SwiftSyntax
    import Testing

    extension Allocations {
        @Test
        func `Lint.Rule.Scope.File.isDirectory(_:) makes a path value`() {
            // CEILING: the file system is asked with a path value, which owns a copy of the text.
            Self.record("Lint.Rule.Scope.File.isDirectory(_:)", expected: 1) {
                Benchmark.consume(Lint.Rule.Scope.File.isDirectory("a"))
            }
        }

        @Test
        func `Lint.Rule.Scope.File.isFile(_:) makes a path value`() {
            // CEILING: the file system is asked with a path value, which owns a copy of the text.
            Self.record("Lint.Rule.Scope.File.isFile(_:)", expected: 1) {
                Benchmark.consume(Lint.Rule.Scope.File.isFile("a"))
            }
        }

        @Test
        func `Lint.Rule.Scope.Index.init(tree:) makes its visitor`() {
            // CEILING: SwiftSyntax walks a tree only with a visitor, which is a class.
            let tree = Parser.parse(source: "")
            Self.record("Lint.Rule.Scope.Index.init(tree:)", expected: 1) {
                Benchmark.consume(Lint.Rule.Scope.Index(tree: tree))
            }
        }
    }
#endif
