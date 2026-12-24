#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `redundant refinement` = Lint.Rule(.`redundant refinement`) { source in
            let visitor = IdiomRedundantRefinementVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal final class IdiomRedundantRefinementVisitor: SyntaxVisitor {
        var matches: [Lint.Rule.Site] = []

        override func visit(_ node: CompositionTypeSyntax) -> SyntaxVisitorContinueKind {
            var leaves: [(name: Swift::String, position: AbsolutePosition)] = []
            for element in node.elements {
                if let name = leafName(of: element.type) {
                    leaves.append((name, element.type.positionAfterSkippingLeadingTrivia))
                }
            }

            var reportedPositions: Swift::Set<AbsolutePosition> = []
            for i in leaves.indices {
                for j in leaves.indices {
                    guard i != j else { continue }
                    let refining = leaves[i].name
                    let refined = leaves[j].name
                    let isRedundant = refinementSet.contains(Refinement(refining: refining, refined: refined))
                    guard isRedundant else { continue }
                    let position = leaves[j].position
                    guard !reportedPositions.contains(position) else { continue }
                    reportedPositions.insert(position)
                    matches.append(
                        Lint.Rule.Site(at: position, case: "redundant member", ["refining": refining, "refined": refined])
                    )
                }
            }
            return .visitChildren
        }

        private func leafName(of type: TypeSyntax) -> Swift::String? {
            if let identifier = type.as(IdentifierTypeSyntax.self) {
                return identifier.name.text
            }
            if let member = type.as(MemberTypeSyntax.self) {
                return member.name.text
            }
            if let some = type.as(SomeOrAnyTypeSyntax.self) {
                return leafName(of: some.constraint)
            }
            return nil
        }
    }
#endif
