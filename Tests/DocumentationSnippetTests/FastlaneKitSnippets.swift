import FastlaneKit
import SwiftyShell

enum FastlaneKitSnippets {
    static func runLane(shell: ShellContext) async throws {
        let output = try await Fastlane(context: shell, bundlerPath: "bundle")
            .environments(["staging"])
            .lane("beta", platform: "ios", options: ["build_number": "42"])
            .run()
        _ = output
    }
}
