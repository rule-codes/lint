#if Rule
    import Lint
    import Lint_Engine
    import Lint_Place
    import Lint_Rule_Test_Support
    import SwiftParser
    import SwiftSyntax
    import Testing
    import Text

    @testable import Lint_Rule_Memory

    extension `Lint.Rule Tests` {
        @Suite
        struct `unmarked secret Tests` {
            @Suite struct Unit {}
            @Suite struct `Edge Case` {}
        }
    }

    extension `Lint.Rule Tests`.`unmarked secret Tests` {
        static func findings(in source: String) -> [Diagnostic.Record] {
            let parsed = Lint.Source.parsed(from: source, file: Lint.Source.Name("test.swift"))
            return Lint.Rule.`unmarked secret`.observe(parsed, .note).findings
        }
    }

    extension `Lint.Rule Tests`.`unmarked secret Tests`.Unit {
        @Test(
            arguments: [
                "public func code(for message: [UInt8], key: [UInt8]) -> [UInt8] { hash(message, key) }",
                "public func derive(from password: [Byte], salt: [Byte]) -> [Byte] { stretch(password, salt) }",
                "public func open(passphrase: String) { unlock(passphrase) }",
                "public func exchange(sharedSecret: borrowing Span<UInt8>) { expand(sharedSecret) }",
                "public func connect(apiKey: Swift::String) { send(apiKey) }",
                "public func extract(inputKeyingMaterial: some Sequence<Byte>) { mix(inputKeyingMaterial) }",
                "public struct Client { public init(id: String, clientSecret: String) { self.secret = clientSecret } }",
                "public extension Signer { func sign(privateKey bytes: InlineArray<32, UInt8>) { run(bytes) } }",
                "public struct PrivateKey { public init(rawRepresentation: [UInt8]) { self.scalar = rawRepresentation } }",
                "extension Curve.PrivateKey { public init?(_ pem: String) { self.init(parsing: pem) } }",
                "public struct Key { public init?(_ bytes: [UInt8]) { self.bytes = bytes } }",
                "public func seal(key: RawSpan) { CPU.Secret.release(key); encrypt(key) }",
            ]
        )
        func `a public declaration that takes an unmarked secret is found`(source: String) {
            let findings = `Lint.Rule Tests`.`unmarked secret Tests`.findings(in: source)
            #expect(findings.count == 1, "\(source)")
        }

        @Test(
            arguments: [
                "public func code(key: [UInt8]) -> [UInt8] { CPU.Secret.mark(key.span.bytes); return hash(key) }",
                "public func open(key: [UInt8]) { let scalar = CPU.Secret.mark(load(key)); use(scalar) }",
                "public func sign(key: [UInt8]) { run(prepare(key)) }\nfunc prepare(_ key: [UInt8]) { CPU.Secret.mark(key.span.bytes) }",
                "public func sign(key: [UInt8]) { outer(key) }\nfunc outer(_ k: [UInt8]) { inner(k) }\nfunc inner(_ k: [UInt8]) { CPU.Secret.mark(k.span.bytes) }",
                "public struct PrivateKey { public init(_ bytes: [UInt8]) { self.scalar = Limbs(bytes) } }\nstruct Limbs { init(_ bytes: [UInt8]) { CPU.Secret.mark(bytes.span.bytes) } }",
                "public struct PrivateKey { public init(pem: String) { self.init(der: decode(pem)) }\n public init(der: [UInt8]) { CPU.Secret.mark(der.span.bytes) } }",
                "public func use(key: [UInt8]) { _ = Scalar(key).marked }\nextension Scalar { var marked: Self { CPU.Secret.mark(value) } }",
            ]
        )
        func `a mark in the declaration or in what it calls in the file passes`(source: String) {
            let findings = `Lint.Rule Tests`.`unmarked secret Tests`.findings(in: source)
            #expect(findings.isEmpty, "\(source)")
        }
    }

    extension `Lint.Rule Tests`.`unmarked secret Tests`.`Edge Case` {
        @Test(
            arguments: [
                "func code(key: [UInt8]) -> [UInt8] { hash(key) }",
                "public func verify(_ signature: [UInt8], publicKey: [UInt8]) -> Bool { check(signature, publicKey) }",
                "public func verify(signature: [UInt8], key: IETF.RFC.`8017`.Key) -> Bool { check(signature, key) }",
                "public func value(forKey key: String) -> Int? { storage[key] }",
                "public func value<Key>(forKey key: Key) -> Int? { storage[key] }",
                "public func get(cacheKey: [UInt8]) -> Int? { storage[cacheKey] }",
                "public func name(secretName: String, passwordLength: Int) { use(secretName) }",
                "public func set(password: Password) { store(password) }",
                "public protocol Signing { func sign(privateKey: [UInt8]) }",
                "public struct PublicKey { public init(rawRepresentation: [UInt8]) { self.bytes = rawRepresentation } }",
                "public struct Key { public init(modulus: [UInt8], exponent: [UInt8]) { self.modulus = modulus } }",
                "public func put(_ key: [UInt8], _ value: [UInt8]) { table[key] = value }",
                "public func remove(attributeKey: [UInt8]) { table[attributeKey] = nil }",
            ]
        )
        func `what takes no secret in raw form is passed over`(source: String) {
            let findings = `Lint.Rule Tests`.`unmarked secret Tests`.findings(in: source)
            #expect(findings.isEmpty, "\(source)")
        }

        @Test
        func `a mark in a helper of another file of the package passes`() {
            var index = Lint.Source.Index()
            index.merge(.collect(from: Parser.parse(source: "func derive(_ secret: [Byte]) { CPU.Secret.mark(secret.span.bytes) }")))
            let source = "public func binder(earlySecret: [Byte]) -> [Byte] { derive(earlySecret) }"
            let parsed = Lint.Source.parsed(from: source, file: Lint.Source.Name("test.swift"), index: index)
            #expect(Lint.Rule.`unmarked secret`.observe(parsed, .note).findings.isEmpty)
        }

        @Test
        func `the finding is a note`() {
            let findings = `Lint.Rule Tests`.`unmarked secret Tests`.findings(in: "public func open(password: String) { use(password) }")
            #expect(findings.first?.severity == .note)
        }
    }
#endif
