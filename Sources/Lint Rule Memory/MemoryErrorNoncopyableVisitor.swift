#if Rule
    internal import Lint
    internal import SwiftSyntax

    internal final class MemoryErrorNoncopyableVisitor: SyntaxVisitor {
        let source: Source.File
        let severity: Diagnostic.Severity
        let converter: SourceLocationConverter
        let errorConditions: [Swift::String: [GenericWhereClauseSyntax?]]
        var matches: [Diagnostic.Record] = []

        init(
            source: Source.File,
            severity: Diagnostic.Severity,
            converter: SourceLocationConverter,
            errorConditions: [Swift::String: [GenericWhereClauseSyntax?]]
        ) {
            self.source = source
            self.severity = severity
            self.converter = converter
            self.errorConditions = errorConditions
            super.init(viewMode: .sourceAccurate)
        }

        private func conformsToError(
            inheritanceClause: InheritanceClauseSyntax?,
            name: TokenSyntax,
            genericParameters: GenericParameterClauseSyntax?
        ) -> Bool {
            if let inheritanceClause,
                inheritanceClause.inheritedTypes.contains(where: { memoryErrorNoncopyableIsError($0.type) })
            {
                return true
            }
            guard let conditions = errorConditions[name.text] else { return false }
            let parameters = noncopyableParameters(genericParameters)
            return conditions.contains { condition in
                guard let condition, !parameters.isEmpty else { return true }
                return !parameters.allSatisfy { constrainsCopyable(condition, parameter: $0) }
            }
        }

        private func noncopyableParameters(_ clause: GenericParameterClauseSyntax?) -> [Swift::String] {
            guard let clause else { return [] }
            return clause.parameters.compactMap { parameter in
                guard let inherited = parameter.inheritedType, suppresses(inherited, "Copyable") else { return nil }
                return parameter.name.text
            }
        }

        private func suppresses(_ type: TypeSyntax, _ name: Swift::String) -> Bool {
            if let suppressed = type.as(SuppressedTypeSyntax.self) {
                let typeName = suppressed.type.trimmedDescription
                return typeName == name || typeName.hasSuffix(".\(name)") || typeName.hasSuffix("::\(name)")
            }
            if let composition = type.as(CompositionTypeSyntax.self) {
                return composition.elements.contains { suppresses($0.type, name) }
            }
            return false
        }

        private func constrainsCopyable(_ clause: GenericWhereClauseSyntax, parameter: Swift::String) -> Bool {
            clause.requirements.contains { requirement in
                guard let conformance = requirement.requirement.as(ConformanceRequirementSyntax.self),
                    packElement(conformance.leftType) == parameter
                else { return false }
                return impliesCopyable(conformance.rightType)
            }
        }

        private func packElement(_ type: TypeSyntax) -> Swift::String {
            var current = type
            while true {
                if let expansion = current.as(PackExpansionTypeSyntax.self) {
                    current = expansion.repetitionPattern
                } else if let element = current.as(PackElementTypeSyntax.self) {
                    current = element.pack
                } else {
                    return current.trimmedDescription
                }
            }
        }

        private func impliesCopyable(_ type: TypeSyntax) -> Bool {
            if let composition = type.as(CompositionTypeSyntax.self) {
                return composition.elements.contains { impliesCopyable($0.type) }
            }
            return memoryErrorNoncopyableIsStandard(type, named: "Error")
                || memoryErrorNoncopyableIsStandard(type, named: "Copyable")
        }

        private func suppressesCopyable(_ inheritanceClause: InheritanceClauseSyntax) -> Bool {
            for inherited in inheritanceClause.inheritedTypes {
                if let suppressed = inherited.type.as(SuppressedTypeSyntax.self) {
                    let typeName = suppressed.type.trimmedDescription
                    if typeName == "Copyable" || typeName.hasSuffix(".Copyable") {
                        return true
                    }
                }
            }
            return false
        }

        private func check(
            name: TokenSyntax,
            inheritanceClause: InheritanceClauseSyntax?,
            genericParameters: GenericParameterClauseSyntax? = nil
        ) {
            guard conformsToError(inheritanceClause: inheritanceClause, name: name, genericParameters: genericParameters)
            else { return }
            guard let inheritanceClause, suppressesCopyable(inheritanceClause) else { return }
            let location = converter.location(for: name.positionAfterSkippingLeadingTrivia)
            matches.append(
                Diagnostic.Record(
                    location: Source.Location(
                        fileID: source.name.id,
                        filePath: source.name.path,
                        line: Text.Line.Number(UInt(location.line)),
                        column: Text.Line.Column(_unchecked: Cardinal(UInt(location.column)))
                    ),
                    severity: severity,
                    identifier: "noncopyable error",
                    message: memoryErrorNoncopyableMessage
                )
            )
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            check(name: node.name, inheritanceClause: node.inheritanceClause, genericParameters: node.genericParameterClause)
            return .visitChildren
        }
        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            check(name: node.name, inheritanceClause: node.inheritanceClause, genericParameters: node.genericParameterClause)
            return .visitChildren
        }
        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            check(name: node.name, inheritanceClause: node.inheritanceClause, genericParameters: node.genericParameterClause)
            return .visitChildren
        }
        override func visit(_ node: ProtocolDeclSyntax) -> SyntaxVisitorContinueKind {
            check(name: node.name, inheritanceClause: node.inheritanceClause)
            return .visitChildren
        }
    }
#endif
