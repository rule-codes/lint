import Lint_Place

#if Rule
    internal import Lint

    extension Lint.Rule.Package.Manifest {

        package struct Request {
            package var traits: Swift::Set<Swift::String>
            package var defaults: Swift::Bool

            package init(traits: Swift::Set<Swift::String> = [], defaults: Swift::Bool = false) {
                self.traits = traits
                self.defaults = defaults
            }
        }
    }
#endif
