public import Lint_Place
public import SwiftSyntax

extension Lint.Source {
    @usableFromInline
    static func imports(in statements: CodeBlockItemListSyntax) -> Swift::Set<Swift::String> {
        var modules: Swift::Set<Swift::String> = []
        for statement in statements {
            if let module = statement.item.as(ImportDeclSyntax.self)?.path.first?.name.text { modules.insert(module) }
            for clause in statement.item.as(IfConfigDeclSyntax.self)?.clauses ?? [] {
                guard case .statements(let nested)? = clause.elements else { continue }
                modules.formUnion(imports(in: nested))
            }
        }
        return modules
    }
}
