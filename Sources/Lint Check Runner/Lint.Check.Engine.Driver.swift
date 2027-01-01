#if Check
    internal import File_System
    public import Git
    public import Lint
    internal import Lint_Engine
    public import Lint_Place
    import Path

    extension Lint.Check.Engine.Driver {
        public static func linter(
            bundles: @escaping @Sendable ([Swift.String: Swift.String]) -> [Lint.Rule.Bundle.Baked: [Lint.Rule.Configuration]],
            generated: @escaping @Sendable (Lint.Check.Subject) -> Swift.Set<Git.Path>
        ) -> Self {
            let id = Lint.Check.Engine.ID("swift-linter")
            return Self(
                id: id,
                measure: { subject, profile in
                    func unmeasured(_ detail: Swift.String, code: Swift.String = "in-process-linter-error") -> Lint.Check.Measurement {
                        .init(
                            engine: id,
                            subject: subject,
                            rules: .init(active: profile.rules, applicable: []),
                            files: subject.linted(generated: generated(subject)).map(\.description),
                            verdict: .unmeasured([
                                .init(code: code, detail: detail)
                            ])
                        )
                    }
                    let profilePath = profile.configuration.path
                    let lintProfile: Lint.Profile
                    do throws(Lint.Profile.Error) { lintProfile = try Lint.Profile.read(at: profilePath) } catch {
                        return unmeasured("\(error)")
                    }
                    let bakedMap = bundles(profile.environment)
                    guard let baked = bakedMap[lintProfile.bundle] else {
                        return unmeasured(
                            "runner does not bake bundle '\(lintProfile.bundle.token)'",
                            code: "unknown-bundle"
                        )
                    }
                    let selected: [Lint.Rule.Configuration]
                    do throws(Lint.Profile.Error) { selected = try lintProfile.select(from: baked) } catch {
                        return unmeasured("\(error)")
                    }
                    let rootPath: File.Path
                    do throws(File.Path.Error) { rootPath = try File.Path(subject.root) } catch {
                        return unmeasured("\(error)")
                    }
                    let listed = Swift.Set(subject.linted(generated: generated(subject)).map(\.description))
                    let outcome: Lint.Run.Outcome
                    do throws(Lint.Run.Error) {
                        outcome = try Lint.Run.run(
                            paths: [rootPath],
                            capturing: .all,
                            owning: Swift.Set(subject.paths(of: .swift).compactMap { Path::Path(checking: $0.description) }),
                            configuration: Lint.Configuration { selected },
                            including: { listed.contains($0.portable) }
                        )
                    } catch {
                        return unmeasured("\(error)")
                    }
                    return Lint.Check.Measurement.linter(
                        engine: id,
                        subject: subject,
                        rules: profile.rules,
                        generated: generated(subject),
                        outcome: outcome
                    )
                },
                repair: { _, _ in
                    .init(
                        edits: [],
                        refusals: [.init(code: "unsupported", detail: "linter proposal unavailable")]
                    )
                }
            )
        }
    }
#endif
