public import Lint_Place
public import SwiftSyntax

extension Lint.Source.Index {

    public static func references(
        in body: some SyntaxProtocol,
        of owner: Swift::String?,
        shadowing: Swift::Set<Swift::String> = []
    ) -> Swift::Set<Swift::String> {
        var names: Swift::Set<Swift::String> = []
        var pending = [Syntax(body)]
        while let node = pending.popLast() {
            pending.append(contentsOf: node.children(viewMode: .sourceAccurate))
            if let member = node.as(MemberAccessExprSyntax.self) {
                let name = Lint.Syntax.Identifier.unescaped(member.declName.baseName.text)
                let base = member.base.flatMap(Self.last)
                if name == "init" {
                    if let type = base == "self" || base == "Self" ? owner : base { names.insert(type) }
                } else {
                    names.insert(name)
                    if base == "Secret" { names.insert("Secret." + name) }
                }
            } else if let reference = node.as(DeclReferenceExprSyntax.self),
                reference.parent?.is(MemberAccessExprSyntax.self) != true
            {
                let name = Lint.Syntax.Identifier.unescaped(reference.baseName.text)
                if name == "Self" {
                    if let owner { names.insert(owner) }
                } else if !shadowing.contains(name) {
                    names.insert(name)
                }
            }
        }
        return names
    }

    public func reaches(_ name: Swift::String, from names: Swift::Set<Swift::String>) -> Swift::Bool {
        var pending = Swift::Array(names)
        var seen: Swift::Set<Swift::String> = []
        while let next = pending.popLast() {
            if next == name { return true }
            guard seen.insert(next).inserted else { continue }
            pending.append(contentsOf: references[next] ?? [])
        }
        return false
    }

    private static func last(_ base: ExprSyntax) -> Swift::String? {
        let name =
            base.as(DeclReferenceExprSyntax.self)?.baseName.text ?? base.as(MemberAccessExprSyntax.self)?.declName.baseName.text
        return name.map { Lint.Syntax.Identifier.unescaped($0) }
    }
}
