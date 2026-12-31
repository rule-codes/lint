public import Lint_Place

extension Lint.License.Header {

    @frozen public enum Refusal: Equatable {
        case partial
        case interleaved
        case missingCopyright
        case missingLicenseGrant
    }
}
