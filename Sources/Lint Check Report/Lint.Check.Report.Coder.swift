#if Check
    extension Lint.Check.Report {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("schema", JSON.Number<Swift.Int>()),
                JSON.Member("scope", Lint.Check.Report.Scope.coder),
                JSON.Member("profile", Lint.Check.Profile.Digest.coder),
                JSON.Member("commitment", Lint.Check.Report.Commitment.coder),
                JSON.Member("subjects", JSON.Array(Lint.Check.Subject.coder)),
                JSON.Member("references", JSON.Array(Lint.Check.Reason.coder)),
                JSON.Member("measurements", JSON.Array(Lint.Check.Measurement.coder)),
                JSON.Member("artifactEvidence", JSON.Array(Lint.Check.Artifact.Evidence.coder)),
                JSON.Member("controlEvidence", JSON.Array(Lint.Check.Rule.Control.Evidence.coder))
            )

            public init() {}
        }
    }

    extension Lint.Check.Report.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Report
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Report {
            let output = try object.parse(&input)
            guard output.0 == Lint.Check.Report.schema else {
                throw .typeMismatch(expected: "source report schema 10", got: "other schema")
            }
            return Lint.Check.Report(
                scope: output.1,
                profile: output.2,
                commitment: output.3,
                subjects: output.4,
                references: output.5,
                measurements: output.6,
                artifacts: output.7,
                controls: output.8
            )
        }

        public func serialize(
            _ output: borrowing Lint.Check.Report,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            let report = copy output
            try object.serialize(
                (
                    Lint.Check.Report.schema,
                    report.scope,
                    report.profile,
                    report.commitment,
                    report.subjects,
                    report.references,
                    report.measurements,
                    report.artifacts,
                    report.controls
                ),
                into: &buffer
            )
        }
    }
#endif
