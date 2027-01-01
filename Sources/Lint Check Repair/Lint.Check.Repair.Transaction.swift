#if Check
    import Git

    extension Lint.Check.Repair {
        public struct Transaction: Sendable {
            public init() {}
        }
    }

    extension Lint.Check.Repair.Transaction {

        public func apply(_ members: [Member]) -> Result<Void, Lint.Check.Reason> {
            guard !members.isEmpty else {
                return .failure(.init(code: "empty-transaction", detail: "no repair subjects"))
            }
            var identities: Swift.Set<Swift.String> = []
            for member in members {
                guard identities.insert(member.subject.identity).inserted else {
                    return .failure(.init(code: "duplicate-subject", detail: member.subject.identity))
                }
                if let reason = validate(member) { return .failure(reason) }
            }

            var journal: [(files: Lint.Check.Repair.Disk, operation: Lint.Check.Repair.Operation)] = []
            for member in members {
                for operation in member.plan.operations {
                    switch publish(operation, files: member.files, journal: &journal) {
                    case .success: break

                    case .failure(let reason):
                        return rollback(journal, after: reason)
                    }
                }
            }
            for member in members {
                for postcondition in member.plan.postconditions {
                    switch postcondition {
                    case .file(let path, let expected):
                        switch member.files.read(path) {
                        case .success(let contents):
                            guard Lint.Check.Files.digest(of: contents) == expected else {
                                return rollback(
                                    journal,
                                    after: .init(
                                        code: "postcondition",
                                        detail: "digest mismatch at \(member.subject.identity):\(path)"
                                    )
                                )
                            }

                        case .failure(let reason): return rollback(journal, after: reason)
                        }

                    case .absent(let path):
                        guard !member.files.exists(path) else {
                            return rollback(
                                journal,
                                after: .init(
                                    code: "postcondition",
                                    detail: "file exists at \(member.subject.identity):\(path)"
                                )
                            )
                        }
                    }
                }
            }
            return .success(())
        }

        private func validate(_ member: Member) -> Lint.Check.Reason? {
            let plan = member.plan
            guard plan.subject == member.subject else {
                return .init(code: "stale-subject", detail: member.subject.identity)
            }
            guard plan.profile == member.profile else {
                return .init(code: "stale-profile", detail: member.profile.hex)
            }
            guard plan.sources == member.sources else {
                return .init(code: "stale-sources", detail: member.sources.hex)
            }
            if let refusal = plan.refusals.first {
                return .init(code: "repair-refusal", detail: refusal.reason.detail)
            }
            return validate(plan.operations)
        }

        private func publish(
            _ operation: Lint.Check.Repair.Operation,
            files: Lint.Check.Repair.Disk,
            journal: inout [(files: Lint.Check.Repair.Disk, operation: Lint.Check.Repair.Operation)]
        ) -> Result<Void, Lint.Check.Reason> {
            let expected = operation.expected
            switch operation.edit {
            case .rewrite(let path, let replacement):
                switch files.read(path.description) {
                case .failure(let reason): return .failure(reason)

                case .success(let original):
                    guard Lint.Check.Files.digest(of: original) == expected else {
                        return .failure(.init(code: "stale-file", detail: path.description))
                    }
                    switch files.write(path.description, replacement) {
                    case .failure(let reason): return .failure(reason)

                    case .success:
                        journal.append(
                            (
                                files,
                                .rewrite(
                                    path: path,
                                    expected: Lint.Check.Files.digest(of: replacement),
                                    replacement: original
                                )
                            )
                        )
                        return .success(())
                    }
                }

            case .create(let path, let contents):
                guard !files.exists(path.description) else {
                    return .failure(.init(code: "create-collision", detail: path.description))
                }
                switch files.write(path.description, contents) {
                case .failure(let reason): return .failure(reason)

                case .success:
                    journal.append((files, .delete(path: path, expected: Lint.Check.Files.digest(of: contents))))
                    return .success(())
                }

            case .move(let from, let to):
                guard !files.exists(to.description) else {
                    return .failure(.init(code: "move-collision", detail: to.description))
                }
                switch files.read(from.description) {
                case .failure(let reason): return .failure(reason)

                case .success(let contents):
                    guard Lint.Check.Files.digest(of: contents) == expected else {
                        return .failure(.init(code: "stale-file", detail: from.description))
                    }
                    switch files.move(from.description, to.description) {
                    case .failure(let reason): return .failure(reason)

                    case .success:
                        journal.append((files, .move(from: to, to: from, expected: Lint.Check.Files.digest(of: contents))))
                        return .success(())
                    }
                }

            case .delete(let path):
                switch files.read(path.description) {
                case .failure(let reason): return .failure(reason)

                case .success(let contents):
                    guard Lint.Check.Files.digest(of: contents) == expected else {
                        return .failure(.init(code: "stale-file", detail: path.description))
                    }
                    switch files.delete(path.description) {
                    case .failure(let reason): return .failure(reason)

                    case .success:
                        journal.append((files, .create(path: path, contents: contents)))
                        return .success(())
                    }
                }
            }
        }

        private func rollback(
            _ journal: [(files: Lint.Check.Repair.Disk, operation: Lint.Check.Repair.Operation)],
            after reason: Lint.Check.Reason
        ) -> Result<Void, Lint.Check.Reason> {
            var ignored: [(files: Lint.Check.Repair.Disk, operation: Lint.Check.Repair.Operation)] = []
            for entry in journal.reversed() {
                if case .failure(let rollback) = publish(
                    entry.operation,
                    files: entry.files,
                    journal: &ignored
                ) {
                    return .failure(
                        .init(
                            code: "rollback",
                            detail: "\(reason.detail); rollback: \(rollback.detail)"
                        )
                    )
                }
            }
            return .failure(reason)
        }

        private func validate(_ operations: [Lint.Check.Repair.Operation]) -> Lint.Check.Reason? {
            var paths: Swift.Set<Git.Path> = []
            for operation in operations {
                for path in operation.edit.paths {
                    guard paths.insert(path).inserted else {
                        return .init(code: "path-collision", detail: path.description)
                    }
                }
            }
            return nil
        }
    }
#endif
