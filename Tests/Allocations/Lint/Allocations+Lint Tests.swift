import Lint_Place

#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Lint
    import SwiftParser
    import SwiftSyntax
    import Testing

    extension Allocations {
        @Test
        func `Lint.Driver.Nested.detect(at:) builds one path`() {
            // CEILING: asking the file system takes the text of the manifest's location and a path value of it.
            Self.record("Lint.Driver.Nested.detect(at:)", expected: 2) {
                Benchmark.consume(Lint.Driver.Nested.detect(at: "root"))
            }
        }

        @Test
        func `Lint.Driver.Nested.dispatch(at:arguments:executable:) refuses an empty root`() {
            // CEILING: a run spawns a process, whose allocations grow with the environment, so the refusal is counted.
            Self.record("Lint.Driver.Nested.dispatch(at:arguments:executable:)", expected: 0) {
                do throws(Lint.Driver.Nested.Error) {
                    Benchmark.consume(try Lint.Driver.Nested.dispatch(at: "", arguments: []))
                } catch {
                    Benchmark.consume(error)
                }
            }
        }

        @Test
        func `Lint.File.Single.Classifier.classify(source:baked:) parses the source`() {
            // CEILING: every allocation is the parse of the source, whose tree the classification reads.
            Self.record("Lint.File.Single.Classifier.classify(source:baked:)", expected: 14) {
                Benchmark.consume(Lint.File.Single.Classifier.classify(source: "a", baked: nil))
            }
        }

        @Test
        func `Lint.Manifest.Coder.serialize(_:into:) writes into the caller's buffer`() {
            let coder = Lint.Manifest.Coder()
            let manifest = Lint.Manifest()
            var buffer: Lint.Manifest.Coder.Buffer = []
            buffer.reserveCapacity(128)
            Self.record("Lint.Manifest.Coder.serialize(_:into:)", expected: 0) {
                buffer.removeAll(keepingCapacity: true)
                do {
                    try coder.serialize(manifest, into: &buffer)
                } catch {
                }
            }
            Benchmark.consume(buffer)
        }

        @Test
        func `Lint.Source.Index.collect(from:) makes its visitor`() {
            // CEILING: SwiftSyntax walks a tree only with a visitor, which is a class.
            let tree = Parser.parse(source: "")
            Self.record("Lint.Source.Index.collect(from:)", expected: 1) {
                Benchmark.consume(Lint.Source.Index.collect(from: tree))
            }
        }
    }
#endif
