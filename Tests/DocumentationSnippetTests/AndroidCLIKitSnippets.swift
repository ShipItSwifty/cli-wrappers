import AndroidCLIKit
import Foundation
import SwiftyShell

/// Compiles the Swift samples in AndroidCLIKit's DocC catalog and doc comments. Never called.
enum AndroidCLIKitSnippets {
    /// A sample in `Sources/AndroidCLIKit/AndroidCLI.swift`.
    static func androidCLISample1(shell: ShellContext) async throws {
        let cli = AndroidCLI(context: shell).sdk("/opt/android-sdk")

        // Structured project description
        let description = try await cli.describe(projectDir: ".").run()

        // Current UI windows and every element in them
        let json = try await cli.layout(device: "emulator-5554").run().stdout
        let windows = try AndroidCLIOutputParser.layoutWindows(from: json)
        let elements = windows.flatMap(\.flattenedElements)
        _ = cli
        _ = description
        _ = json
        _ = windows
        _ = elements
    }

    /// A sample in `Sources/AndroidCLIKit/AndroidCLIKit.docc/AndroidCLIKit.md`.
    static func androidCLIKitCatalogSample1(shell: ShellContext) async throws {
        let cli = AndroidCLI(context: shell).sdk("/opt/android-sdk")

        let launch = try await cli.runApp(.apks(["app-debug.apk"]), device: "emulator-5554", activity: ".MainActivity").run()
        let layout = try await cli.layout(device: "emulator-5554").run()
        let windows = try AndroidCLIOutputParser.layoutWindows(from: layout.stdout)
        let elements = windows.flatMap(\.flattenedElements)
        _ = cli
        _ = launch
        _ = layout
        _ = windows
        _ = elements
    }

    /// A sample in `Sources/AndroidCLIKit/AndroidCLI+Build.swift`.
    static func androidCLISample2() {
        // ":app" in the current workspace
        let gradleTarget = AndroidCLIBuildReference(target: ":app")

        // "bazel://?//app:app"
        let bazelTarget = AndroidCLIBuildReference(system: .bazel, target: "//app:app")

        // "/work/app?:app@debug"
        let pathTarget = AndroidCLIBuildReference(path: "/work/app", target: ":app@debug")
        _ = gradleTarget
        _ = bazelTarget
        _ = pathTarget
    }

    /// A sample in `Sources/AndroidCLIKit/AndroidCLI+Deployment.swift`.
    static func androidCLISample3(cli: AndroidCLI) {
        // Prebuilt APKs
        let prebuilt = cli.install(.apks(["base.apk", "split.apk"]), device: "emulator-5554")

        // Build ":app" first, passing "--offline" to Gradle
        let built = cli.install(.build(AndroidCLIBuildReference(target: ":app"), buildArguments: ["--offline"]))
        _ = prebuilt
        _ = built
    }

    /// A sample in `Sources/AndroidCLIKit/AndroidCLI+Deployment.swift`.
    static func androidCLISample4(cli: AndroidCLI) {
        // Label elements with the tool's default detection settings
        let annotated = cli.screenCapture(output: "screen.png", annotate: .defaults)

        // Tune the detection
        let tuned = cli.screenCapture(annotate: AndroidCLIScreenAnnotation(features: .greedy, threshold: 20))
        _ = annotated
        _ = tuned
    }

    /// A sample in `Sources/AndroidCLIKit/AndroidCLIOutput.swift`.
    static func androidCLIOutputSample(json: String) throws {
        let windows = try AndroidCLIOutputParser.layoutWindows(from: json)
        let signIn = windows.flatMap(\.flattenedElements).first { $0.text == "Sign in" }
        _ = windows
        _ = signIn
    }

    /// A sample in `Sources/AndroidCLIKit/AndroidCLI+Input.swift`.
    static func androidCLIInputSample(cli: AndroidCLI) {
        let tap = cli.inputTap(selector: .text("Sign in").and(.clickable()), device: "emulator-5554")
        _ = tap
    }

    /// A sample in `Sources/AndroidCLIKit/AndroidCLI+Input.swift`.
    static func androidCLISelectorSample() {
        let login = AndroidCLISelector.id("com.example.app:id/login").and(.clickable())
        let price = AndroidCLISelector.text("1,299")
        _ = login
        _ = price
    }
}
