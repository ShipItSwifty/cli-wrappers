import AdbKit

/// Compiles the README's Android sample with exactly its imports. Never called.
enum ReadmeAndroidSnippet {
    static func launchActivity(shell: SnippetShell) async throws {
        let launch = Adb(context: shell)
            .device("emulator-5554")
            .amStartActivity(
                AdbIntent(
                    component: "com.example.app/.MainActivity",
                    extras: [.string("mode", "test"), .bool("debug", true)]
                ),
                wait: true
            )
            .timeout(.seconds(30))

        let output = try await launch.run()
        _ = output
    }
}
