public import Lint_Place
internal import SwiftSyntax

extension Lint.Source.Index {

    public struct Environment: Sendable, Hashable {

        public var values: [Swift::String: Swift::Set<Swift::String>] = [:]

        public var reads: Swift::Set<Swift::String> = []

        public var holds: [Swift::String: Swift::Set<Swift::String>] = [:]

        public var working: Swift::Set<Swift::String> = []

        @inlinable
        public init() {}
    }
}

extension Lint.Source.Index.Environment {

    public static let unnamed: Swift::String = "*"

    public mutating func merge(_ other: Self) {
        values.merge(other.values) { $0.union($1) }
        reads.formUnion(other.reads)
        holds.merge(other.holds) { $0.union($1) }
        working.formUnion(other.working)
    }

    internal static func isValues(_ type: Swift::String) -> Swift::Bool {
        type == "DependencyValues" || type.hasSuffix("Dependency.Values")
    }

    internal static func isWork(_ type: TypeSyntax) -> Swift::Bool {
        if let optional = type.as(OptionalTypeSyntax.self) { return isWork(optional.wrappedType) }
        if let attributed = type.as(AttributedTypeSyntax.self) { return isWork(attributed.baseType) }
        if let tuple = type.as(TupleTypeSyntax.self) { return tuple.elements.contains { isWork($0.type) } }
        if let array = type.as(ArrayTypeSyntax.self) { return isWork(array.element) }
        if let some = type.as(SomeOrAnyTypeSyntax.self) { return some.someOrAnySpecifier.text == "any" }
        return type.is(FunctionTypeSyntax.self)
    }

    internal static func held(_ type: TypeSyntax) -> Swift::String {
        if let optional = type.as(OptionalTypeSyntax.self) { return held(optional.wrappedType) }
        if let array = type.as(ArrayTypeSyntax.self) { return held(array.element) }
        if let attributed = type.as(AttributedTypeSyntax.self) { return held(attributed.baseType) }
        return Lint.Source.Index.spelling(of: type)
    }

    internal static func isWork(_ function: FunctionDeclSyntax) -> Swift::Bool {
        let effects = function.signature.effectSpecifiers
        if effects?.asyncSpecifier != nil { return true }
        guard let thrown = effects?.throwsClause else { return false }
        let generics = function.genericParameterClause?.parameters.map(\.name.text) ?? []
        guard let type = thrown.type?.trimmedDescription else { return true }
        return !generics.contains(type)
    }
}
