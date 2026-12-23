public import Lint_Place
public import SwiftSyntax

extension Lint.Source.Index {

    public static func signatures(of member: DeclSyntax) -> Swift::Set<Swift::String> {
        let modifiers = member.asProtocol((any WithModifiersSyntax).self)?.modifiers
        let isTypeLevel =
            modifiers?.contains { $0.name.tokenKind == .keyword(.static) || $0.name.tokenKind == .keyword(.class) }
            ?? false
        let level = isTypeLevel ? "static " : ""
        if let function = member.as(FunctionDeclSyntax.self) {
            let name = Lint.Syntax.Identifier.unescaped(function.name.text)
            return [level + name + Lint.Scope.Declaration.signature(function.signature.parameterClause)]
        }
        if let subscriptDecl = member.as(SubscriptDeclSyntax.self) {
            let labels = subscriptDecl.parameterClause.parameters.map {
                ($0.secondName == nil ? "_" : $0.firstName.text) + ":"
            }
            return [level + "subscript(" + labels.joined() + ")"]
        }
        guard let variable = member.as(VariableDeclSyntax.self) else { return [] }
        return Swift::Set(
            variable.bindings.compactMap { binding in
                binding.pattern.as(IdentifierPatternSyntax.self).map {
                    level + Lint.Syntax.Identifier.unescaped($0.identifier.text)
                }
            }
        )
    }

    public func overrides(_ member: DeclSyntax, of type: Swift::String) -> Swift::Bool {
        let signatures = Self.signatures(of: member)
        return overrides.contains { subclass, overridden in
            !overridden.isDisjoint(with: signatures) && inherits(subclass, from: type)
        }
    }

    public func inherits(_ subclass: Swift::String, from type: Swift::String) -> Swift::Bool {
        var pending = [subclass]
        var seen: Swift::Set<Swift::String> = []
        while let next = pending.popLast() {
            guard seen.insert(next).inserted else { continue }
            for spelling in classes[next] ?? [] {
                guard let superclass = superclass(spelled: spelling, by: next) else { continue }
                if superclass == type { return true }
                pending.append(superclass)
            }
        }
        return false
    }

    public func isGenericParameter(_ name: Swift::String, enclosing type: Swift::String) -> Swift::Bool {
        let name = Lint.Syntax.Identifier.unescaped(name)
        var scope = type.split(separator: ".").dropLast()
        while !scope.isEmpty {
            if parameters[scope.joined(separator: ".")]?.contains(name) ?? false { return true }
            scope = scope.dropLast()
        }
        return false
    }

    private func superclass(spelled spelling: Swift::String, by subclass: Swift::String) -> Swift::String? {
        var scope = subclass.split(separator: ".").dropLast()
        while true {
            let candidate = (scope.map { Swift::String($0) } + [spelling]).joined(separator: ".")
            if candidate != subclass, classes[candidate] != nil { return candidate }
            if scope.isEmpty { return nil }
            scope = scope.dropLast()
        }
    }
}
