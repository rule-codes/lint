public import Path

extension Path::Path {
    public var portable: Swift::String {
        #if os(Windows)
            string.replacing("\\", with: "/")
        #else
            string
        #endif
    }
}
