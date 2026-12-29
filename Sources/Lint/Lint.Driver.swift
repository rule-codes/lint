internal import Environment
public import File_System
public import Lint_Place
internal import Manifest
internal import Manifest_Loader
internal import Manifest_Resolver

extension Lint {

    public enum Driver {}
}

extension Lint.Driver {

    @inlinable
    public static var dispatch: Dispatch.Type { Dispatch.self }

    @inlinable
    public static var manifest: Manifest.Type { Manifest.self }
}

extension Lint.Driver {

    public static func configuration(
        at consumerPackageRoot: File.Path,
        manifestOverride: File.Path? = nil
    ) throws(Lint.Driver.Error) -> Lint.Configuration {
        let manifestDirectory: Swift.String
        let manifestFilename: File.Path.Component
        if let override = manifestOverride {
            guard let name = override.components.last, File.System.Stat.isFile(at: override) else {
                throw .resolutionFailed(description: "manifest override \(override) does not exist")
            }
            manifestDirectory = override.parent.map { $0.description } ?? "."
            manifestFilename = name
        } else {
            guard Self.manifest.path(at: consumerPackageRoot) != nil else {
                return Self.fallback()
            }
            manifestDirectory = consumerPackageRoot.string
            manifestFilename = File.Path.Component(unchecked: "Lint.swift")
        }

        guard let dependencies = manifestDependencies() else {
            let manifest: File.Path = manifestOverride ?? consumerPackageRoot / manifestFilename
            throw .resolutionFailed(
                description: unresolved(manifest, named: "\(manifestFilename) in \(manifestDirectory)")
            )
        }
        var consumerEnabled: Set<Lint.Rule.ID> = []
        let resolved: Lint.Configuration
        do throws(Manifest_Resolver::Manifest.Resolver<Lint.Manifest, Lint.Configuration>.Error) {
            resolved = try Manifest_Resolver::Manifest.Resolver<Lint.Manifest, Lint.Configuration>
                .resolve(
                    consumerPackageRoot: manifestDirectory,
                    filename: manifestFilename,
                    dependencies: dependencies,
                    defaultConfiguration: Self.fallback,
                    buildConfiguration: { manifest, parent in
                        consumerEnabled = manifest.rules.enabled
                        return configuration(from: manifest, parent: parent)
                    }
                )
        } catch {
            throw switch error {
            case .consumerLoadFailed(let cause):
                Lint.Driver.Error.resolutionFailed(
                    description: "\(manifestFilename) in \(manifestDirectory) failed to load: \(cause)"
                )

            default:
                Lint.Driver.Error.resolutionFailed(description: "\(error)")
            }
        }
        try check(enabled: consumerEnabled, in: "\(manifestDirectory)/\(manifestFilename)")
        return resolved
    }
}

extension Lint.Driver {

    fileprivate static let fallback: @Sendable () -> Lint.Configuration = { .empty }

    internal static func check(
        enabled: Set<Lint.Rule.ID>,
        in manifest: Swift.String
    ) throws(Lint.Driver.Error) {
        guard !enabled.isEmpty else { return }
        let identifiers = enabled.map(\.underlying).sorted().joined(separator: ", ")
        throw .resolutionFailed(
            description: "\(manifest) enables rules (\(identifiers)), which only a Lint.swift with a "
                + "'\(Lint.File.Single.Detection.header)' header can activate; add the header or remove the enabled rules"
        )
    }

    internal static func configuration(
        from manifest: Lint.Manifest,
        parent: Lint.Configuration?
    ) -> Lint.Configuration {
        Lint.Configuration(
            inheriting: parent,
            excluded: manifest.excluded.map(Lint.Filter.Prefix.init),
            disabled: manifest.rules.disabled
        ) {}
    }

    fileprivate static func unresolved(_ manifest: File.Path, named name: Swift.String) -> Swift.String {
        let invalid: Swift.String =
            "SWIFT_LINTER_PATH is not set to a valid checkout of rule-codes/lint; \(name) cannot be resolved"
        guard Environment.read("SWIFT_LINTER_PATH") == nil else { return invalid }
        let source: Swift.String
        do throws(File.System.Read.Full.Error) {
            source = try Lint.File.Single.contents(of: manifest)
        } catch {
            return invalid
        }
        guard !Lint.File.Single.Detection.hasMagicComment(in: source) else { return invalid }
        return "\(name) cannot be resolved: it lacks its first line. Add this line at the top of the file:\n"
            + "// \(Lint.File.Single.Detection.header) 0.1"
    }

    fileprivate static func manifestDependencies() -> [Manifest::Manifest.Dependency]? {

        guard let linterPath = Environment.read("SWIFT_LINTER_PATH") else {
            return nil
        }

        let linter: File.Path
        do throws(Path::Path.Error) {
            linter = try File.Path(linterPath)
        } catch {
            return nil
        }
        return [
            Manifest::Manifest.Dependency(
                path: Lint.Driver.Manifest.checkout(File.Path.Component(unchecked: "json"), beside: linter),
                name: "json",
                product: "JSON",
                imports: ["JSON"]
            ),
            Manifest::Manifest.Dependency(
                path: Lint.Driver.Manifest.checkout(File.Path.Component(unchecked: "file-system"), beside: linter),
                name: "file-system",
                product: "File System",
                imports: ["File_System"]
            ),
            Manifest::Manifest.Dependency(
                path: linter,
                name: Lint.File.Single.Eval.pathIdentity(linter),
                product: "Lint Engine",
                imports: ["Lint_Engine"],
                traits: ["Runner"]
            ),
        ]
    }
}
