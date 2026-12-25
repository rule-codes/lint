public import Path
import Product_Macro

extension Lint.Place {
    @Memberwise
    public struct Surroundings: Hashable, Sendable {
        @Default([:])
        public let files: [Path::Path: Swift::String]
        @Default(License.unread)
        public let license: License
        @Default([])
        public let documents: Swift::Set<Swift::String>
        @Default([])
        public let packages: Swift::Set<Swift::String>
        @Default(false)
        public let onDisk: Swift::Bool
    }
}
