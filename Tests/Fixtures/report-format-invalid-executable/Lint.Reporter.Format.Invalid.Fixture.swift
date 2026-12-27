#if Runner
    import Lint_Engine

    extension Lint.Rule {
        fileprivate static let `report format invalid fixture` = Lint.Rule(
            id: "report format invalid fixture",
            default: .error,
            observe: Lint.Rule.measured { _, _ in [] }
        )
    }

    Lint.run(bundles: [
        "alpha": [.enable(.`report format invalid fixture`)]
    ])
#endif
