public import Lint_Place

extension Lint.Syntax {

    public enum Identifier {}
}

extension Lint.Syntax.Identifier {

    @inlinable
    public static func unescaped(_ text: Swift::String) -> Swift::String {
        guard text.count >= 2, text.hasPrefix("`"), text.hasSuffix("`") else { return text }
        return Swift::String(text.dropFirst().dropLast())
    }

    public static func words(of name: Swift::String) -> [Swift::String] {
        var words: [Swift::String] = []
        var current = ""
        var index = name.startIndex
        while index < name.endIndex {
            let character = name[index]
            index = name.index(after: index)
            guard character.isLetter || character.isNumber else {
                if !current.isEmpty { words.append(current.lowercased()) }
                current = ""
                continue
            }
            if character.isUppercase, let previous = current.last {
                let next = index < name.endIndex ? name[index] : nil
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
