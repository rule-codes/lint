#if Rule
    extension Idiom.Copy {
        struct Conversion {
            let table: Swift::String
            let value: Swift::String?
            let lacks: Swift::Bool
            let chains: Swift::Bool
        }
    }

    extension Idiom.Copy.Conversion {
        func isAnswered(by other: Self) -> Swift::Bool {
            value != nil && value == other.value && table == other.table
        }
    }
#endif
