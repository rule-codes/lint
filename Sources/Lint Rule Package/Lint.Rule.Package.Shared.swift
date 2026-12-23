import Lint_Place

#if Rule
    internal import Lint
    internal import SwiftParser
    internal import SwiftSyntax

    internal func manifestIsPackageManifest(
        _ source: borrowing Lint.Source.Parsed
    ) -> Swift::Bool {
        let components = source.file.name.id.split(separator: "/", omittingEmptySubsequences: true)
        guard let filename = components.last else { return false }
        guard !components.dropLast().contains(where: manifestTargetTreeNames.contains) else {
            return false
        }
        guard
            filename == "Package.swift"
                || (filename.hasPrefix("Package@swift-") && filename.hasSuffix(".swift"))
        else { return false }
        guard source.path.underlying.split(separator: "/").filter({ $0 != "." }).count > 1 else { return true }
        return manifestRecognizes(source.tree.description)
    }

    private let manifestTargetTreeNames: Swift::Set<Swift::Substring> = ["Sources", "Plugins"]

    internal func manifestStringLiteralText(_ literal: StringLiteralExprSyntax) -> Swift::String? {
        guard literal.segments.count == 1,
            let segment = literal.segments.first,
            let stringSegment = segment.as(StringSegmentSyntax.self)
        else { return nil }
        return stringSegment.content.text
    }

    private func manifestRecognizes(_ text: Swift::String) -> Swift::Bool {
        let tree = Parser.parse(source: text)
        for item in tree.statements {
            if let declaration = item.item.as(ImportDeclSyntax.self),
                declaration.path.first?.name.text == "PackageDescription"
            {
                return true
            }
            if let declaration = item.item.as(VariableDeclSyntax.self) {
                for binding in declaration.bindings {
                    guard binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text == "package",
                        let call = binding.initializer?.value.as(FunctionCallExprSyntax.self),
                        call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "Package"
                    else { continue }
                    return true
                }
            }
        }
        return false
    }
#endif
