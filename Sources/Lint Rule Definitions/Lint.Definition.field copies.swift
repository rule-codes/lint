public import Lint_Place

extension Lint.Definition {
    public static var `field copies`: Self {
        Self(
            Rule::Rule(
                "field copies",
                statement: "Five or more fields in a row are written by a macro, not copied by name.",
                reason: "`@Memberwise` (rule-codes/product, trait Macro) writes such an initializer, and `@Mapped` (rule-codes/sql) "
                    + "writes the conversion of a row both ways.",
                basis: .judgement(nil),
                fix: nil,
                cases: [
                    .init(
                        "parameters",
                        "‹count› parameters in a row are stored under their own names. `@Memberwise` (rule-codes/product, trait Macro) "
                            + "writes this initializer; `@Default` gives a `let` the default its parameter had."
                    ),
                    .init(
                        "value",
                        "‹count› fields in a row are copied by name from `‹base›` in a file with the row of a table. `@Mapped` "
                            + "(rule-codes/sql) writes the conversion both ways, with `@Convert` on a column of another type. It cannot yet "
                            + "write a row with a column that the value lacks; such a row and its way back stay."
                    ),
                ],
                check: .detector(
                    sees: "five or more fields in a row stored from parameters in a struct's initializer that `@Memberwise` writes as "
                        + "it stands, or, in a file with `@Table` or `@Selection`, copied by name from one value; shorter runs, converted "
                        + "values, a row of the file with a column that the value lacks or one read from the value through an optional chain, "
                        + "with its way back, and an initializer with "
                        + "another label, parameter, parameter type, attribute, default or access level are passed over, as is a public "
                        + "one with a default that names a member in a call (`.init(font: .times)`), an initializer with an escaping closure whose "
                        + "type is a name, which the macro cannot write, and a fork",
                    repair: .cheap
                )
            ),
            applies: .all([.not(.tests), .not(.path(containing: "/Generated/"))]),
            examples: [
                .breach(
                    "in an initializer",
                    at: "Sources/Idiom Core/Value.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; init(a: Int, b: Int, c: Int, d: Int, e: Int) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "with a label that differs",
                    at: "Sources/Idiom Core/Label.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; init(from a: Int, b: Int, c: Int, d: Int, e: Int) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "with a label left out",
                    at: "Sources/Idiom Core/Unlabeled.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; init(_ a: Int, b: Int, c: Int, d: Int, e: Int) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "with a parameter more",
                    at: "Sources/Idiom Core/Extra.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; init(_ marker: Void, a: Int, b: Int, c: Int, d: Int, e: Int) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "of converted values",
                    at: "Sources/Idiom Core/Converted.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; init(a: Int, b: Int, c: Int, d: Int, e: Int) { self.a = Int(a); self.b = Int(b); self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "of an inlinable initializer",
                    at: "Sources/Idiom Core/Inlinable.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; @inlinable init(a: Int, b: Int, c: Int, d: Int, e: Int) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "of an initializer usable from inline",
                    at: "Sources/Idiom Core/Usable.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; @usableFromInline init(a: Int, b: Int, c: Int, d: Int, e: Int) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "of an optional variable without a default",
                    at: "Sources/Idiom Core/Optional.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; var e: Int?; init(a: Int, b: Int, c: Int, d: Int, e: Int?) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "with another access level",
                    at: "Sources/Idiom Core/Access.swift",
                    "public struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; package init(a: Int, b: Int, c: Int, d: Int, e: Int) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "with a parameter of an opaque type",
                    at: "Sources/Idiom Core/Opaque.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: any P; init(a: Int, b: Int, c: Int, d: Int, e: some P) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .breach(
                    "with a closure that escapes",
                    at: "Sources/Idiom Core/Escaping.swift",
                    "struct S { let a: Int; let b: Int; let c: Int; let d: Int; let e: () -> Int; init(a: Int, b: Int, c: Int, d: Int, e: @escaping () -> Int) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "with an escaping closure behind a name",
                    at: "Sources/Idiom Core/Alias.swift",
                    "struct S { typealias F = () -> Int; let a: Int; let b: Int; let c: Int; let d: Int; let e: F; init(a: Int, b: Int, c: Int, d: Int, e: @escaping F) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .passes(
                    "of a public initializer with a member named in a default's call",
                    at: "Sources/Idiom Core/Default.swift",
                    "public struct S { public let a: Int; public let b: Int; public let c: Int; public let d: Int; public let e: Style; public init(a: Int, b: Int, c: Int, d: Int, e: Style = .init(font: .times)) { self.a = a; self.b = b; self.c = c; self.d = d; self.e = e } }"
                ),
                .breach(
                    "in an argument list",
                    at: "Sources/Idiom Core/Row.swift",
                    "@Table struct R {}; func f(_ r: R) -> V { V(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e) }"
                ),
                .passes(
                    "of a row with a column the value lacks",
                    at: "Sources/Idiom Core/Record.swift",
                    "@Table struct R { let id: Int; let a: Int; let b: Int; let c: Int; let d: Int; let e: Int }; extension V { init(_ r: R) { self.init(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e) } }"
                ),
                .passes(
                    "of the way back of a row with a column the value lacks",
                    at: "Sources/Idiom Core/Back.swift",
                    "@Table struct R { let id: Int; let a: Int; let b: Int; let c: Int; let d: Int; let e: Int }; extension V { init(_ r: R) { self.init(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e) } }; extension R { init(_ v: V) { self.init(id: v.id, a: v.a, b: v.b, c: v.c, d: v.d, e: v.e) } }"
                ),
                .passes(
                    "of a row with a column read through an optional chain",
                    at: "Sources/Idiom Core/Chain.swift",
                    "@Table struct R { let a: Int; let b: Int; let c: Int; let d: Int; let e: Int; let f: Int? }; extension R { init(_ v: V) { self.init(a: v.a, b: v.b, c: v.c, d: v.d, e: v.e, f: v.f?.count) } }"
                ),
                .passes(
                    "between two values",
                    at: "Sources/Idiom Core/Value Copy.swift",
                    "func f(_ r: R) -> V { V(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e) }"
                ),
                .passes(
                    "of four fields",
                    at: "Sources/Idiom Core/Four.swift",
                    "@Table struct R {}; func f(_ r: R) -> V { V(a: r.a, b: r.b, c: r.c, d: r.d) }"
                ),
                .outside(
                    "in a test target",
                    at: "Tests/Idiom Core Tests/Row Tests.swift",
                    "func f(_ r: R) -> V { V(a: r.a, b: r.b, c: r.c, d: r.d, e: r.e) }"
                ),
            ]
        )
    }
}
