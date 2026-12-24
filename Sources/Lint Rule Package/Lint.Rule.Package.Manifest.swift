#if Rule
    package import Lint_Place
    package import Lint
    package import SwiftSyntax

    extension Lint.Rule.Package {
        package struct Manifest {
            package var products: Swift::Set<Swift::String>
            package var targets: [Swift::String: [Edge]]
            package var defaults: Swift::Set<Swift::String>
            package var implications: [Swift::String: Swift::Set<Swift::String>]
            package var requests: [Swift::String: Request]
            package var understood: Swift::Bool

            package init() {
                self.products = []
                self.targets = [:]
                self.defaults = []
                self.implications = [:]
                self.requests = [:]
                self.understood = false
            }
        }
    }

    extension Lint.Rule.Package.Manifest {

        package init(_ tree: SourceFileSyntax) {
            let visitor = Lint.Rule.Package.Manifest.Reader()
            visitor.walk(tree)
            self = visitor.manifest
        }

        package func enabled(_ requests: [Request]) -> Swift::Set<Swift::String> {
            var pending = Swift::Array(requests.reduce(into: Swift::Set<Swift::String>()) { $0.formUnion($1.traits) })
            if requests.isEmpty || requests.contains(where: \.defaults) { pending.append(contentsOf: defaults) }
            var enabled: Swift::Set<Swift::String> = []
            while let trait = pending.popLast() {
                guard enabled.insert(trait).inserted else { continue }
                pending.append(contentsOf: implications[trait] ?? [])
            }
            return enabled
        }

        package func loads(_ identity: Swift::String, enabled: Swift::Set<Swift::String>) -> Swift::Bool? {
            guard understood else { return nil }
            func active(_ traits: Swift::Set<Swift::String>?) -> Swift::Bool {
                traits.map { !$0.isDisjoint(with: enabled) } ?? true
            }
            var pending = Swift::Array(products)
            var reached: Swift::Set<Swift::String> = []
            while let target = pending.popLast() {
                guard reached.insert(target).inserted else { continue }
                for edge in targets[target] ?? [] {
                    switch edge {
                    case .target(let name, let traits) where active(traits):
                        pending.append(name)

                    case .product(let package, let traits) where active(traits) && package.lowercased() == identity:
                        return true

                    default:
                        continue
                    }
                }
            }
            return false
        }
    }
#endif
