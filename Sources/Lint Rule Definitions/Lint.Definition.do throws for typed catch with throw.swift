public import Lint_Place

extension Lint.Definition {
    public static var `do throws for typed catch with throw`: Self {
        Self(
            Rule::Rule(
                "do throws for typed catch with throw",
                statement: "bare `do { throw … } catch { … }` erases the concrete error type.",
                reason: "Use `do throws(E) { throw … } catch { … }`.",
                basis: .judgement("IMPL-075"),
                fix: nil,
                check: .detector(
                    sees: "a `do` with a `catch` and no `throws` clause whose body throws and has no unmarked `try`; nested `do` "
                        + "blocks and closures are not looked into",
                    repair: .cheap
                )
            ),
            applies: .always,
            examples: [
                .breach(
                    "bare do throw",
                    at: "Sources/Throws Consumer/BareDoThrow.swift",
                    "do { throw Read.Error.invalid } catch { handle(error) }"
                ),
                .passes(
                    "typed do",
                    at: "Sources/Throws Consumer/TypedDoThrow.swift",
                    "do throws(Read.Error) { throw .invalid } catch { handle(error) }"
                ),
                .passes(
                    "propagating try",
                    at: "Sources/Throws Consumer/DoTryAndThrow.swift",
                    "do { try load(); throw Read.Error.invalid } catch { handle(error) }"
                ),
            ]
        )
    }
}
