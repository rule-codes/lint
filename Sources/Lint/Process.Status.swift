internal import Process

extension Process.Status {

    internal var code: Swift.Int32 {
        switch self {
        case .exited(let code): code
        case .signaled(let signal), .stopped(let signal): Swift.Int32(clamping: -Swift.Int64(signal))
        }
    }
}
