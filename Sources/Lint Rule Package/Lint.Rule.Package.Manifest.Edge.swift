#if Rule
    import Lint_Place
    internal import Lint

    extension Lint.Rule.Package.Manifest {

        package enum Edge {
            case target(Swift::String, traits: Swift::Set<Swift::String>?)
            case product(package: Swift::String, traits: Swift::Set<Swift::String>?)
        }
    }
#endif
