public import Cardinal

extension Lint.Definition {
    public struct Example: Hashable, Sendable {
        public let name: Swift::String
        public let place: Lint.Place
        public let source: Swift::String
        public let outcome: Outcome
    }
}

extension Lint.Definition.Example {
    public var isMissed: Swift::Bool {
        if case .missed = outcome { true } else { false }
    }

    public static func breach(_ name: Swift::String, at place: Lint.Place, count: Cardinal = 1, _ source: Swift::String) -> Self {
        Self(name: name, place: place, source: source, outcome: .breach(count))
    }

    public static func passes(_ name: Swift::String, at place: Lint.Place, _ source: Swift::String) -> Self {
        Self(name: name, place: place, source: source, outcome: .passes)
    }

    public static func outside(_ name: Swift::String, at place: Lint.Place, _ source: Swift::String) -> Self {
        Self(name: name, place: place, source: source, outcome: .outside)
    }

    public static func missed(_ name: Swift::String, at place: Lint.Place, why: Swift::String, _ source: Swift::String) -> Self {
        Self(name: name, place: place, source: source, outcome: .missed(why: why))
    }
}
