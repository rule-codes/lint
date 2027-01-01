#if Check
    public import Byte
    public import Git
    public import Lint_Place

    extension Lint.Check.Repair {
        public struct Operation: Hashable, Sendable {
            public let edit: Lint.Rule.Repair.Edit<Git.Path, [Byte]>
            public let expected: Swift.String?

            private init(edit: Lint.Rule.Repair.Edit<Git.Path, [Byte]>, expected: Swift.String?) {
                self.edit = edit
                self.expected = expected
            }
        }
    }

    extension Lint.Check.Repair.Operation {
        public static func rewrite(path: Git.Path, expected: Swift.String, replacement: [Byte]) -> Self {
            .init(edit: .rewrite(path: path, contents: replacement), expected: expected)
        }

        public static func create(path: Git.Path, contents: [Byte]) -> Self {
            .init(edit: .create(path: path, contents: contents), expected: nil)
        }

        public static func move(from: Git.Path, to: Git.Path, expected: Swift.String) -> Self {
            .init(edit: .move(from: from, to: to), expected: expected)
        }

        public static func delete(path: Git.Path, expected: Swift.String) -> Self {
            .init(edit: .delete(path: path), expected: expected)
        }
    }
#endif
