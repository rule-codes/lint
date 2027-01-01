#if Rule
    internal import Lint
    internal import Lint_Place
    internal import Lint_Rule_Scope
    internal import SwiftSyntax

    internal enum `Memory Unmarked Secret Visitor` {
    }

    extension `Memory Unmarked Secret Visitor` {
        internal static func sites(in tree: SourceFileSyntax, index: Lint.Source.Index) -> [Lint.Rule.Site] {
            var local: Lint.Source.Index?
            return Lint.Syntax.collect(DeclSyntax.self, in: tree).compactMap { declaration in
                guard let (secret, names) = candidate(declaration), !index.reaches("Secret.mark", from: names) else { return nil }
                let file = local ?? Lint.Source.Index.collect(from: tree)
                local = file
                return file.reaches("Secret.mark", from: names) ? nil : Lint.Rule.Site(secret)
            }
        }

        private static func candidate(_ declaration: DeclSyntax) -> (secret: TokenSyntax, names: Swift::Set<Swift::String>)? {
            let parameters: FunctionParameterListSyntax
            let body: CodeBlockSyntax?
            let modifiers: DeclModifierListSyntax
            var initialized: Swift::String?
            let owner = memoryEnclosingTypeName(Syntax(declaration))
            if let function = declaration.as(FunctionDeclSyntax.self) {
                (parameters, body, modifiers) = (function.signature.parameterClause.parameters, function.body, function.modifiers)
            } else if let initializer = declaration.as(InitializerDeclSyntax.self) {
                (parameters, body, modifiers) = (initializer.signature.parameterClause.parameters, initializer.body, initializer.modifiers)
                initialized = owner
            } else {
                return nil
            }
            guard let body,
                Lint.Visibility.isDeclared(minimum: .public, in: modifiers, orExtensionAround: Syntax(declaration)),
                let secret = parameters.first(where: { memoryIsSecret($0, of: initialized, among: parameters) })
            else { return nil }
            let shadowing = Swift::Set(parameters.map { Lint.Syntax.Identifier.unescaped(($0.secondName ?? $0.firstName).text) })
            return (secret.firstName, Lint.Source.Index.references(in: body, of: owner, shadowing: shadowing))
        }
    }

    private let memorySecretTypes: Swift::Set<Swift::String> = [
        "PrivateKey", "SecretKey", "SigningKey", "PreSharedKey", "SharedSecret", "Secret", "Password", "Passphrase",
    ]

    private let memorySecretNames: [[Swift::String]] = [
        ["password"], ["passphrase"], ["passcode"], ["secret"], ["private", "key"], ["secret", "key"], ["signing", "key"],
        ["api", "key"], ["master", "key"], ["shared", "key"], ["session", "key"], ["traffic", "key"], ["mac", "key"],
        ["hmac", "key"], ["keying", "material"], ["ikm"], ["prk"],
    ]

    private let memoryOpenKeys: Swift::Set<Swift::String> = [
        "public", "pub", "attribute", "normalized", "unencoded", "primary", "foreign", "sort", "cache", "partition", "row", "idempotency", "lookup", "index", "composite",
    ]

    private enum MemorySecretShape {
        case bytes
        case text
        case other
    }

    private func memoryIsSecret(
        _ parameter: FunctionParameterSyntax,
        of owner: Swift::String?,
        among parameters: FunctionParameterListSyntax
    ) -> Swift::Bool {
        let shape = memoryShape(parameter.type)
        guard shape != .other else { return false }
        let labels = [parameter.firstName, parameter.secondName].compactMap { $0?.text }.filter { $0 != "_" }
        let paired = parameters.contains { memoryWords(($0.secondName ?? $0.firstName).text).last == "value" }
        if labels.contains(where: { memoryIsSecretName($0, of: shape, paired: paired) }) { return true }
        guard let owner else { return false }
        if memorySecretTypes.contains(owner) { return true }
        return owner == "Key" && parameters.count == 1 && shape == .bytes
            && (parameter.firstName.tokenKind == .wildcard || parameter.firstName.text == "bytes")
    }

    private func memoryIsSecretName(_ name: Swift::String, of shape: MemorySecretShape, paired: Swift::Bool) -> Swift::Bool {
        let words = memoryWords(name)
        guard !words.contains("public") else { return false }
        if memorySecretNames.contains(where: { words.suffix($0.count).elementsEqual($0) }) { return true }
        guard shape == .bytes, !paired, words.last == "key" else { return false }
        return !words.dropLast().contains(where: memoryOpenKeys.contains)
    }

    private func memoryWords(_ name: Swift::String) -> [Swift::String] {
        var words: [Swift::String] = []
        var current = ""
        let characters = Swift::Array(Lint.Syntax.Identifier.unescaped(name))
        for (index, character) in characters.enumerated() {
            let endsAcronym =
                character.isUppercase && index > 0 && characters[index - 1].isUppercase
                && index + 1 < characters.count && characters[index + 1].isLowercase
            let starts = character.isUppercase && (current.last?.isLowercase == true || endsAcronym)
            if character == "_" || character == " " || starts {
                if !current.isEmpty { words.append(current.lowercased()) }
                current = ""
            }
            if character != "_" && character != " " { current.append(character) }
        }
        if !current.isEmpty { words.append(current.lowercased()) }
        return words
    }

    private let memoryOctets: Swift::Set<Swift::String> = ["Byte", "UInt8"]

    private let memoryByteBuffers: Swift::Set<Swift::String> = [
        "Data", "RawSpan", "MutableRawSpan", "UnsafeRawBufferPointer", "UnsafeMutableRawBufferPointer",
    ]

    private let memoryByteCollections: Swift::Set<Swift::String> = [
        "Array", "ArraySlice", "ContiguousArray", "Span", "MutableSpan", "Sequence", "Collection", "RandomAccessCollection",
        "UnsafeBufferPointer", "UnsafeMutableBufferPointer", "InlineArray",
    ]

    private func memoryShape(_ type: TypeSyntax) -> MemorySecretShape {
        if let attributed = type.as(AttributedTypeSyntax.self) { return memoryShape(attributed.baseType) }
        if let optional = type.as(OptionalTypeSyntax.self) { return memoryShape(optional.wrappedType) }
        if let some = type.as(SomeOrAnyTypeSyntax.self) { return memoryShape(some.constraint) }
        if let array = type.as(ArrayTypeSyntax.self) { return memoryIsOctet(array.element) ? .bytes : .other }
        let name: Swift::String
        let arguments: GenericArgumentClauseSyntax?
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            (name, arguments) = (identifier.name.text, identifier.genericArgumentClause)
        } else if let member = type.as(MemberTypeSyntax.self) {
            (name, arguments) = (member.name.text, member.genericArgumentClause)
        } else {
            return .other
        }
        let unescaped = Lint.Syntax.Identifier.unescaped(name)
        if unescaped == "String" || unescaped == "Substring" { return .text }
        if memoryByteBuffers.contains(unescaped) { return .bytes }
        guard memoryByteCollections.contains(unescaped),
            case .type(let element) = arguments?.arguments.last?.argument,
            memoryIsOctet(element)
        else { return .other }
        return .bytes
    }

    private func memoryIsOctet(_ type: TypeSyntax) -> Swift::Bool {
        let name = type.as(IdentifierTypeSyntax.self)?.name.text ?? type.as(MemberTypeSyntax.self)?.name.text
        return name.map { memoryOctets.contains(Lint.Syntax.Identifier.unescaped($0)) } == true
    }

    private func memoryEnclosingTypeName(_ node: Syntax) -> Swift::String? {
        var current = node.parent
        while let candidate = current {
            if let declaration = Lint.Scope.Declaration.implementation(candidate) {
                let written = Lint.Scope.Declaration.written(declaration)
                let last = written.split(separator: ".").last.map { Swift::String($0) } ?? written
                return Lint.Syntax.Identifier.unescaped(last)
            }
            current = candidate.parent
        }
        return nil
    }
#endif
