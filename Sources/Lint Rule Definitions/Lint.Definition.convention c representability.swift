public import Lint_Place

extension Lint.Definition {
    public static var `convention c representability`: Self {
        Lint.Definition(
            Rule::Rule(
                "convention c representability",
                statement: "`@convention(c)` function type takes `UnsafeMutablePointer<UserType>?` for a Swift-defined struct — pure "
                    + "Swift structs (including @safe wrappers) are NOT C-representable and the compiler rejects them in "
                    + "@convention(c) signatures.",
                reason: "Use `OpaquePointer?` or `UnsafeMutableRawPointer?` in the callback signature; bind the typed wrapper at the "
                    + "callback's first line.",
                basis: .judgement("PLAT-ARCH-005b"),
                fix: nil,
                check: .detector(
                    sees: "the parameters of `@convention(c)` function types that point to a named type; standard library primitives, "
                        + "lowercase C names and types of C library modules are passed over",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "swift struct pointer",
                    at: "Sources/Platform Core/SwiftStructCallback.swift",
                    "let callback: @convention(c) (UnsafeMutablePointer<Kernel.Signal.Information>?) -> Void"
                ),
                .passes(
                    "imported c structs",
                    at: "Sources/Platform Core/SignalHandler.swift",
                    "public typealias Handler = @convention(c) (Int32, UnsafeMutablePointer<siginfo_t>?, UnsafeMutableRawPointer?) "
                        + "-> Void\npublic typealias Sleep = @convention(c) (UnsafeMutablePointer<timespec>?) -> Void"
                ),
                .breach(
                    "unqualified swift struct",
                    at: "Sources/Platform Core/SwiftStructCallback.swift",
                    "let callback: @convention(c) (UnsafeMutablePointer<Information>?) -> Void"
                ),
                .passes(
                    "primitive pointer",
                    at: "Sources/Platform Core/PrimitiveCallback.swift",
                    "let callback: @convention(c) (UnsafeMutablePointer<Int32>?) -> Void"
                ),
                .passes(
                    "swift convention",
                    at: "Sources/Platform Core/SwiftCallback.swift",
                    "let callback: (UnsafeMutablePointer<Kernel.Signal.Information>?) -> Void"
                ),
            ]
        )
    }
}
