extension Lint.Place: ExpressibleByStringLiteral {
    public init(stringLiteral path: Swift::String) {
        self.init(Lint.Source.Path(path))
    }
}
