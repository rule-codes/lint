extension Lint.Syntax {

    public enum Identifier {}
}

extension Lint.Syntax.Identifier {

    @inlinable
    public static func unescaped(_ text: Swift::String) -> Swift::String {
        guard text.count >= 2, text.hasPrefix("`"), text.hasSuffix("`") else { return text }
        return Swift::String(text.dropFirst().dropLast())
    }

    /// The lowercased camelCase words of a name. An acronym is one word, so `URLPath` is `url` and `path`, and digits
    /// stay with the word they follow, so `sha256` is one word.
    public static func words(of name: Swift::String) -> [Swift::String] {
        var words: [Swift::String] = []
        var current = ""
        let characters = Swift::Array(name)
        for (index, character) in characters.enumerated() {
            guard character.isLetter || character.isNumber else {
                if !current.isEmpty { words.append(current.lowercased()) }
                current = ""
                continue
            }
            if character.isUppercase, let previous = current.last {
                let next = index + 1 < characters.endIndex ? characters[index + 1] : nil
                if !previous.isUppercase || next?.isLowercase == true {
                    words.append(current.lowercased())
                    current = ""
                }
            }
            current.append(character)
        }
        if !current.isEmpty { words.append(current.lowercased()) }
        return words
    }
}
