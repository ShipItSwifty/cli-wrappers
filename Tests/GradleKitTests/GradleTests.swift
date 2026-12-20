import Foundation
import SwiftyShell
import Synchronization
import Testing

@testable import GradleKit

@Suite("Gradle")
struct GradleTests {
    private static func gradle(fileExists: @escaping @Sendable (String) -> Bool = { _ in false }) -> Gradle {
        Gradle(context: ShellContext(environment: [:]), fileExists: fileExists)
    }

    // MARK: - Executable

    @Test("Without a wrapper the bare default falls back to gradle on PATH")
    func gradleFallback() {
        #expect(Self.gradle().task(.clean).command().executableName == "gradle")
        #expect(Self.gradle().projectDir("/definitely/not/here").task(.clean).command().executableName == "gradle")
    }

    @Test("gradlew in the project directory wins and runs from that directory")
    func projectDirectoryWrapper() {
        let command = Gradle(
            context: ShellContext(environment: [:], workingDirectory: "/elsewhere"),
            fileExists: { $0 == "./android/gradlew" }
        )
        .projectDir("./android")
        .task(.assembleDebug)
        .command()
        #expect(command.arguments == ["assembleDebug"])
        #expect(command.executableName == URL(fileURLWithPath: "./android/gradlew").path)
        #expect(command.workingDirectoryOverride == "./android")
    }

    @Test("gradlew resolves from the context or command working directory")
    func workingDirectoryWrapper() {
        let gradle = Gradle(
            context: ShellContext(environment: [:], workingDirectory: "/example"),
            fileExists: { $0 == "/example/gradlew" || $0 == "/other/gradlew" }
        )
        .task(.clean)
        #expect(gradle.command().executableName == "/example/gradlew")
        let overridden = gradle.workingDirectory("/other").command()
        #expect(overridden.executableName == "/other/gradlew")
        #expect(overridden.workingDirectoryOverride == "/other")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        let gradle = Gradle(context: ShellContext(environment: [:]), executablePath: "/opt/gradle", fileExists: { _ in true })
        #expect(gradle.task(.clean).command().executableName == "/opt/gradle")
        #expect(Self.gradle(fileExists: { _ in true }).executable("/x/gradlew").task(.clean).command().executableOverride == "/x/gradlew")
    }

    @Test("An explicit working directory wins over the project directory; nil clears it")
    func workingDirectoryPrecedence() {
        let command = Self.gradle()
            .projectDir("./android")
            .updatingConfiguration { $0.workingDirectory("/elsewhere") }
            .task(.clean)
            .command()
        #expect(command.workingDirectoryOverride == "/elsewhere")
        #expect(Self.gradle().projectDir("./android").projectDir(nil).task(.clean).command().workingDirectoryOverride == nil)
    }

    // MARK: - Argument order

    @Test("Flags, JVM args, and properties precede the tasks, in either call order")
    func argumentOrder() {
        let command = Self.gradle()
            .task(.clean)
            .property(.versionCode(42))
            .jvmArgs("-Xmx2g -Dfile.encoding=UTF-8")
            .flag(.noDaemon)
            .task(GradleTask.unitTest(variant: "debug").qualified(module: "app").filteringTests(["com.example.app.A"]))
            .flags([.buildCache, .warningMode(.all)])
            .command()
        #expect(
            command.arguments == [
                "--no-daemon", "--build-cache", "--warning-mode", "all", "-Dorg.gradle.jvmargs=-Xmx2g -Dfile.encoding=UTF-8",
                "-PversionCode=42", "clean", ":app:testDebugUnitTest", "--tests", "com.example.app.A",
            ])
    }

    @Test("Tasks, flags, and properties append in order; empty lists add nothing")
    func appenders() {
        #expect(
            Self.gradle().tasks([.clean, .bundleRelease]).task(.signingReport).command().arguments == [
                "clean", "bundleRelease", "signingReport",
            ])
        #expect(
            Self.gradle().properties([GradleProperty(key: "a", value: "1")]).property(.versionName("2.1.0")).task(.build).command()
                .arguments == ["-Pa=1", "-PversionName=2.1.0", "build"])
        #expect(Self.gradle().flag(.offline).flag(.offline).task(.build).command().arguments == ["--offline", "--offline", "build"])
        #expect(Self.gradle().tasks([]).flags([]).properties([]).command().arguments.isEmpty)
    }

    @Test("jvmArgs is idempotent and nil removes it")
    func jvmArgsTwice() {
        #expect(
            Self.gradle().jvmArgs("-Xmx1g").jvmArgs("-Xmx2g").task(.build).command().arguments == ["-Dorg.gradle.jvmargs=-Xmx2g", "build"])
        #expect(Self.gradle().jvmArgs("-Xmx1g").jvmArgs(nil).task(.build).command().arguments == ["build"])
    }

    // MARK: - Operations

    @Test(
        "Operations replace the tasks and keep the options",
        arguments: [
            ({ @Sendable in $0.version() }, ["--no-daemon", "--version"]),
            ({ @Sendable in $0.status() }, ["--no-daemon", "--status"]),
            ({ @Sendable in $0.stop() }, ["--no-daemon", "--stop"]),
            ({ @Sendable in $0.custom(["help", "--task", "assemble"]) }, ["--no-daemon", "help", "--task", "assemble"]),
            ({ @Sendable in $0.custom([]) }, ["--no-daemon"]),
        ] as [(@Sendable (Gradle) -> Gradle, [String])]
    )
    func operations(build: @Sendable (Gradle) -> Gradle, expected: [String]) {
        let command = build(Self.gradle().flag(.noDaemon).task(.clean).trailingArguments(["--x"])).command()
        #expect(command.executableName == "gradle")
        #expect(command.arguments == expected)
    }

    @Test("Appending a task after another operation replaces that operation")
    func taskReplacesOperation() {
        #expect(Self.gradle().version().task(.clean).command().arguments == ["clean"])
        #expect(Self.gradle().custom(["help"]).trailingArguments(["--x"]).tasks([.build]).command().arguments == ["build"])
    }

    // MARK: - Escape hatches

    @Test("trailingArguments follow the tasks, replace earlier ones, and survive appended tasks")
    func trailingArguments() {
        #expect(
            Self.gradle().task(.clean).trailingArguments(["--rerun"]).command().arguments == ["clean", "--rerun"])
        #expect(
            Self.gradle().task(.clean).trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["clean", "-b"])
        #expect(Self.gradle().task(.clean).trailingArguments(["-a"]).task(.build).command().arguments == ["clean", "build", "-a"])
        #expect(Self.gradle().task(.clean).trailingArguments([]).command().arguments == ["clean"])
    }

    // MARK: - Values

    @Test(
        "Flags render Gradle's spelling",
        arguments: [
            (GradleFlag.noDaemon, ["--no-daemon"]),
            (.daemon, ["--daemon"]),
            (.buildCache, ["--build-cache"]),
            (.noBuildCache, ["--no-build-cache"]),
            (.configurationCache, ["--configuration-cache"]),
            (.noConfigurationCache, ["--no-configuration-cache"]),
            (.rerunTasks, ["--rerun-tasks"]),
            (.refreshDependencies, ["--refresh-dependencies"]),
            (.parallel, ["--parallel"]),
            (.maxWorkers(2), ["--max-workers=2"]),
            (.continueAfterFailure, ["--continue"]),
            (.dryRun, ["--dry-run"]),
            (.excludeTask(.lint), ["-x", "lint"]),
            (.excludeTask(GradleTask.lint.qualified(module: "app")), ["-x", ":app:lint"]),
            (.offline, ["--offline"]),
            (.quiet, ["--quiet"]),
            (.info, ["--info"]),
            (.debug, ["--debug"]),
            (.stacktrace, ["--stacktrace"]),
            (.scan, ["--scan"]),
            (.warningMode(.fail), ["--warning-mode", "fail"]),
            (.console(.plain), ["--console", "plain"]),
            (GradleFlag("--project-cache-dir", "/tmp/cache dir"), ["--project-cache-dir", "/tmp/cache dir"]),
        ] as [(GradleFlag, [String])]
    )
    func flags(flag: GradleFlag, expected: [String]) {
        #expect(flag.arguments == expected)
    }

    @Test("Warning and console modes list the values gradle --help documents")
    func modes() {
        #expect(GradleWarningMode.allCases.map(\.rawValue) == ["all", "fail", "summary", "none"])
        #expect(GradleConsole.allCases.map(\.rawValue) == ["plain", "colored", "auto", "rich", "verbose"])
    }

    @Test("Properties render one -P argument")
    func properties() {
        #expect(GradleProperty(key: "signing.store", value: "two words").arguments == ["-Psigning.store=two words"])
        #expect(GradleProperty.versionCode(100).arguments == ["-PversionCode=100"])
        #expect(GradleProperty.versionName("2.1.0").arguments == ["-PversionName=2.1.0"])
    }

    // MARK: - Running

    @Test("Gradle runs through the injected executor")
    func runsViaMockExecutor() async throws {
        let captured = Mutex<[[String]]>([])
        let executor = MockExecutor { command, _ in
            captured.withLock { $0.append(command.arguments) }
            return ShellOutput(stdout: "BUILD SUCCESSFUL in 2s\n", stderr: "", exitCode: 0)
        }
        let output = try await Gradle(context: ShellContext(executor: executor, environment: [:]), fileExists: { _ in false })
            .task(.assembleRelease)
            .run()
        #expect(output.exitCode == 0)
        #expect(captured.withLock { $0 } == [["assembleRelease"]])
    }
}
