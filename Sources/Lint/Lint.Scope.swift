internal import Cardinal
public import Lint_Place
public import SwiftSyntax
internal import Text

extension Lint {

    @frozen public enum Scope {}
}

extension Lint.Scope {

    public static func record(
        at node: some SyntaxProtocol,
        in source: borrowing Lint.Source.Parsed,
        severity: Diagnostic.Severity,
        identifier: Swift::String,
        message: Swift::String
    ) -> Diagnostic.Record {
        record(
            at: node.positionAfterSkippingLeadingTrivia,
            in: source,
            severity: severity,
            identifier: identifier,
            message: message
        )
    }

    public static func record(
        at position: AbsolutePosition,
        in source: borrowing Lint.Source.Parsed,
        severity: Diagnostic.Severity,
        identifier: Swift::String,
        message: Swift::String
    ) -> Diagnostic.Record {
        let location = source.converter.location(for: position)
        return Diagnostic.Record(
            location: Source.Location(
                fileID: source.file.name.id,
                filePath: source.file.name.path,
                line: Text.Line.Number(location.line.magnitude),
                column: Text.Line.Column(_unchecked: Cardinal(location.column.magnitude))
            ),
            severity: severity,
            identifier: identifier,
            message: message
        )
    }
}

extension Lint.Source.Parsed {

    public func record(
        at node: some SyntaxProtocol,
        severity: Diagnostic.Severity,
        identifier: Swift::String,
        message: Swift::String
    ) -> Diagnostic.Record {
        Lint.Scope.record(
            at: node,
            in: self,
            severity: severity,
            identifier: identifier,
            message: message
        )
    }

    public func record(
        at position: AbsolutePosition,
        severity: Diagnostic.Severity,
        identifier: Swift::String,
        message: Swift::String
    ) -> Diagnostic.Record {
        Lint.Scope.record(
            at: position,
            in: self,
            severity: severity,
            identifier: identifier,
            message: message
        )
    }
}
