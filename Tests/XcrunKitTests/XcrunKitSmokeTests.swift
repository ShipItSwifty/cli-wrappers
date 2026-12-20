import Foundation
import SwiftyShell
import Testing

@testable import XcrunKit

#if os(macOS)
/// Runs the real tools, so it needs an Xcode toolchain. Set `XCODE_CLI_SMOKE_TESTS=1` to enable.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["XCODE_CLI_SMOKE_TESTS"] == "1"))
struct XcodeCLISmokeTests {
    @Test func xcrunReportsVersion() async throws {
        let output = try await Xcrun(executablePath: "/usr/bin/xcrun").version().timeout(.seconds(20)).run()
        #expect(output.stdout.contains("xcrun version"))
    }

    @Test func simctlRecognizesReboot() async throws {
        let output = try await Simctl(launcher: .xcrun(path: "/usr/bin/xcrun")).help("reboot").timeout(.seconds(20)).run()
        #expect((output.stdout + output.stderr).contains("Usage: simctl reboot <device>"))
    }

    @Test func xcresulttoolReportsVersion() async throws {
        let output = try await XCResultTool(launcher: .xcrun(path: "/usr/bin/xcrun")).version().timeout(.seconds(20)).run()
        #expect(output.stdout.contains("xcresulttool version"))
    }
}
#endif
