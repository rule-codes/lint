#if Check
    public import Byte
    public import Git
    extension Lint.Check.Subject {
        public func linted(generated: Swift.Set<Git.Path>) -> [Git.Path] {
            paths(of: .swift).filter { path in
                !generated.contains(path) && !Self.isWalkerExcluded(path)
            }
        }

        private static let walkerExcludedDirectories: Swift.Set<Swift.Substring> = [
            ".build", ".swiftpm", ".benchmarks", "DerivedData", "Carthage", "Pods",
        ]

        private static func isWalkerExcluded(_ path: Git.Path) -> Swift.Bool {
            path.components.dropLast().contains { component in
                walkerExcludedDirectories.contains(component) || component.hasSuffix(".docc")
            }
        }

        public static func isGenerated(_ bytes: [Byte]) -> Swift.Bool {
            var rest = bytes[...]
            if rest.starts(with: [Byte(0xEF), Byte(0xBB), Byte(0xBF)]) { rest = rest.dropFirst(3) }
            if rest.starts(with: [Byte](utf8: "#!")) { rest = rest.drop { $0 != newline } }
            while true {
                rest = rest.drop { $0 == Byte(0x20) || (0x09...0x0D).contains($0.bitPattern) }
                guard rest.first == slash else { return false }
                let comment = rest.dropFirst()
                if comment.first == slash {
                    let text = comment.prefix { $0 != newline && $0 != carriageReturn }
                    if text.count == directive.count, text.elementsEqual(directive) { return true }
                    rest = comment.dropFirst(text.count)
                } else if comment.first == star {
                    rest = afterBlockComment(comment.dropFirst())
                } else {
                    return false
                }
            }
        }

        private static func afterBlockComment(_ text: Swift.ArraySlice<Byte>) -> Swift.ArraySlice<Byte> {
            var rest = text
            var depth = 1
            while depth > 0, let byte = rest.popFirst() {
                if byte == slash, rest.first == star {
                    depth &+= 1
                    rest = rest.dropFirst()
                } else if byte == star, rest.first == slash {
                    depth -= 1
                    rest = rest.dropFirst()
                }
            }
            return rest
        }

        private static let directive = [Byte](utf8: "/ swift-format-ignore-file")
        private static let newline = Byte(0x0A)
        private static let carriageReturn = Byte(0x0D)
        private static let slash = Byte(0x2F)
        private static let star = Byte(0x2A)
    }
#endif
