public import Cardinal
public import Lint_Place

extension Lint.License {

    @frozen public struct Header: Sendable, Equatable {

        public let start: Cardinal

        public let count: Cardinal

        public let text: Swift::String

        @inlinable
        public init(start: Cardinal, count: Cardinal, text: Swift::String) {
            self.start = start
            self.count = count
            self.text = text
        }
    }
}

extension Lint.License.Header {

    public static func recognize(in source: Swift::String) -> Recognition {
        var rest: Swift::Substring? = Swift::Substring(source)
        var next: UInt = 0
        var blocks: [(start: UInt, lines: [Swift::Substring])] = []
        var current: (start: UInt, lines: [Swift::Substring])?
        var reachedCode = false
        var laterLicenseMarker = false

        while let remaining = rest {
            let index = next
            next += 1
            let line: Swift::Substring
            if let end = remaining.firstIndex(of: "\n") {
                line = remaining[..<end]
                rest = remaining[remaining.index(after: end)...]
            } else {
                line = remaining
                rest = nil
            }
            let trimmed = line.drop(while: { $0 == " " || $0 == "\t" })
            if index == 0, Self.isToolsDirective(trimmed) {
                blocks.append((index, [line]))
                continue
            }
            if !reachedCode, trimmed.hasPrefix("//") {
                if current == nil { current = (index, []) }
                current?.lines.append(line)
                continue
            }
            if !reachedCode, trimmed.isEmpty {
                if let block = current {
                    blocks.append(block)
                    current = nil
                }
                continue
            }
            if let block = current { blocks.append(block) }
            current = nil
            reachedCode = true
            if trimmed.hasPrefix("//") {
                let normalized = trimmed.lowercased()
                if normalized.contains("licensed under") || normalized.contains("copyright") {
                    laterLicenseMarker = true
                }
            }
        }
        if let block = current { blocks.append(block) }

        var recognized: Lint.License.Header?
        for block in blocks {
            let text = block.lines.joined(separator: "\n")
            let normalized = text.lowercased()
            let mentionsCopyright = normalized.contains("copyright")
            let mentionsGrant = normalized.contains("licensed under")
            let mentionsLicense =
                mentionsCopyright || mentionsGrant || normalized.contains("license")
            guard mentionsLicense else { continue }
            guard mentionsCopyright else { return .refused(.missingCopyright) }
            guard mentionsGrant else { return .refused(.missingLicenseGrant) }
            guard recognized == nil else { return .refused(.interleaved) }
            recognized = Lint.License.Header(
                start: Cardinal(block.start),
                count: Cardinal(UInt(block.lines.count)),
                text: text
            )
        }

        guard !laterLicenseMarker else { return .refused(.interleaved) }
        if let recognized { return .complete(recognized) }
        return .absent
    }

    fileprivate static func isToolsDirective(_ line: Swift::Substring) -> Swift::Bool {
        guard line.hasPrefix("//") else { return false }
        let rest = line.dropFirst(2).drop(while: { $0 == " " || $0 == "\t" })
        return rest.lowercased().hasPrefix("swift-tools-version:")
    }
}

extension Lint.License.Header {

    public func removing(from source: Swift::String) -> Swift::String? {
        let lines = source.split(separator: "\n", omittingEmptySubsequences: false)
        guard start <= Cardinal(UInt(lines.count)) else { return nil }
        let rest = lines.dropFirst(start)
        guard count <= Cardinal(UInt(rest.count)) else { return nil }
        var result = Swift::Array(lines.prefix(start))
        var suffix = rest.dropFirst(count)
        while suffix.first?.drop(while: { $0 == " " || $0 == "\t" }).isEmpty == true {
            suffix = suffix.dropFirst()
        }
        if !result.isEmpty, !suffix.isEmpty,
            result.last?.drop(while: { $0 == " " || $0 == "\t" }).isEmpty == false
        {
            result.append("")
        }
        result.append(contentsOf: suffix)
        return result.joined(separator: "\n")
    }
}

extension Lint.License.Header: Swift.Hashable {}
