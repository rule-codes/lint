extension Lint.Place: ExpressibleByStringLiteral {
    public init(stringLiteral path: Swift::String) {
        self.init(Path::Path(stringLiteral: path))
    }
}
