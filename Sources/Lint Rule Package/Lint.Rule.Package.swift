#if Rule
    package import Lint_Place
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
            var address = location[...]
            while let mark = address.firstIndex(where: { $0 == "@" || $0 == "/" }), address[mark] == "@" { address = address[mark...].dropFirst() }
            guard let mark = address.firstIndex(where: { $0 == ":" || $0 == "/" }), address[mark] == ":" else { return Swift::String(address) }
            return Swift::String(address[..<mark]) + "/" + address[mark...].dropFirst()
        }

        package static func identity(location spelling: Swift::String) -> Swift::String {
            let canonical = Self.canonical(location: spelling)
            return canonical.split(separator: "/").last.map(Swift::String.init) ?? canonical
        }

        package static func pins(
            _ text: Swift::String
        ) -> [Swift::String: Swift::String] {
            var strings: [(value: Swift::String, isKey: Swift::Bool)] = []
            var rest = text.utf8[...]
            while let quote = rest.firstIndex(of: UInt8(ascii: "\"")) {
                rest = rest[quote...].dropFirst()
                var value: [UInt8] = []
                while let byte = rest.popFirst(), byte != UInt8(ascii: "\"") {
                    value.append(byte == UInt8(ascii: "\\") ? rest.popFirst() ?? byte : byte)
                }
                let next = rest.drop(while: { " \t\r\n".utf8.contains($0) }).first
                strings.append((Swift::String(decoding: value, as: UTF8.self), next == UInt8(ascii: ":")))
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

        package static func conflicts(source: borrowing Lint.Source.Parsed) -> [Lint.Rule.Site] {
            let pinned = Self.pinned(source: source)
            return pinned.isEmpty ? Self.twice(source: source) : pinned
        }

        static func pinned(source: borrowing Lint.Source.Parsed) -> [Lint.Rule.Site] {
            let runPath = Swift::String(describing: source.path)
            guard runPath == "Package.swift" || runPath.hasSuffix("/Package.swift") else { return [] }

            let filePath = source.file.name.id
            guard filePath.hasSuffix("/Package.swift") else { return [] }
            let root = Swift::String(filePath.dropLast("/Package.swift".count))
            guard let resolved = Lint.Rule.Scope.File.text(at: root + "/Package.resolved") else { return [] }
            let pins = Self.pins(resolved)
            guard !pins.isEmpty else { return [] }

            let rootVisitor = PackageConflictingDependencyURLVisitor()
            rootVisitor.walk(source.tree)

            typealias Spelling = (url: Swift::String, line: Swift::Int, position: AbsolutePosition)
            let rootSpellings: [Spelling] = rootVisitor.urls.map { dependency in
                (dependency.url, source.converter.location(for: dependency.position).line, dependency.position)
            }
            var manifests: [(relative: Swift::String, identity: Swift::String?, model: Lint.Rule.Package.Manifest, urls: [Spelling])] = [
                ("Package.swift", nil, Lint.Rule.Package.Manifest(source.tree), rootSpellings)
            ]

            var directories: [Swift::String: Swift::String] = [:]
            for name in Lint.Rule.Scope.File.entries(at: root + "/.build/checkouts") {
                directories[name.lowercased()] = name
            }
            for (identity, location) in pins.sorted(by: { $0.key < $1.key }) {
                let candidates = [Self.identity(location: location), identity]
                guard let directory = candidates.lazy.compactMap({ directories[$0] }).first else { continue }
                let relative = ".build/checkouts/" + directory + "/Package.swift"
                guard let text = Lint.Rule.Scope.File.text(at: root + "/" + relative) else { continue }
                let tree = Parser.parse(source: text)
                let converter = SourceLocationConverter(fileName: relative, tree: tree)
                let visitor = PackageConflictingDependencyURLVisitor()
                visitor.walk(tree)
                let spellings: [Spelling] = visitor.urls.map { dependency in
                    (dependency.url, converter.location(for: dependency.position).line, dependency.position)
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

            var sites: [Lint.Rule.Site] = []
            for (index, manifest) in manifests.enumerated() {
                for dependency in manifest.urls {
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
                    var values = ["identity": identity, "pinned": pinned, "url": dependency.url]
                    if index == 0 {
                        sites.append(Lint.Rule.Site(at: dependency.position, case: "pinned, spelled here", values))
                    } else {
                        values["manifest"] = manifest.relative
                        values["line"] = "\(dependency.line)"
                        let position = rootPositions[identity] ?? source.tree.positionAfterSkippingLeadingTrivia
                        sites.append(Lint.Rule.Site(at: position, case: "pinned, spelled in a dependency", values))
                    }
                }
            }
            return sites
        }
    }

    extension Lint.Rule.Package {
        static func twice(source: borrowing Lint.Source.Parsed) -> [Lint.Rule.Site] {
            let visitor = PackageConflictingDependencyURLVisitor()
            visitor.walk(source.tree)
            var first: [Swift::String: Swift::String] = [:]
            var sites: [Lint.Rule.Site] = []
            for dependency in visitor.urls {
                let identity = Self.identity(location: dependency.url)
                guard let earlier = first[identity] else {
                    first[identity] = dependency.url
                    continue
                }
                guard Self.canonical(location: earlier) != Self.canonical(location: dependency.url) else { continue }
                sites.append(
                    Lint.Rule.Site(
                        at: dependency.position,
                        case: "spelled twice",
                        ["identity": identity, "first": earlier, "second": dependency.url]
                    )
                )
            }
            return sites
        }
    }
#endif
