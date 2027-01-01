#if Check
    public import JSON

    extension Lint.Check.Measurement {
        public struct Coder: JSON.Coding {
            let object = JSON.Object(
                JSON.Member("engine", Lint.Check.Engine.ID.coder),
                JSON.Member("subject", Lint.Check.Subject.coder),
                JSON.Member("activeRules", JSON.Array(Lint.Check.Rule.ID.coder)),
                JSON.Member("applicableRules", JSON.Array(Lint.Check.Rule.ID.coder)),
                JSON.Member("files", JSON.Array(JSON.String())),
                JSON.Member("observations", JSON.Array(Lint.Check.Rule.Observation.coder)),
                JSON.Member("suppressions", JSON.Array(Lint.Check.Finding.coder)),
                JSON.Member("repairs", JSON.Array(Lint.Check.Repair.Evidence.coder)),
                JSON.Member("controls", JSON.Array(Lint.Check.Rule.Control.Evidence.coder)),
                JSON.Member("verdict", Lint.Check.Measurement.Verdict.coder)
            )

            public init() {}
        }
    }

    extension Lint.Check.Measurement.Coder {
        public typealias Input = JSON.Span.Stream
        public typealias Output = Lint.Check.Measurement
        public typealias Failure = JSON.Error

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Lint.Check.Measurement {
            let output = try object.parse(&input)
            return Lint.Check.Measurement(
                engine: output.0,
                subject: output.1,
                rules: .init(active: output.2, applicable: output.3),
                files: output.4,
                observations: output.5,
                suppressions: output.6,
                repairs: output.7,
                controls: output.8,
                verdict: output.9
            )
        }

        public func serialize(
            _ output: borrowing Lint.Check.Measurement,
            into buffer: inout Buffer
        ) throws(JSON.Error) {
            let measurement = copy output
            try object.serialize(
                (
                    measurement.engine,
                    measurement.subject,
                    measurement.rules.active,
                    measurement.rules.applicable,
                    measurement.files,
                    measurement.observations,
                    measurement.suppressions,
                    measurement.repairs,
                    measurement.controls,
                    measurement.verdict
                ),
                into: &buffer
            )
        }
    }
#endif
