#if Rule
    public import Lint_Place
    public import Lint
    internal import Lint_Rule_Definitions
    internal import Lint_Rule_Scope
    internal import SwiftSyntax

    extension Lint.Rule {
        public static let `blocking call in async` = Lint.Rule(.`blocking call in async`, default: .error) { source in
            guard !Lint.Scope.Target.isTest(source.path) else { return [] }
            let visitor = BlockingCallInAsyncVisitor(viewMode: .sourceAccurate)
            visitor.walk(source.tree)
            return visitor.matches
        }
    }

    internal final class BlockingCallInAsyncVisitor: SyntaxVisitor {
        static let members: Swift::Set<Swift::String> = [
            "waitUntilExit", "readDataToEndOfFile", "readToEnd", "readData",
        ]
        static let waitLabels: Swift::Set<Swift::String> = ["timeout", "wallTimeout"]
        static let functions: Swift::Set<Swift::String> = ["usleep", "sleep", "nanosleep"]
        static let contents: Swift::Set<Swift::String> = ["contentsOf", "contentsOfFile"]
        static let readers: Swift::Set<Swift::String> = ["Data", "String", "NSData", "NSString"]

        var matches: [Lint.Rule.Site] = []

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            guard blocks(node), !awaited(node), asynchronous(Syntax(node)) else { return .visitChildren }
            matches.append(Lint.Rule.Site(node))
            return .visitChildren
        }

        private func blocks(_ call: FunctionCallExprSyntax) -> Swift::Bool {
            if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
                let name = member.declName.baseName.text
                let base = member.base?.trimmedDescription ?? ""
                if name == "sleep" { return base == "Thread" }
                if name == "run" { return base == "Process.Spawn" || base.hasSuffix("::Process.Spawn") }
                if name == "wait" { return waits(call, base: base) }
                if name == "init", Self.readers.contains(base), let label = call.arguments.first?.label?.text {
                    return Self.contents.contains(label)
                }
                if name == "read" { return call.arguments.first?.label?.text == "upToCount" }
                if name == "contents" { return call.arguments.first?.label?.text == "atPath" }
                return Self.members.contains(name)
            }
            if let reference = call.calledExpression.as(DeclReferenceExprSyntax.self) {
                let name = reference.baseName.text
                if Self.functions.contains(name) { return true }
                if Self.readers.contains(name), let label = call.arguments.first?.label?.text {
                    return Self.contents.contains(label)
                }
            }
            return false
        }

        private func waits(_ call: FunctionCallExprSyntax, base: Swift::String) -> Swift::Bool {
            guard let first = base.split(separator: ".").last?.first, !first.isUppercase else { return false }
            return call.arguments.allSatisfy { argument in
                argument.label.map { Self.waitLabels.contains($0.text) } ?? false
            }
        }

        private func awaited(_ call: FunctionCallExprSyntax) -> Swift::Bool {
            var current: Syntax? = call.parent
            while let parent = current {
                if parent.is(AwaitExprSyntax.self) { return true }
                if parent.is(TryExprSyntax.self) || parent.is(ExprListSyntax.self) || parent.is(SequenceExprSyntax.self) {
                    current = parent.parent
                    continue
                }
                return false
            }
            return false
        }

        private func asynchronous(_ node: Syntax) -> Swift::Bool {
            var current: Syntax? = node.parent
            while let parent = current {
                if let function = parent.as(FunctionDeclSyntax.self) {
                    return function.signature.effectSpecifiers?.asyncSpecifier != nil
                }
                if let initializer = parent.as(InitializerDeclSyntax.self) {
                    return initializer.signature.effectSpecifiers?.asyncSpecifier != nil
                }
                if let accessor = parent.as(AccessorDeclSyntax.self) {
                    return accessor.effectSpecifiers?.asyncSpecifier != nil
                }
                if let closure = parent.as(ClosureExprSyntax.self) {
                    return asynchronous(closure)
                }
                current = parent.parent
            }
            return false
        }

        private func asynchronous(_ closure: ClosureExprSyntax) -> Swift::Bool {
            if closure.signature?.effectSpecifiers?.asyncSpecifier != nil { return true }
            if task(closure) { return true }
            return AwaitFinder(closure).found
        }

        private func task(_ closure: ClosureExprSyntax) -> Swift::Bool {
            var current: Syntax? = closure.parent
            while let parent = current {
                if let call = parent.as(FunctionCallExprSyntax.self) {
                    let called = call.calledExpression.trimmedDescription
                    return called == "Task" || called == "Task.detached"
                }
                if parent.is(LabeledExprSyntax.self) || parent.is(LabeledExprListSyntax.self) {
                    current = parent.parent
                    continue
                }
                return false
            }
            return false
        }
    }
#endif
