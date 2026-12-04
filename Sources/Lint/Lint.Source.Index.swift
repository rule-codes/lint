public import SwiftSyntax

extension Lint.Source {

    public struct Index: Sendable, Equatable {

        /// The types that declare a value generic parameter, under their name and their qualified name.
        public var valueGenerics: Swift::Set<Swift::String>

        public var associatedTypes: [Swift::String: Swift::Set<Swift::String>]

        public var conformances: [Swift::String: Swift::Set<Swift::String>]

        /// The requirements of each protocol, under its name and, when nested, also under its qualified name.
        public var requirements: [Swift::String: Swift::Set<Swift::String>]

        /// The parents of each protocol as written (`Story.Painting.Place`), under its qualified name, so a refinement
        /// whose leaf is its parent's (`Fairytale.Place: Story.Painting.Place`) can be told from it.
        public var refinements: [Swift::String: Swift::Set<Swift::String>]

        public var license: License

        /// The `import` declarations of every package file, keyed by its package-relative path.
        public var imports: [Swift::String: [Import]]

        public var documents: Swift::Set<Swift::String>

        /// The package-relative folders that hold a package of their own: a nested `Package.swift`.
        public var packages: Swift::Set<Swift::String>

        /// Top-level nominal types and protocols declared across the indexed source files.
        public var roots: Swift::Set<Swift::String>

        /// The public and package functions and properties each type declares, in its body and in its extensions,
        /// under its qualified name as written (`Buffer.Ring`).
        public var members: [Swift::String: Swift::Set<Swift::String>]

        @inlinable
        public init(
            valueGenerics: Swift::Set<Swift::String> = [],
            associatedTypes: [Swift::String: Swift::Set<Swift::String>] = [:],
            conformances: [Swift::String: Swift::Set<Swift::String>] = [:],
            requirements: [Swift::String: Swift::Set<Swift::String>] = [:],
            refinements: [Swift::String: Swift::Set<Swift::String>] = [:],
            license: License = .unread,
            imports: [Swift::String: [Import]] = [:],
            documents: Swift::Set<Swift::String> = [],
            packages: Swift::Set<Swift::String> = [],
            roots: Swift::Set<Swift::String> = [],
            members: [Swift::String: Swift::Set<Swift::String>] = [:]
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
            self.roots = roots
            self.members = members
        }
    }
}

extension Lint.Source.Index {

    @available(*, deprecated, renamed: "valueGenerics")
    @inlinable
    public var valueGenericTypes: Swift::Set<Swift::String> {
        get { valueGenerics }
        set { valueGenerics = newValue }
    }

    @available(
        *,
        deprecated,
        renamed: "init(valueGenerics:associatedTypes:conformances:requirements:refinements:license:imports:documents:packages:roots:members:)"
    )
    @inlinable
    public init(
        valueGenericTypes: Swift::Set<Swift::String>,
        associatedTypes: [Swift::String: Swift::Set<Swift::String>] = [:],
        conformances: [Swift::String: Swift::Set<Swift::String>] = [:],
        requirements: [Swift::String: Swift::Set<Swift::String>] = [:],
        refinements: [Swift::String: Swift::Set<Swift::String>] = [:],
        license: License = .unread,
        imports: [Swift::String: [Import]] = [:],
        documents: Swift::Set<Swift::String> = [],
        packages: Swift::Set<Swift::String> = [],
        roots: Swift::Set<Swift::String> = [],
        members: [Swift::String: Swift::Set<Swift::String>] = [:]
    ) {
        self.init(
            valueGenerics: valueGenericTypes,
            associatedTypes: associatedTypes,
            conformances: conformances,
            requirements: requirements,
            refinements: refinements,
            license: license,
            imports: imports,
            documents: documents,
            packages: packages,
            roots: roots,
            members: members
        )
    }
}

extension Lint.Source.Index {

    public static func collect(from tree: SourceFileSyntax) -> Self {
        let collector = Lint.Source.IndexCollector(viewMode: .sourceAccurate)
        collector.walk(tree)
        return collector.index
    }

    /// The facts of `tree`, plus its imports recorded under `path`.
    // swift-linter:disable:next raw concept
    // REASON: A package-relative key whose empty value means the root; Path refuses empty text, and this is compared by prefix, never opened.
    public static func collect(from tree: SourceFileSyntax, path: Swift::String) -> Self {
        var index = collect(from: tree)
        let collector = Lint.Source.ImportCollector(tree: tree)
        collector.walk(tree)
        index.imports[path] = collector.imports
        return index
    }

    /// The imports of every file under `directory`, a package-relative path without a trailing
    /// separator; the empty path is the package root.
    // swift-linter:disable:next raw concept
    // REASON: A package-relative key whose empty value means the root; Path refuses empty text, and this is compared by prefix, never opened.
    public func imports(under directory: Swift::String) -> [(path: Swift::String, import: Import)] {
        let prefix = directory.isEmpty ? "" : directory + "/"
        return imports.keys.sorted().filter { $0.hasPrefix(prefix) }.flatMap { path in
            (imports[path] ?? []).map { (path, $0) }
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
        roots.formUnion(other.roots)
        members.merge(other.members) { $0.union($1) }
    }

    /// The qualified name, as written, of the type that declares `node` as a direct member: the key of `members`.
    /// Nil for a declaration at the top level or inside a body.
    public static func owner(of node: Syntax) -> Swift::String? {
        var components: [Swift::String] = []
        var current = node.parent
        while let candidate = current {
            if let decl = candidate.as(ExtensionDeclSyntax.self) {
                components.insert(spelling(of: decl.extendedType), at: 0)
                break
            } else if let decl = candidate.as(StructDeclSyntax.self) {
                components.insert(decl.name.text, at: 0)
            } else if let decl = candidate.as(EnumDeclSyntax.self) {
                components.insert(decl.name.text, at: 0)
            } else if let decl = candidate.as(ClassDeclSyntax.self) {
                components.insert(decl.name.text, at: 0)
            } else if let decl = candidate.as(ActorDeclSyntax.self) {
                components.insert(decl.name.text, at: 0)
            } else if let decl = candidate.as(ProtocolDeclSyntax.self) {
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

    /// The other public and package members of the type that declares `node`.
    public func siblings(of node: Syntax, named name: Swift::String) -> Swift::Set<Swift::String> {
        guard let owner = Self.owner(of: node) else { return [] }
        return (members[owner] ?? []).subtracting([name])
    }

    public func protocols(of type: Swift::String) -> Swift::Set<Swift::String> {
        conformances[type] ?? conformances[Self.leaf(of: type)] ?? []
    }

    public func isValueGeneric(_ type: Swift::String) -> Swift::Bool {
        valueGenerics.contains(type) || valueGenerics.contains(Self.leaf(of: type))
    }

    /// Whether one of the protocols `type` reaches declares an associated type `name`.
    public func witnesses(
        associatedType name: Swift::String,
        on type: Swift::String
    ) -> Swift::Bool {
        protocols(reachableFrom: type).contains { associatedTypes[$0]?.contains(name) ?? false }
    }

    @available(*, deprecated, renamed: "witnesses(associatedType:on:)")
    public func witnessesAssociatedType(
        named name: Swift::String,
        on type: Swift::String
    ) -> Swift::Bool {
        witnesses(associatedType: name, on: type)
    }

    /// Whether one of the protocols `type` reaches requires a member `name`.
    public func witnesses(
        requirement name: Swift::String,
        on type: Swift::String
    ) -> Swift::Bool {
        protocols(reachableFrom: type).contains { requirements[$0]?.contains(name) ?? false }
    }

    @available(*, deprecated, renamed: "witnesses(requirement:on:)")
    public func witnessesRequirement(
        named name: Swift::String,
        on type: Swift::String
    ) -> Swift::Bool {
        witnesses(requirement: name, on: type)
    }

    /// The protocols `type` conforms to, directly or through the protocols they refine.
    public func protocols(reachableFrom type: Swift::String) -> Swift::Set<Swift::String> {
        var pending = Swift::Array(protocols(of: type))
        var seen: Swift::Set<Swift::String> = []
        while let next = pending.popLast() {
            guard seen.insert(next).inserted else { continue }
            pending.append(contentsOf: conformances[next] ?? [])
        }
        return seen
    }

    @available(*, deprecated, renamed: "protocols(reachableFrom:)")
    public func reachableProtocols(of type: Swift::String) -> Swift::Set<Swift::String> {
        protocols(reachableFrom: type)
    }

    @usableFromInline
    internal static func leaf(of type: Swift::String) -> Swift::String {
        type.split(separator: ".").last.map(Swift::String.init) ?? type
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
