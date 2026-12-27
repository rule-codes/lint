import File_System

extension File.Path.Temporary {

    static func unique(prefix: Swift.String, key: Swift.String, suffix: Swift.String) throws(File.Path.Error) -> File.Path {
        try Self.deterministic(prefix: prefix, key: "\(key)-\(Swift.UInt64.random(in: .min ... .max))", suffix: suffix)
    }

    static func remove(_ path: File.Path) {
        do throws(File.System.Delete.Error) {
            try File.System.Delete.delete(at: path, contents: true ? .deleted : .kept)
        } catch {
            return
        }
    }
}
