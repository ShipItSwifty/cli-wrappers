import BazelKit
import GradleKit
import SwiftyShell
import Testing

/// Compiles the README samples that list no imports, and checks the argv the README quotes.
enum ReadmeSnippets {
    static func boundedOutput(shell: ShellContext) async throws {
        let output = try await Gradle(context: shell)
            .task(.assembleDebug)
            .stdout(.log(path: "build/gradle.log", append: false, tailBytes: 65_536))
            .run()
        _ = output
    }
}

@Suite("README argv")
struct ReadmeArgvTests {
    @Test("The Bazel usage sample builds the argv its comment quotes")
    func bazelUsage() {
        let shell = ShellContext(environment: [:])
        let command = Bazel(context: shell)
            .test(["//app:unit_tests"])
            .option(.config("ci"))
            .option(.buildEventJSONFile("bep.json"))
            .command()
        #expect(command.arguments == ["test", "--config=ci", "--build_event_json_file=bep.json", "//app:unit_tests"])
    }
}
