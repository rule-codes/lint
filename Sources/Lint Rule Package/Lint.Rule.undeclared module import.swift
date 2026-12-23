public import Lint_Place

#if Rule
    public import Lint
    internal import Lint_Rule_Definitions
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `undeclared module import` = Lint.Rule(.`undeclared module import`, default: .error) { source in
            guard manifestIsPackageManifest(source) else {
                return nil
            }
            let collector = ManifestDeclaredModuleCollector(viewMode: .sourceAccurate)
            collector.walk(source.tree)
            let nested: Swift::Set<Swift::String> = Swift::Set(
                source.index.imports.keys.compactMap { path -> Swift::String? in
                    let components = path.underlying.split(separator: "/")
                    guard components.count > 1, components.last.map({ manifestIsManifestFilename(Swift::String($0)) }) == true
                    else { return nil }
                    return components.dropLast().joined(separator: "/") + "/"
                }
            )
            var reported: Swift::Set<Swift::String> = []
            var sites: [Lint.Rule.Site] = []
            let anchor = collector.anchor ?? source.tree.positionAfterSkippingLeadingTrivia
            for root: Lint.Filter.Prefix in ["Sources", "Tests"] {
                for (path, entry) in source.index.imports(under: root) {
                    guard !manifestIsNested(path, in: nested) else { continue }
                    guard !path.underlying.hasPrefix("Tests/Allocations/") else { continue }
                    guard !path.underlying.split(separator: "/").contains(where: { $0 == "Fixtures" || $0 == "fixtures" })
                    else { continue }
                    let module = Swift::String(entry.module.prefix { $0 != "." })
                    guard !module.hasPrefix("_"), module.contains("_"),
                        !collector.modules.contains(module),
                        reported.insert(module).inserted
                    else { continue }
                    sites.append(
                        Lint.Rule.Site(
                            at: anchor,
                            case: "undeclared",
                            ["path": path.underlying, "line": "\(entry.line)", "module": module]
                        )
                    )
                }
            }
            return sites
        }
    }

    private func manifestIsNested(_ path: Lint.Source.Path, in nested: Swift::Set<Swift::String>) -> Swift::Bool {
        guard !nested.isEmpty else { return false }
        var prefix = ""
        for component in path.underlying.split(separator: "/", omittingEmptySubsequences: false).dropLast() {
            prefix += component + "/"
            if nested.contains(prefix) { return true }
        }
        return false
    }

    private func manifestIsManifestFilename(_ name: Swift::String) -> Swift::Bool {
        name == "Package.swift" || (name.hasPrefix("Package@swift-") && name.hasSuffix(".swift"))
    }

    internal final class ManifestDeclaredModuleCollector: SyntaxVisitor {
        var modules: Swift::Set<Swift::String> = []
        var anchor: AbsolutePosition?

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            if anchor == nil, node.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "Package" {
                anchor = node.positionAfterSkippingLeadingTrivia
            }
            if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                let argument = node.arguments.first(where: { $0.label?.text == "name" }),
                let literal = argument.expression.as(StringLiteralExprSyntax.self),
                let name = manifestStringLiteralText(literal),
                member.declName.baseName.text != "package"
            {
                modules.insert(Self.module(name))
            }
            return .visitChildren
        }

        override func visit(_ node: StringLiteralExprSyntax) -> SyntaxVisitorContinueKind {
            if node.parent?.as(ArrayElementSyntax.self) != nil, let name = manifestStringLiteralText(node) {
                modules.insert(Self.module(name))
            }
            return .skipChildren
        }

        private static func module(_ name: Swift::String) -> Swift::String {
            Swift::String(name.map { $0 == " " || $0 == "-" ? "_" : $0 })
        }
    }
#endif
