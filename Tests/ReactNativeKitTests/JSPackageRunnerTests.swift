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

    @Test("Runners compare and hash by case and payload")
    func equality() {
        #expect(JSPackageRunner.direct(path: "a") == .direct(path: "a"))
        #expect(JSPackageRunner.direct(path: "a") != .direct(path: "b"))
        #expect(JSPackageRunner.custom(executable: "npm") == .custom(executable: "npm", arguments: []))
        #expect(Set([JSPackageRunner.npx, .npx, .pnpm]).count == 2)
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
}
