#if Rule
    import Lint
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing

    @testable import Lint_Rule_Idiom

    extension `Lint.Rule Tests` {
        @Suite
        struct `scan in loop Tests` {
            @Suite struct Unit {}
            @Suite struct Integration {}
        }
    }

    extension `Lint.Rule Tests`.`scan in loop Tests` {
        static func findings(in source: String, file: String = "Sources/Store/Store.swift") -> [Diagnostic.Record] {
            Lint.Rule.`scan in loop`.observe(Lint.Source.parsed(from: source, file: Lint.Source.Name(file)), .warning).findings
        }
    }

    extension `Lint.Rule Tests`.`scan in loop Tests`.Unit {
        @Test(arguments: [
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first(where: { $0.id == id }) } }",
            "func f(_ rows: [Row], _ ids: [Int]) -> [Row?] { ids.map { id in rows.first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { var i = 0; while i < ids.count { _ = rows.filter { $0.id == ids[i] }; i += 1 } }",
            "struct S { let rows: [Row]; func f(_ ids: [Int]) -> [Int] { ids.filter { id in self.rows.contains { $0.id == id } } } }",
            "func f(_ rows: [Row], _ ids: [Int]) -> [Int?] { ids.map { id in rows.firstIndex(where: { $0.id == id }) } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.sorted().first { $0.id == id } } }",
            "func f(_ s: S, _ ids: [Int]) { for id in ids { _ = s.all().first { $0.id == id } } }",
            "func f(_ gs: [G]) { for g in gs { let rows = g.rows; for id in g.ids { _ = rows.first { $0.id == id } } } }",
        ])
        func `a search over a collection declared outside the loop is found`(source: String) {
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: source).count == 1)
        }

        @Test
        func `a search over the rows of a fetch is left to reduced fetch`() {
            let source = """
                func f(_ db: borrowing SQLite.Connection, _ ids: [Int]) throws -> [Row?] {
                  let rows = try Row.fetch.all(db, maximum: 500)
                  return ids.map { id in rows.first { $0.id == id } }
                }
                """
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: source).isEmpty)
        }

        @Test
        func `census's ordering of expected findings is found, and its grouped fix is clean`() {
            let scan = """
                func normalized(_ rules: [Rule], _ expected: [Finding]) -> [Finding] {
                  rules.flatMap { rule in Rule.ordered(expected.filter { $0.rule == rule }) }
                }
                """
            let grouped = """
                func normalized(_ rules: [Rule], _ expected: [Finding]) -> [Finding] {
                  let byRule = Dictionary(grouping: expected, by: \\.rule)
                  return rules.flatMap { rule in Rule.ordered(byRule[rule] ?? []) }
                }
                """
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: scan).count == 1)
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: grouped).isEmpty)
        }

        @Test(arguments: [
            "func f(_ rows: [Row]) -> Row? { rows.first { $0.isOpen } }",
            "func f(_ groups: [Group]) { for group in groups { _ = group.rows.filter { $0.isOpen } } }",
            "func f(_ ids: [Int]) -> [Int] { let known = [1, 2]; return ids.filter { id in known.contains { $0 == id } } }",
            "func f(_ names: [String]) -> [String] { names.filter { name in Kind.allCases.contains { $0.rawValue == name } } }",
            "func f(_ ids: [Int], _ seen: Set<Int>) -> [Int] { ids.filter { seen.contains($0) } }",
            "func f(_ rows: [Row]) { for row in rows.filter({ $0.isOpen }) { print(row) } }",
            "func f(_ groups: [[Row]]) -> [[Row]] { groups.map { $0.filter { $0.isOpen } } }",
            "func f(_ es: [E], _ q: String?) -> [E] { es.filter { e in q.map { q in e.tags.contains { $0 == q } } ?? true } }",
            "func f(_ cs: [C], _ ids: [Int]) { for i in ids { _ = cs[i].calls.contains { $0 == i } } }",
            "func f(_ rows: [Row]) { for kind in [Kind.a, .b] { _ = rows.filter { $0.kind == kind } } }",
            "func f(_ rows: [Row]) { for kind in Kind.allCases { _ = rows.filter { $0.kind == kind } } }",
            "func f(_ rows: [Row]) -> [Row?] { [\"a\", \"b\"].lazy.map { n in rows.first { $0.name == n } } }",
            "func f(_ rows: [Row], _ ids: Set<Int>?) -> [Row] { ids.map { ids in rows.filter { ids.contains($0.id) } } ?? [] }",
        ])
        func `a search outside a loop, or over the element, a literal or a static list, is clean`(source: String) {
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: source).isEmpty)
        }

        @Test(arguments: [
            "func f(_ ns: [N], _ ps: [N]) -> Bool { ns.contains(where: { n in ps.contains { n.matches($0) } }) }",
            "func f(_ rows: [Row], _ ps: [String]) -> [Row] { rows.filter { row in ps.contains { row.name.hasPrefix($0) } } }",
            "func f(_ rows: [Row], _ q: Query) { for r in q.rules { _ = rows.first { !r.covers($0) || $0.matches(r) } } }",
            "func f(_ rows: [Row], _ ds: [Int]) { for d in ds { _ = rows.filter { entry in return entry.depth < d } } }",
            "func f(_ boxes: [Int: Box], _ parts: [Part]) { for p in parts { _ = boxes.contains { $0.key != p.id && $0.value.overlaps(p.box) } } }",
        ])
        func `a search by a comparison other than equality is clean`(source: String) {
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: source).isEmpty)
        }

        @Test(arguments: [
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { $0.id.isEqual(id) } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { ids.contains($0.id) } } }",
            "func f(_ rows: [Row], _ ns: [N]) { for n in ns { _ = rows.first { $0.id == n.id && $0.matches(n) } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { $0.depth > 0 } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { $0.has(.open) } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { $0.id != id } } }",
        ])
        func `an equality search and a search by one side alone are still found`(source: String) {
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: source).count == 1)
        }

        @Test
        func `a test file is not read`() {
            let source = "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { $0.id == id } } }"
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: source, file: "Tests/Store Tests/Store Tests.swift").isEmpty)
        }
    }

    extension `Lint.Rule Tests`.`scan in loop Tests`.Integration {
        @Test
        func `controls hold`() {
            let outcomes = Lint.Rule.`scan in loop`.outcomes()
            #expect(outcomes.contains { $0.expected.count > 0 })
            for outcome in outcomes { #expect(outcome.holds, "\(outcome)") }
        }
    }

    extension `Lint.Rule Tests`.`scan in loop Tests`.Unit {
        @Test(arguments: [
            "func f(_ rows: [Row], _ ids: [Int]) { var i = 0; repeat { _ = rows.first { $0.id == ids[i] }; i += 1 } while i < 3 }",
            "func f(_ rows: [Row], _ ids: [Int]) { while more() { for id in ids { _ = rows.first { $0.id == id } } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { ids.map({ id in rows.first { $0.id == id } }) }",
            "func f(_ rows: [Row], _ ids: [Int]) { ids.map { (id: Int) in rows.first { (row: Row) in row.id == id } } }",
            "func f(_ rows: [Row]?, _ ids: [Int]) { for id in ids { _ = rows?.first { $0.id == id } } }",
            "func f(_ rows: [Row]?, _ ids: [Int]) { for id in ids { _ = rows!.first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = (rows).first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { ($0.id == id) } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { let a = $0; return a.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { !id.isEmpty } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { $0.id !== id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { $0.id + id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { $0.has(id, 1) } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { has($0, id) } } }",
            "func f(_ rows: [Row], _ ids: [Int]) -> [Row] { try ids.map { id in rows.first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) -> [Row] { try ids.map { id in rows.first { $0.id == id } } + [] }",
            "func f(_ rows: [Row], _ ids: [Int]) -> [Row] { ids.lazy.map { id in rows.first { $0.id == id } } }",
            "let all = ids.map { id in rows.first { $0.id == id } }",
            "let other = rows, kept = 1; let all = ids.map { id in other.first { $0.id == id } }",
            "var known = [1]; let all = ids.map { id in known.first { $0 == id } }",
            "func a() { let rows = [1] }; let all = ids.map { id in rows.first { $0 == id } }",
            "struct S { var a: [Row] { get { ids.map { id in rows.first { $0.id == id } } } } }",
            "struct S { init(_ rows: [Row]) { for id in ids { _ = rows.first { $0.id == id } } } }",
        ])
        func `a search in any kind of loop, through any spelling of the collection, is found`(source: String) {
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: source).count == 1)
        }

        @Test(arguments: [
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first(id) } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = .first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = Table.first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = Table.rows.first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = (rows, 1).first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = [1].first { $0 == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = load(id).first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = .all.first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { let near = rows; _ = near.first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { func g() { _ = rows.first { $0.id == id } } } }",
            "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { run { _ = $0.first { $0.id == id } } } }",
            "func f(_ groups: [G]) { for g in groups { for id in ids { _ = g.first { $0.id == id } } } }",
            "func f(_ groups: [G]) { groups.map { g in ids.map { id in g.first { $0.id == id } } } }",
            "func f(_ groups: [G]) { groups.map { (_ g: G) in ids.map { id in g.first { $0.id == id } } } }",
            "func f(_ rows: [Row]) { run { id in rows.first { $0.id == id } } }",
            "func f(_ rows: [Row]) { group.run { id in rows.first { $0.id == id } } }",
            "func f(_ rows: [Row]) { let g = { id in rows.first { $0.id == id } } }",
            "func f(_ rows: [Row], _ ids: Int?) -> Row? { try ids.map { id in rows.first { $0.id == id } } ?? nil }",
            "func f(_ rows: [Row], _ ids: Int?) async -> Row? { await ids.map { id in rows.first { $0.id == id } } ?? nil }",
            "func f(_ rows: [Row]) { [1, 2].map { id in rows.first { $0.id == id } } }",
            "let known = [1]; let all = ids.map { id in known.first { $0 == id } }",
            "let known = [1: 2]; let all = ids.map { id in known.first { $0 == id } }",
            "func f(_ ids: [Int]) { let known = [1: 2]; for id in ids { _ = known.first { $0.key == id } } }",
            "struct S { let known = [1]; func f(_ ids: [Int]) { for id in ids { _ = known.first { $0 == id } } } }",
        ])
        func `a call that searches nothing, or nothing that outlives the loop, is clean`(source: String) {
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: source).isEmpty)
        }

        @Test(arguments: [
            "$0.depth > id", "$0.depth >= id", "$0.depth <= id", "range ~= $0 && $0 < id", "!($0.depth < id)", "$0.isOpen || $0.depth < id",
            "$0.names.contains { $0.hasPrefix(id) }", "!!($0.covers(id))",
        ])
        func `a search whose test orders or matches two sides is clean`(test: String) {
            #expect(`Lint.Rule Tests`.`scan in loop Tests`.findings(in: "func f(_ rows: [Row], _ ids: [Int]) { for id in ids { _ = rows.first { \(test) } } }").isEmpty)
        }

        @Test
        func `the finding is at the name of the search`() {
            let findings = `Lint.Rule Tests`.`scan in loop Tests`.findings(in: "func f(_ rows: [Row]) {\n  for id in ids {\n    _ = rows.first { $0.id == id }\n  }\n}")
            #expect(findings.map(\.location.line) == [3])
            #expect(findings.map(\.location.column) == [14])
        }
    }
#endif
