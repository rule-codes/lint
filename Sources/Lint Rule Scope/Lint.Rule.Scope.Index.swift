#if Rule
    public import Lint_Place
    internal import File_System
    public import Lint
    internal import SwiftParser
    public import SwiftSyntax
    internal import Synchronization

    extension Lint.Rule.Scope {

        @frozen public struct Index: Sendable, Hashable {

            public var views: Swift::Set<Swift::String> = []

            public var representables: Swift::Set<Swift::String> = []

            public var observables: Swift::Set<Swift::String> = []

            public var features: Swift::Set<Swift::String> = []

            public init() {}
        }
    }

    extension Lint.Rule.Scope.Index {

        public static let protocols: (view: Swift::Set<Swift::String>, representable: Swift::Set<Swift::String>) = (
            view: [
                "View", "ViewModifier", "ButtonStyle", "PrimitiveButtonStyle", "DisclosureGroupStyle", "ToggleStyle",
                "LabelStyle", "LabeledContentStyle", "GroupBoxStyle", "MenuStyle", "ProgressViewStyle", "ControlGroupStyle",
            ],
            representable: ["UIViewRepresentable", "NSViewRepresentable"]
        )

        public static let macros: Swift::Set<Swift::String> = ["View"]

        public mutating func merge(_ other: Self) {
            views.formUnion(other.views)
            representables.formUnion(other.representables)
            observables.formUnion(other.observables)
            features.formUnion(other.features)
        }

        public init(tree: SourceFileSyntax) {
            let collector = Collector()
            collector.walk(tree)
            self = collector.index
        }

        public static func matches(
            _ name: Swift::String,
            in names: Swift::Set<Swift::String>
        ) -> Swift::Bool {
            if names.contains(name) { return true }
            for candidate in names {
                if candidate.hasSuffix("." + name) || name.hasSuffix("." + candidate) {
                    return true
                }
            }
            return false
        }

        public static func of(_ source: borrowing Lint.Source.Parsed) -> Self {
            var index = Self(tree: source.tree)
            if let root = Lint.Rule.Scope.File.root(of: source) {
                index.merge(cached(root: root))
            }
            return index
        }

        // SAFETY: a lock, not an actor, because synchronous lint rule checks running in parallel over files read this per-root scope index cache.
        fileprivate static let cache = Mutex<[Swift::String: Lint.Rule.Scope.Index]>([:])

        fileprivate static func cached(root: Swift::String) -> Self {
            if let hit = cache.withLock({ $0[root] }) { return hit }
            var index = Self()
            let directory: File.Directory
            do {
                directory = try File.Directory(validating: root)
            } catch {
                return index
            }
            for path in Lint.Rule.Scope.File.sources(under: directory) {
                guard let text = Lint.Rule.Scope.File.text(at: path) else { continue }
                index.merge(Self(tree: Parser.parse(source: text)))
            }
            cache.withLock { $0[root] = index }
            return index
        }
    }

    extension Lint.Rule.Scope.Index {

        public static func conforms(
            _ clause: InheritanceClauseSyntax?,
            to protocols: Swift::Set<Swift::String>
        ) -> Swift::Bool {
            guard let clause else { return false }
            for inherited in clause.inheritedTypes {
                let type = inherited.type
                if let identifier = type.as(IdentifierTypeSyntax.self),
                    protocols.contains(identifier.name.text)
                {
                    return true
                }
                if let member = type.as(MemberTypeSyntax.self),
                    protocols.contains(member.name.text),
                    member.baseType.trimmedDescription == "SwiftUI"
                {
                    return true
                }
            }
            return false
        }

        public static func attributed(
            _ attributes: AttributeListSyntax,
            _ names: Swift::Set<Swift::String>
        ) -> Swift::Bool {
            for element in attributes {
                guard let attribute = element.as(AttributeSyntax.self) else { continue }
                let name = Lint.Scope.Declaration.leaf(attribute.attributeName)
                if names.contains(name) { return true }
            }
            return false
        }
    }

    extension Lint.Rule.Scope.Index {

        fileprivate final class Collector: SyntaxVisitor {
            var index = Lint.Rule.Scope.Index()

            init() {
                super.init(viewMode: .sourceAccurate)
            }

            func record(
                _ node: some DeclSyntaxProtocol,
                inheritance: InheritanceClauseSyntax?,
                attributes: AttributeListSyntax,
                isClass: Swift::Bool
            ) {
                guard let name = Lint.Scope.Declaration.qualified(type: Syntax(node)) else { return }
                if Lint.Rule.Scope.Index.conforms(inheritance, to: Lint.Rule.Scope.Index.protocols.view)
                    || Lint.Rule.Scope.Index.attributed(attributes, Lint.Rule.Scope.Index.macros)
                {
                    index.views.insert(name)
                }
                if Lint.Rule.Scope.Index.conforms(inheritance, to: Lint.Rule.Scope.Index.protocols.representable) {
                    index.representables.insert(name)
                }
                if isClass, Lint.Rule.Scope.Index.attributed(attributes, ["Observable"]) {
                    index.observables.insert(name)
                }
                if Lint.Rule.Scope.Index.attributed(attributes, ["Feature"]) {
                    index.features.insert(name)
                }
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                record(node, inheritance: node.inheritanceClause, attributes: node.attributes, isClass: false)
                return .visitChildren
            }

            override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
                record(node, inheritance: node.inheritanceClause, attributes: node.attributes, isClass: true)
                return .visitChildren
            }

            override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
                record(node, inheritance: node.inheritanceClause, attributes: node.attributes, isClass: false)
                return .visitChildren
            }

            override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
                record(node, inheritance: node.inheritanceClause, attributes: node.attributes, isClass: false)
                return .visitChildren
            }

            override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
                record(node, inheritance: node.inheritanceClause, attributes: node.attributes, isClass: false)
                return .visitChildren
            }
        }
    }
#endif
