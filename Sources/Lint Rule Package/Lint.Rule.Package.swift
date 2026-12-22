#if Rule
    internal import File_System
    package import Lint
    internal import Lint_Rule_Scope
    internal import SwiftParser
    internal import SwiftSyntax

    extension Lint.Rule {

        package enum Package {}
    }

    extension Lint.Rule.Package {

        package static func canonical(location spelling: Swift::String) -> Swift::String {
            var location = spelling.lowercased()
            while location.hasSuffix("/") { location.removeLast() }
            if location.hasSuffix(".git") { location.removeLast(4) }
            while location.hasSuffix("/") { location.removeLast() }
            if let scheme = location.firstRange(of: "://") {
                location = Swift::String(location[scheme.upperBound...])
            }
            let host = location.prefix(while: { $0 != "/" })
            if let at = host.lastIndex(of: "@") {
                location = Swift::String(location[location.index(after: at)...])
            }
            if let colon = location.prefix(while: { $0 != "/" }).firstIndex(of: ":") {
                location.replaceSubrange(colon...colon, with: "/")
            }
            return location
        }

        package static func identity(location spelling: Swift::String) -> Swift::String {
            let canonical = Self.canonical(location: spelling)
            return canonical.split(separator: "/").last.map(Swift::String.init) ?? canonical
        }

        package static func pins(
            _ text: Swift::String
        ) -> [Swift::String: Swift::String] {
            let characters = Swift::Array(text)
            var strings: [(value: Swift::String, isKey: Swift::Bool)] = []
            var index = 0
            while index < characters.count {
                guard characters[index] == "\"" else {
                    index += 1
                    continue
                }
                index += 1
                var value = ""
                while index < characters.count, characters[index] != "\"" {
                    if characters[index] == "\\", index + 1 < characters.count { index += 1 }
                    value.append(characters[index])
                    index += 1
                }
                index += 1
                var next = index
                while next < characters.count, characters[next].isWhitespace { next += 1 }
                strings.append((value, next < characters.count && characters[next] == ":"))
            }

            var pins: [Swift::String: Swift::String] = [:]
            var identity: Swift::String?
            var position = 0
            while position + 1 < strings.count {
                let key = strings[position]
                let value = strings[position + 1]
                guard key.isKey, !value.isKey else {
                    position += 1
                    continue
                }
                switch key.value {
                case "identity":
                    identity = value.value

                case "location":
                    if let pinned = identity { pins[pinned] = value.value }
                    identity = nil

                case "repositoryURL":
                    pins[Self.identity(location: value.value)] = value.value

                default:
                    break
                }
                position += 2
            }
            return pins
        }

        package static func conflicts(
            source: borrowing Lint.Source.Parsed,
            severity: Diagnostic.Severity
        ) -> [Diagnostic.Record] {
            let pinned = Self.pinned(source: source, severity: severity)
            return pinned.isEmpty ? Self.twice(source: source, severity: severity) : pinned
        }

        static func pinned(
            source: borrowing Lint.Source.Parsed,
            severity: Diagnostic.Severity
        ) -> [Diagnostic.Record] {

            let runPath = Swift::String(describing: source.path)
            guard runPath == "Package.swift" || runPath.hasSuffix("/Package.swift") else { return [] }

            let filePath = source.file.name.path
            guard filePath.hasSuffix("/Package.swift") else { return [] }
            let root = Swift::String(filePath.dropLast("/Package.swift".count))
            guard let resolved = Lint.Rule.Scope.File.text(at: root + "/Package.resolved") else { return [] }
            let pins = Self.pins(resolved)
            guard !pins.isEmpty else { return [] }

            let rootVisitor = PackageConflictingDependencyURLVisitor()
            rootVisitor.walk(source.tree)

            typealias Spelling = (url: Swift::String, line: Swift::Int)
            let rootSpellings: [Spelling] = rootVisitor.urls.map { dependency in
                (dependency.url, source.converter.location(for: dependency.position).line)
            }
            var manifests: [(relative: Swift::String, identity: Swift::String?, model: Lint.Rule.Package.Manifest, urls: [Spelling])] = [
                ("Package.swift", nil, Lint.Rule.Package.Manifest(source.tree), rootSpellings)
            ]

            var directories: [Swift::String: Swift::String] = [:]
            do {
                let checkouts = try File.Directory(validating: root + "/.build/checkouts")
                for name in Lint.Rule.Scope.File.entries(in: checkouts) {
                    directories[name.lowercased()] = name
                }
            } catch {
                directories = [:]
            }
            for identity in pins.keys.sorted() {
                guard let location = pins[identity] else { continue }
                let candidates = [Self.identity(location: location), identity]
                guard let directory = candidates.lazy.compactMap({ directories[$0] }).first else { continue }
                let relative = ".build/checkouts/" + directory + "/Package.swift"
                guard let text = Lint.Rule.Scope.File.text(at: root + "/" + relative) else { continue }
                let tree = Parser.parse(source: text)
                let converter = SourceLocationConverter(fileName: relative, tree: tree)
                let visitor = PackageConflictingDependencyURLVisitor()
                visitor.walk(tree)
                let spellings: [Spelling] = visitor.urls.map { dependency in
                    (dependency.url, converter.location(for: dependency.position).line)
                }
                manifests.append((relative, identity, Lint.Rule.Package.Manifest(tree), spellings))
            }

            var requests: [Swift::String: [Lint.Rule.Package.Manifest.Request]] = [:]
            for manifest in manifests {
                for (identity, request) in manifest.model.requests { requests[identity, default: []].append(request) }
            }

            var rootPositions: [Swift::String: AbsolutePosition] = [:]
            for (location, position) in rootVisitor.urls {
                let identity = Self.identity(location: location)
                if rootPositions[identity] == nil { rootPositions[identity] = position }
            }

            var records: [Diagnostic.Record] = []
            for (index, manifest) in manifests.enumerated() {
                for (offset, dependency) in manifest.urls.enumerated() {
                    let identity = Self.identity(location: dependency.url)
                    guard let pinned = pins[identity],
                        Self.canonical(location: dependency.url)
                            != Self.canonical(location: pinned)
                    else { continue }
                    if let owner = manifest.identity,
                        manifest.model.loads(identity, enabled: manifest.model.enabled(requests[owner] ?? [])) == false
                    {
                        continue
                    }
                    let position: AbsolutePosition
                    let spelledBy: Swift::String
                    if index == 0 {
                        position = rootVisitor.urls[offset].position
                        spelledBy = "this manifest spells it"
                    } else {
                        position = rootPositions[identity] ?? source.tree.positionAfterSkippingLeadingTrivia
                        spelledBy = "`\(manifest.relative):\(dependency.line)` spells it"
                    }
                    let location = source.converter.location(for: position)
                    records.append(
                        Diagnostic.Record(
                            location: Source.Location(
                                fileID: source.file.name.id,
                                filePath: source.file.name.path,
                                line: Text.Line.Number(UInt(location.line)),
                                column: Text.Line.Column(_unchecked: Cardinal(UInt(location.column)))
                            ),
                            severity: severity,
                            identifier: "conflicting dependency url",
                            message: Self.conflict + " `\(identity)` is pinned at `\(pinned)`, but \(spelledBy) "
                                + "`\(dependency.url)`; spell it one way in every manifest of the graph, or move the pin "
                                + "of the package that spells it differently."
                        )
                    )
                }
            }
            return records
        }
    }

    extension Lint.Rule.Package {
        static let conflict: Swift::String =
            "[conflicting dependency url]: one package has one spelling in every manifest of a graph; two spellings make "
            + "SwiftPM walk every dependency path to reconcile them."

        static func twice(source: borrowing Lint.Source.Parsed, severity: Diagnostic.Severity) -> [Diagnostic.Record] {
            let visitor = PackageConflictingDependencyURLVisitor()
            visitor.walk(source.tree)
            var first: [Swift::String: Swift::String] = [:]
            var records: [Diagnostic.Record] = []
            for dependency in visitor.urls {
                let identity = Self.identity(location: dependency.url)
                guard let earlier = first[identity] else {
                    first[identity] = dependency.url
                    continue
                }
                guard Self.canonical(location: earlier) != Self.canonical(location: dependency.url) else { continue }
                let location = source.converter.location(for: dependency.position)
                records.append(
                    Diagnostic.Record(
                        location: Source.Location(
                            fileID: source.file.name.id,
                            filePath: source.file.name.path,
                            line: Text.Line.Number(UInt(location.line)),
                            column: Text.Line.Column(_unchecked: Cardinal(UInt(location.column)))
                        ),
                        severity: severity,
                        identifier: "conflicting dependency url",
                        message: Self.conflict + " This manifest spells `\(identity)` as `\(earlier)` and as "
                            + "`\(dependency.url)`; keep one."
                    )
                )
            }
            return records
        }
    }
#endif
