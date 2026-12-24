#if Rule
    public import SwiftSyntax

    extension StringLiteralExprSyntax {

        public var content: Swift::String? {
            guard segments.count == 1,
                let segment = segments.first,
                let stringSegment = segment.as(StringSegmentSyntax.self)
            else { return nil }
            return stringSegment.content.text
        }
    }
#endif
