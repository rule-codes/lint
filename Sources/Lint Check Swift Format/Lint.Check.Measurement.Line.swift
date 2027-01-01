#if Check
    internal import Path

    extension Lint.Check.Measurement {
        struct Line {
            let file: Path::Path
            let line: Swift.Int
            let column: Swift.Int
            let severity: Swift.String
            let message: Swift.String
        }
    }

    extension Lint.Check.Measurement.Line {
        init?(_ text: Swift.String) {
            var start = text.startIndex
            while let colon = text[start...].firstIndex(of: ":") {
                let rest = text[text.index(after: colon)...].split(separator: ":", maxSplits: 3, omittingEmptySubsequences: false)
                if rest.count == 4, let line = Swift.Int(rest[0]), let column = Swift.Int(rest[1]) {
                    guard let file = Path::Path(checking: Swift.String(text[..<colon])) else { return nil }
                    self.init(file: file, line: line, column: column, severity: Self.trimmed(rest[2]), message: Self.trimmed(rest[3]))
                    return
                }
                start = text.index(after: colon)
            }
            return nil
        }

        var isOpen: Swift.Bool {
            let head = message.prefix { $0 != "\n" }
            let quotes = head.count { $0 == "'" }
            return quotes > 0 && (quotes % 2 == 1 || head.last != "'")
        }

        var isUnterminated: Swift.Bool { isOpen && !message.drop { $0 != "\n" }.contains("'") }

        var isHeader: Swift.Bool { message.first == "[" }

        var isContext: Swift.Bool { ["note", "warning"].contains(severity) && !isHeader }

        static func trimmed(_ text: Swift.Substring) -> Swift.String {
            Swift.String(text.drop { $0 == " " || $0 == "\t" })
        }
    }
#endif
