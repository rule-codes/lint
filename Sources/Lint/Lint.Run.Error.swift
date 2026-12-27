public import File_System
public import Glob
public import Lint_Place

extension Lint.Run {

    public enum Error: Swift.Error, Hashable, Sendable {
        case folderNotSearchable(path: File.Path, cause: Glob.Error)
        case fileNotReadable(path: File.Path)
        case nonUTF8(path: File.Path)
        case invalidControlCatalog(Swift.String)

        case staleFixOriginal(
            path: File.Path,
            planned: [File.Path],
            published: [File.Path]
        )

        case fixPublicationFailed(
            path: File.Path,
            planned: [File.Path],
            published: [File.Path]
        )
    }
}
