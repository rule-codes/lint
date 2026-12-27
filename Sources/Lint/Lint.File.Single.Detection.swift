internal import Byte
public import File_System
public import Lint_Place
internal import Version

extension Lint.File.Single {

    public enum Detection: Swift.Sendable {}
}

extension Lint.File.Single.Detection {

    public static let header: Swift.String = "swift-linter-tools-version:"

    public static func detect(at consumerPackageRoot: File.Path) -> File.Path? {
        let candidate: File.Path = consumerPackageRoot / "Lint.swift"

        let source: Swift.String
        do throws(File.System.Read.Full.Error) {
            source = try Lint.File.Single.contents(of: candidate)
        } catch {
            return nil
        }
        return Self.hasMagicComment(in: source) ? candidate : nil
    }

    internal static func hasMagicComment(in source: Swift.String) -> Swift.Bool {
        let lines = source.split(maxSplits: 30, omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        for line in lines.prefix(30) where line.contains(Self.header) {
            return Self.isToolsVersion(line.drop { $0 != ":" }.dropFirst())
        }
        return false
    }

    fileprivate static func isToolsVersion(_ text: Swift.Substring) -> Swift.Bool {
        var version = text.drop { $0 == " " || $0 == "\t" }
        while let last = version.last, last == " " || last == "\t" {
            version = version.dropLast()
        }
        var input = ArraySlice([Byte](utf8: Swift.String(version)))
        do throws(Version.Tools.Parser.Error) {
            _ = try Version.Tools.parser.parse(&input)
        } catch {
            return false
        }
        return input.isEmpty
    }
}
