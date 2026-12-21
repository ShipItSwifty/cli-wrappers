import BazelKit
import SwiftyShell
import XcrunKit

/// Compiles the README's usage sample with exactly its imports. Never called.
enum ReadmeUsageSnippet {
    static func usage() async throws {
        let shell = ShellContext()

        let boot = try await Simctl(context: shell).boot(device: "A1B2-…").run()

        let summary = try await XCResultTool(context: shell)
            .testResultsSummary(path: "build/tests.xcresult", compact: true)
            .run()
        print(summary.stdout)

        let command = Bazel(context: shell)
            .test(["//app:unit_tests"])
            .option(.config("ci"))
            .option(.buildEventJSONFile("bep.json"))
            .command()
        // command.arguments == ["test", "--config=ci", "--build_event_json_file=bep.json", "//app:unit_tests"]
        _ = boot
        _ = command
    }
}
