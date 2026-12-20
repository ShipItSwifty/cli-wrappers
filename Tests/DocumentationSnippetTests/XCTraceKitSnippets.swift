import SwiftyShell
import XCTraceKit

/// Compiles the XCTrace documentation samples.
enum XCTraceKitSnippets {
    /// Compiles the command family sample.
    static func commandFamily(shell: ShellContext) {
        let record = XCTrace(context: shell)
            .record(.allProcesses, template: "Time Profiler", output: "build/profile.trace", timeLimit: .seconds(5))

        let hangs = XCTrace(context: shell)
            .triage("build/profile.trace", style: .hangs, format: .markdown)
        _ = record
        _ = hangs
    }

    /// Compiles the catalog sample.
    static func catalog(shell: ShellContext) {
        let record = XCTrace(context: shell)
            .record(
                .launch(executable: "build/ExampleApp.app", environment: ["MODE": "profile"]),
                template: "Time Profiler",
                output: "build/profile.trace",
                timeLimit: .seconds(10)
            )

        let calls = XCTrace(context: shell)
            .show("build/profile.trace", track: "Time Profiler", detail: .calltree("Profile"), format: .json)
        _ = record
        _ = calls
    }
}
