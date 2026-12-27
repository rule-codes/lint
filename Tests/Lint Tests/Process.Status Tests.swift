import Process
import Testing

@testable import Lint

@Suite struct `Process.Status Tests` {

    @Test
    func `an exit code is passed on and a signal is its negative`() {
        #expect(Process.Status.exited(code: 0).code == 0)
        #expect(Process.Status.exited(code: 65).code == 65)
        #expect(Process.Status.signaled(signal: 9).code == -9)
        #expect(Process.Status.stopped(signal: 19).code == -19)
    }

    @Test
    func `the smallest signal has the largest code`() {
        #expect(Process.Status.signaled(signal: .min).code == .max)
        #expect(Process.Status.signaled(signal: .max).code == -.max)
    }
}
