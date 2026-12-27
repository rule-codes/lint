public import File_System
public import Glob
public import Lint_Place
internal import SwiftParser
internal import SwiftSyntax

extension Lint.Source {

    public enum Walker {}
}

extension Lint.Source.Walker {

    private static func folder(_ name: Swift.String) -> Glob.Pattern {
        Glob.Pattern(raw: "**/\(name)/**", segments: [.doubleStar, .literal(Swift.Array(name.utf8)), .doubleStar])
    }

    private static func files(ending suffix: Swift.String) -> Glob.Pattern {
        Glob.Pattern(raw: "**/*\(suffix)", segments: [.doubleStar, .pattern([.star, .literal(Swift.Array(suffix.utf8))])])
    }

    internal static let bundles = Glob.Pattern(
        raw: "**/*.docc/**",
        segments: [.doubleStar, .pattern([.star, .literal(Swift.Array(".docc".utf8))]), .doubleStar]
    )

    internal static let manifests = Glob.Pattern(
        raw: "**/Package.swift",
        segments: [.doubleStar, .literal(Swift.Array("Package.swift".utf8))]
    )

    public static let included: [Glob.Pattern] = [files(ending: ".swift")]

    public static let excluded: [Glob.Pattern] = [
        folder(".build"),
        folder(".swiftpm"),
        folder(".benchmarks"),
        folder("DerivedData"),
        folder("Carthage"),
        folder("Pods"),
        bundles,
    ]

    public static func paths(under root: File.Path, owning owned: Swift.Set<Path::Path> = []) -> [Path::Path] {

        if root.components.last?.extension?.string == "swift" {
            guard let name = Path::Path.Components(root).last else { return [] }
            return [name]
        }

        let directory = File.Directory(root)
        let files: [File]
        do throws(Glob.Error) {
            files = try directory.glob.files(
                include: included,
                excluding: excluded
            )
        } catch {
            return []
        }

        let nestedPackageRoots = Swift.Set(Self.nestedPackageRoots(among: files, under: root))

        var results: [Path::Path] = []
        results.reserveCapacity(files.count)
        for file in files {
            guard let relative = file.path.relative(to: root),
                !Self.isDocumentation(relative),
                owned.contains(relative) || !Self.isInside(file.path, anyOf: nestedPackageRoots)
            else {
                continue
            }
            results.append(relative)
        }
        return results.sorted(by: { $0.portable < $1.portable })
    }

    fileprivate static func isInside(_ path: File.Path, anyOf roots: Swift.Set<File.Path>) -> Swift.Bool {
        var current: File.Path? = path
        while let candidate = current {
            if roots.contains(candidate) { return true }
            current = candidate.parent
        }
        return false
    }

    internal static func isGenerated(_ tree: SourceFileSyntax) -> Swift.Bool {
        guard let first = tree.firstToken(viewMode: .sourceAccurate) else { return false }
        return first.leadingTrivia.contains { piece in
            if case .lineComment(let text) = piece { return text == "// swift-format-ignore-file" }
            return false
        }
    }

    public static let documentation: [Glob.Pattern] = [files(ending: ".md")]

    public static func packages(under root: File.Path) -> Swift.Set<Swift.String> {
        guard root.components.last?.extension?.string != "swift" else { return [] }
        let files: [File]
        do throws(Glob.Error) {
            files = try File.Directory(root).glob.files(include: [manifests], excluding: excluded)
        } catch {
            return []
        }
        return Swift.Set(
            Self.nestedPackageRoots(among: files, under: root).compactMap { parent in
                parent.relative(to: root).map { $0.components.map(\.string).joined(separator: "/") }
            }
        )
    }

    fileprivate static func nestedPackageRoots(among files: [File], under root: File.Path) -> [File.Path] {
        files.compactMap { file in
            guard file.path.components.last?.string == "Package.swift",
                let relative = file.path.relative(to: root),
                !Self.isDocumentation(relative),
                let parent = file.path.parent,
                parent != root,
                Self.isPackageManifest(at: file.path)
            else { return nil }
            return parent
        }
    }

    fileprivate static func isPackageManifest(at path: File.Path) -> Swift.Bool {
        do throws(File.System.Read.Full.Error) {
            return Self.isPackageManifest(try Lint.File.Single.contents(of: path))
        } catch {
            return false
        }
    }

    public static func documents(under root: File.Path) -> Swift.Set<Swift.String> {
        guard root.components.last?.extension?.string != "swift" else { return [] }
        let files: [File]
        do throws(Glob.Error) {
            files = try File.Directory(root).glob.files(
                include: documentation,
                excluding: excluded.filter { $0 != bundles }
            )
        } catch {
            return []
        }
        return Swift.Set(
            files.compactMap { file in
                file.path.relative(to: root).map { $0.components.map(\.string).joined(separator: "/") }
            }
        )
    }

    internal static func isDocumentation(_ relative: File.Path) -> Swift.Bool {
        relative.components.dropLast().contains { $0.extension?.string == "docc" }
    }

    internal static func isPackageManifest(_ source: Swift.String) -> Swift.Bool {
        Self.isPackageManifest(in: Parser.parse(source: source).statements)
    }

    fileprivate static func isPackageManifest(
        in statements: CodeBlockItemListSyntax
    ) -> Swift.Bool {
        statements.contains { statement in
            if let conditional = statement.item.as(IfConfigDeclSyntax.self) {
                return conditional.clauses.contains { clause in
                    guard case .statements(let statements)? = clause.elements else { return false }
                    return Self.isPackageManifest(in: statements)
                }
            }
            if let declaration = statement.item.as(ImportDeclSyntax.self) {
                return declaration.path.first?.name.text == "PackageDescription"
            }
            guard let declaration = statement.item.as(VariableDeclSyntax.self) else { return false }
            return declaration.bindings.contains { binding in
                guard binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text == "package",
                    let call = binding.initializer?.value.as(FunctionCallExprSyntax.self)
                else { return false }
                return call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "Package"
            }
        }
    }
}
