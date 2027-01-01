public import Lint_Place
public import SwiftSyntax

extension Lint.Source {

    public struct Index: Sendable, Equatable {

        public var valueGenerics: Swift::Set<Swift::String>

        public var associatedTypes: [Swift::String: Swift::Set<Swift::String>]

        public var conformances: [Swift::String: Swift::Set<Swift::String>]

        public var requirements: [Swift::String: Swift::Set<Swift::String>]

        public var refinements: [Swift::String: Swift::Set<Swift::String>]

        public var license: License

        public var imports: [Path::Path: [Import]]

        public var documents: Swift::Set<Swift::String>

        public var packages: Swift::Set<Swift::String>

        public var manifest: Swift::String?

        public var repository: Lint.Place.Repository?

        public var roots: Swift::Set<Swift::String>

        public var members: [Swift::String: Swift::Set<Swift::String>]

        public var kinds: [Swift::String: Swift::Set<Kind>]

        public var generics: [Swift::String: [Swift::String]]

        public var parameters: [Swift::String: Swift::Set<Swift::String>]

        public var classes: [Swift::String: Swift::Set<Swift::String>]

        public var overrides: [Swift::String: Swift::Set<Swift::String>]

        public var references: [Swift::String: Swift::Set<Swift::String>] = [:]

        public var environment = Environment()

        @inlinable
        public init(
            valueGenerics: Swift::Set<Swift::String> = [],
            associatedTypes: [Swift::String: Swift::Set<Swift::String>] = [:],
            conformances: [Swift::String: Swift::Set<Swift::String>] = [:],
            requirements: [Swift::String: Swift::Set<Swift::String>] = [:],
            refinements: [Swift::String: Swift::Set<Swift::String>] = [:],
            license: License = .unread,
            imports: [Path::Path: [Import]] = [:],
            documents: Swift::Set<Swift::String> = [],
            packages: Swift::Set<Swift::String> = [],
            manifest: Swift::String? = nil,
            repository: Lint.Place.Repository? = nil,
            roots: Swift::Set<Swift::String> = [],
            members: [Swift::String: Swift::Set<Swift::String>] = [:],
            kinds: [Swift::String: Swift::Set<Kind>] = [:],
            generics: [Swift::String: [Swift::String]] = [:],
            parameters: [Swift::String: Swift::Set<Swift::String>] = [:],
            classes: [Swift::String: Swift::Set<Swift::String>] = [:],
            overrides: [Swift::String: Swift::Set<Swift::String>] = [:]
        ) {
            self.valueGenerics = valueGenerics
            self.associatedTypes = associatedTypes
            self.conformances = conformances
            self.requirements = requirements
            self.refinements = refinements
            self.license = license
            self.imports = imports
            self.documents = documents
            self.packages = packages
            self.manifest = manifest
            self.repository = repository
            self.roots = roots
            self.members = members
            self.kinds = kinds
            self.generics = generics
            self.parameters = parameters
            self.classes = classes
            self.overrides = overrides
        }
    }
}

extension Lint.Source.Index {

    public static func collect(from tree: SourceFileSyntax) -> Self {
        let collector = Lint.Source.IndexCollector(viewMode: .sourceAccurate)
        collector.walk(tree)
        return collector.index
    }

    public static func collect(from tree: SourceFileSyntax, path: Path::Path) -> Self {
        var index = collect(from: tree)
        let collector = Lint.Source.ImportCollector(tree: tree)
        collector.walk(tree)
        index.imports[path] = collector.imports
        return index
    }

    public func imports(under directory: Lint.Filter.Prefix) -> [(path: Path::Path, import: Import)] {
        let prefix = directory.underlying.isEmpty ? "" : directory.underlying + "/"
        return imports.filter { $0.key.portable.hasPrefix(prefix) }.sorted { $0.key.portable < $1.key.portable }.flatMap { path, imports in
            imports.map { (path, $0) }
        }
    }

    public mutating func merge(_ other: Self) {
        valueGenerics.formUnion(other.valueGenerics)
        associatedTypes.merge(other.associatedTypes) { $0.union($1) }
        conformances.merge(other.conformances) { $0.union($1) }
        requirements.merge(other.requirements) { $0.union($1) }
        refinements.merge(other.refinements) { $0.union($1) }
        if license == .unread { license = other.license }
        imports.merge(other.imports) { $0 + $1 }
        documents.formUnion(other.documents)
        packages.formUnion(other.packages)
        manifest = manifest ?? other.manifest
        repository = repository ?? other.repository
        roots.formUnion(other.roots)
        members.merge(other.members) { $0.union($1) }
        kinds.merge(other.kinds) { $0.union($1) }
        generics.merge(other.generics) { $0.isEmpty ? $1 : $0 }
        parameters.merge(other.parameters) { $0.union($1) }
        classes.merge(other.classes) { $0.union($1) }
        overrides.merge(other.overrides) { $0.union($1) }
        environment.merge(other.environment)
        references.merge(other.references) { $0.union($1) }
    }

    public static func owner(of node: Syntax) -> Swift::String? {
        var components: [Swift::String] = []
        var current = node.parent
        while let candidate = current {
            if let decl = candidate.as(ExtensionDeclSyntax.self) {
                components.insert(spelling(of: decl.extendedType), at: 0)
                break
            } else if let decl = Lint.Scope.Declaration.type(candidate) {
                components.insert(decl.name.text, at: 0)
            } else if components.isEmpty,
                candidate.is(CodeBlockSyntax.self) || candidate.is(ClosureExprSyntax.self)
                    || candidate.is(AccessorBlockSyntax.self)
            {
                return nil
            }
            current = candidate.parent
        }
        return components.isEmpty ? nil : components.joined(separator: ".")
    }

    public func siblings(of node: Syntax, named name: Swift::String) -> Swift::Set<Swift::String> {
        guard let owner = Self.owner(of: node) else { return [] }
        return (members[owner] ?? []).subtracting([name])
    }

    public func protocols(of type: Swift::String) -> Swift::Set<Swift::String> {
        conformances[type] ?? conformances[Self.leaf(of: type)] ?? []
    }

    public func kinds(of type: Swift::String) -> Swift::Set<Kind> {
        kinds[type] ?? kinds[Self.leaf(of: type)] ?? []
    }

    public func generics(of type: Swift::String) -> [Swift::String] {
        generics[type] ?? generics[Self.leaf(of: type)] ?? []
    }

    public func isValueGeneric(_ type: Swift::String) -> Swift::Bool {
        valueGenerics.contains(type) || valueGenerics.contains(Self.leaf(of: type))
    }

    public func witnesses(
        associatedType name: Swift::String,
        on type: Swift::String
    ) -> Swift::Bool {
        protocols(reachableFrom: type).contains { associatedTypes[$0]?.contains(name) ?? false }
    }

    public func witnesses(
        requirement name: Swift::String,
        on type: Swift::String
    ) -> Swift::Bool {
        protocols(reachableFrom: type).contains { requirements[$0]?.contains(name) ?? false }
    }

    public func protocols(reachableFrom type: Swift::String) -> Swift::Set<Swift::String> {
        var pending = Swift::Array(protocols(of: type))
        var seen: Swift::Set<Swift::String> = []
        while let next = pending.popLast() {
            guard seen.insert(next).inserted else { continue }
            pending.append(contentsOf: conformances[next] ?? [])
        }
        return seen
    }

    @usableFromInline
    internal static func leaf(of type: Swift::String) -> Swift::String {
        guard let last = type.lastIndex(where: { $0 != "." }) else { return type }
        let path = type[...last]
        guard let dot = path.lastIndex(of: ".") else { return Swift::String(path) }
        return Swift::String(path[dot...].dropFirst())
    }

    @usableFromInline
    internal static func spelling(of type: TypeSyntax) -> Swift::String {
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            return identifier.name.text
        }
        if let member = type.as(MemberTypeSyntax.self) {
            return spelling(of: member.baseType) + "." + member.name.text
        }
        if let attributed = type.as(AttributedTypeSyntax.self) {
            return spelling(of: attributed.baseType)
        }
        return type.trimmedDescription
    }
}

extension Lint.Source.Index: Swift.Hashable {}
