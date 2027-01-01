public import Lint_Place

extension Lint.Definition {
    public static var `unmarked secret`: Self {
        Self(
            Rule::Rule(
                "unmarked secret",
                statement: "A public function or initializer that takes a key, a password or a secret as bytes or text marks it "
                    + "with `CPU.Secret.mark`.",
                reason: "`rule codes secrets` judges only what the source marks, so an unmarked secret is never checked for a leak "
                    + "through time.",
                basis: .link("https://github.com/rule-codes/Issues/issues/208"),
                fix: "mark the value where it enters, `CPU.Secret.mark(key.span.bytes)` (package `cpu`)",
                check: .detector(
                    sees: "a public function or initializer with a body and a parameter in raw form (bytes or a `String`) that "
                        + "is named for a secret (`password`, `secret`, `privateKey`, `apiKey`, `keyingMaterial` and the like, "
                        + "or a `key` given as bytes), or that initializes a type such as `PrivateKey`, and that neither marks "
                        + "with `CPU.Secret.mark` nor reaches, by name through the package's own declarations, something that does; a value of a named type is "
                        + "passed over, being judged where it was made, a `key` beside a `value` is a map's; a mark that only another package makes is not seen",
                    repair: .cheap
                )
            ),
            applies: .all([.not(.tests), .not(.path(containing: "/Generated/"))]),
            examples: [
                .breach(
                    "unmarked key",
                    at: "Sources/Memory Core/Sign.swift",
                    "public func code(for message: [UInt8], key: [UInt8]) -> [UInt8] { hash(key + message) }"
                ),
                .passes(
                    "marked key",
                    at: "Sources/Memory Core/Marked.swift",
                    "public func code(for message: [UInt8], key: [UInt8]) -> [UInt8] { "
                        + "CPU.Secret.mark(key.span.bytes); return hash(key + message) }"
                ),
                .passes(
                    "marked in a helper",
                    at: "Sources/Memory Core/Helper.swift",
                    "public func sign(password: String) { take(password) }\n"
                        + "func take(_ password: String) { CPU.Secret.mark(password.utf8Span.span.bytes) }"
                ),
                .passes(
                    "public key",
                    at: "Sources/Memory Core/Verify.swift",
                    "public func verify(_ signature: [UInt8], publicKey: [UInt8]) -> Bool { check(signature, publicKey) }"
                ),
            ]
        )
    }
}
