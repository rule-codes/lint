#if Rule
    internal import Lint
    internal import Lint_Place
    internal import Lint_Rule_Scope
    internal import SwiftSyntax

    extension Idiom.Copy {
        static func tables(in tree: SourceFileSyntax) -> [Swift::String: Swift::Set<Swift::String>] {
            var tables: [Swift::String: Swift::Set<Swift::String>] = [:]
            for structure in Lint.Syntax.collect(StructDeclSyntax.self, in: tree) where isTable(structure.attributes) {
                let columns = structure.memberBlock.members.compactMap { $0.decl.as(VariableDeclSyntax.self) }
                    .filter { variable in !variable.modifiers.contains { ["static", "class", "lazy"].contains($0.name.text) } }
                    .flatMap(\.bindings)
                    .filter(Initializer.isStored)
                    .compactMap { $0.pattern.as(IdentifierPatternSyntax.self) }
                    .map { Lint.Syntax.Identifier.unescaped($0.identifier.text) }
                tables[Lint.Syntax.Identifier.unescaped(structure.name.text)] = Swift::Set(columns)
            }
            return tables
        }

        static func isTable(_ attributes: AttributeListSyntax) -> Swift::Bool {
            attributes.contains { element in
                element.as(AttributeSyntax.self).map { ["Table", "Selection"].contains($0.attributeName.trimmedDescription) } == true
            }
        }

        static func conversion(
            _ arguments: LabeledExprListSyntax,
            row: Row,
            tables: [Swift::String: Swift::Set<Swift::String>]
        ) -> Conversion? {
            guard case .value(let base) = row.origin, let call = arguments.parent?.as(FunctionCallExprSyntax.self) else { return nil }
            let made = constructed(by: call)
            let read = type(of: base, around: Syntax(call))
            let labels = { (arguments: [LabeledExprSyntax]) in
                Swift::Set(arguments.compactMap { $0.label.map { Lint.Syntax.Identifier.unescaped($0.text) } })
            }
            if let made, let columns = tables[made] {
                return Conversion(
                    table: made,
                    value: read,
                    lacks: !columns.isSubset(of: labels(arguments.filter { reads(base, in: $0.expression) })),
                    chains: arguments.contains { reads(base, in: $0.expression) && isChained($0.expression) }
                )
            }
            guard let read, let columns = tables[read] else { return nil }
            return Conversion(
                table: read,
                value: made,
                lacks: !columns.isSubset(of: labels(Swift::Array(arguments))),
                chains: false
            )
        }

        private static func isChained(_ expression: ExprSyntax) -> Swift::Bool {
            expression.is(OptionalChainingExprSyntax.self)
                || !Lint.Syntax.collect(OptionalChainingExprSyntax.self, in: expression).isEmpty
        }

        private static func reads(_ base: Swift::String, in expression: ExprSyntax) -> Swift::Bool {
            expression.tokens(viewMode: .sourceAccurate).contains { $0.text == base }
        }

        private static func constructed(by call: FunctionCallExprSyntax) -> Swift::String? {
            var callee = call.calledExpression
            if let member = callee.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.baseName.text == "init" {
                return returned(around: Syntax(call))
            }
            if let member = callee.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "init", let base = member.base {
                callee = base
            }
            let name = callee.trimmedDescription.split(separator: ".").last.map(Swift::String.init)
            return name == "self" || name == "Self" ? enclosing(Syntax(call)) : name.map { Lint.Syntax.Identifier.unescaped($0) }
        }

        private static func enclosing(_ node: Syntax) -> Swift::String? {
            var next = node.parent
            while let current = next {
                if let structure = current.as(StructDeclSyntax.self) { return Lint.Syntax.Identifier.unescaped(structure.name.text) }
                if let group = current.as(ExtensionDeclSyntax.self) { return last(of: group.extendedType) }
                next = current.parent
            }
            return nil
        }

        private static func returned(around node: Syntax) -> Swift::String? {
            var next = node.parent
            while let current = next {
                if let function = current.as(FunctionDeclSyntax.self) {
                    return function.signature.returnClause.flatMap { last(of: $0.type) }
                }
                next = current.parent
            }
            return nil
        }

        private static func type(of name: Swift::String, around node: Syntax) -> Swift::String? {
            var next = node.parent
            while let current = next {
                let signature =
                    current.as(FunctionDeclSyntax.self)?.signature ?? current.as(InitializerDeclSyntax.self)?.signature
                for parameter in signature?.parameterClause.parameters ?? [] {
                    let local = parameter.secondName ?? parameter.firstName
                    if Lint.Syntax.Identifier.unescaped(local.text) == name { return last(of: parameter.type) }
                }
                next = current.parent
            }
            return nil
        }

        private static func last(of type: TypeSyntax) -> Swift::String? {
            type.trimmedDescription.split(separator: ".").last.map { Lint.Syntax.Identifier.unescaped(Swift::String($0)) }
        }
    }
#endif
