import SwiftyShell
import Testing

@testable import ReactNativeKit

@Suite("JSPackageRunner")
struct JSPackageRunnerTests {
    @Test(
        "Each runner names its executable and the arguments ahead of the CLI",
        arguments: [
            (JSPackageRunner.npx, "npx", ["expo"]),
            (.yarn, "yarn", ["expo"]),
            (.pnpm, "pnpm", ["exec", "expo"]),
            (.bun, "bunx", ["expo"]),
            (.direct(path: "node_modules/.bin/expo"), "node_modules/.bin/expo", []),
            (.custom(executable: "npm", arguments: ["exec", "--"]), "npm", ["exec", "--", "expo"]),
            (
                .npxPackage("@react-native-community/cli@latest", executable: "rnc-cli"), "npx",
                ["--package", "@react-native-community/cli@latest", "--", "rnc-cli"]
            ),
            (
                .yarnDlx("@react-native-community/cli@latest", executable: "rnc-cli"), "yarn",
                ["dlx", "--package", "@react-native-community/cli@latest", "rnc-cli"]
            ),
            (
                .pnpmDlx("@react-native-community/cli@latest", executable: "rnc-cli"), "pnpm",
                ["dlx", "--package", "@react-native-community/cli@latest", "rnc-cli"]
            ),
            (
                .bunxPackage("@react-native-community/cli@latest", executable: "rnc-cli"), "bunx",
                ["--package", "@react-native-community/cli@latest", "rnc-cli"]
            ),
            (.custom(executable: "/opt/runner"), "/opt/runner", ["expo"]),
            (.custom(executable: "npx", arguments: []), "npx", ["expo"]),
        ] as [(JSPackageRunner, String, [String])]
    )
    func runners(runner: JSPackageRunner, executable: String, prefix: [String]) {
        #expect(runner.executable == executable)
        #expect(runner.prefix(cli: "expo") == prefix)
        let command = Expo(context: ShellContext(environment: [:]), runner: runner).config().command()
        #expect(command.executableName == executable)
        #expect(command.arguments == prefix + ["config"])
    }

    @Test(
        "A package runner starts its own executable, not the wrapper's CLI name",
        arguments: [
            (
                JSPackageRunner.npxPackage("@react-native-community/cli@latest", executable: "rnc-cli"), "npx",
                ["--package", "@react-native-community/cli@latest", "--", "rnc-cli"]
            ),
            (
                .yarnDlx("@react-native-community/cli@latest", executable: "rnc-cli"), "yarn",
                ["dlx", "--package", "@react-native-community/cli@latest", "rnc-cli"]
            ),
            (
                .pnpmDlx("@react-native-community/cli@latest", executable: "rnc-cli"), "pnpm",
                ["dlx", "--package", "@react-native-community/cli@latest", "rnc-cli"]
            ),
            (
                .bunxPackage("@react-native-community/cli@latest", executable: "rnc-cli"), "bunx",
                ["--package", "@react-native-community/cli@latest", "rnc-cli"]
            ),
        ] as [(JSPackageRunner, String, [String])]
    )
    func initOutsideAProject(runner: JSPackageRunner, executable: String, prefix: [String]) {
        let command = ReactNative(context: ShellContext(environment: [:]), runner: runner)
            .initProject("Example App", pm: .yarn)
            .command()
        #expect(command.executableName == executable)
        #expect(command.arguments == prefix + ["init", "Example App", "--pm", "yarn"])
    }

    @Test("Package spec values with spaces or a leading dash stay one argument")
    func packageSpecIsOneArgument() {
        let runner = JSPackageRunner.npxPackage("-odd spec@1", executable: "-bin x")
        #expect(runner.prefix(cli: "expo") == ["--package", "-odd spec@1", "--", "-bin x"])
    }

    @Test("Runners compare and hash by case and payload")
    func equality() {
        #expect(JSPackageRunner.direct(path: "a") == .direct(path: "a"))
        #expect(JSPackageRunner.direct(path: "a") != .direct(path: "b"))
        #expect(JSPackageRunner.custom(executable: "npm") == .custom(executable: "npm", arguments: []))
        #expect(Set([JSPackageRunner.npx, .npx, .pnpm]).count == 2)
        #expect(JSPackageRunner.npxPackage("a", executable: "b") == .npxPackage("a", executable: "b"))
        #expect(JSPackageRunner.npxPackage("a", executable: "b") != .pnpmDlx("a", executable: "b"))
    }

    @Test("Build modes render per platform and pass other names through")
    func buildModes() {
        #expect(NativeBuildMode.debug.xcodeConfiguration == "Debug")
        #expect(NativeBuildMode.release.xcodeConfiguration == "Release")
        #expect(NativeBuildMode.debug.gradleVariant == "debug")
        #expect(NativeBuildMode.release.gradleVariant == "release")
        #expect(NativeBuildMode.other("Staging").xcodeConfiguration == "Staging")
        #expect(NativeBuildMode.other("freeDebug").gradleVariant == "freeDebug")
        #expect(Set([NativeBuildMode.debug, .debug, .other("debug")]).count == 2)
    }

    @Test("A mode built from a name is exactly .other and is not canonicalized")
    func buildModeFromName() {
        #expect(NativeBuildMode("Staging") == .other("Staging"))
        #expect(NativeBuildMode("Staging").xcodeConfiguration == "Staging")
        #expect(NativeBuildMode("freeDebug").gradleVariant == "freeDebug")
        #expect(NativeBuildMode("Debug") == .other("Debug"))
        #expect(NativeBuildMode("Debug") != .debug)
        #expect(NativeBuildMode("Debug").gradleVariant == "Debug")
        #expect(NativeBuildMode("") == .other(""))
        let configuration = "Ad Hoc"
        #expect(
            Expo(context: ShellContext(environment: [:])).runIOS(configuration: NativeBuildMode(configuration)).command().arguments
                == ["expo", "run:ios", "--configuration=Ad Hoc"])
    }
}
