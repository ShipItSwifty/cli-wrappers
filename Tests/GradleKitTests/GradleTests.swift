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
            ({ @Sendable in $0.help() }, ["--no-daemon", "--help"]),
            ({ @Sendable in $0.version() }, ["--no-daemon", "--version"]),
            ({ @Sendable in $0.status() }, ["--no-daemon", "--status"]),
            ({ @Sendable in $0.stop() }, ["--no-daemon", "--stop"]),
            ({ @Sendable in $0.foreground() }, ["--no-daemon", "--foreground"]),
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
        #expect(Self.gradle().foreground().task(.clean).command().arguments == ["clean"])
        #expect(Self.gradle().help().task(.clean).command().arguments == ["clean"])
        #expect(Self.gradle().custom(["help"]).trailingArguments(["--x"]).tasks([.build]).command().arguments == ["build"])
    }

    // MARK: - End of built-in options

    @Test("endOfBuiltInOptions puts -- after the global options and before the tasks, in either call order")
    func endOfBuiltInOptions() {
        let command = Self.gradle()
            .task(GradleTask("profileReport").appendingOptions([GradleTaskOption("--profile", "fast")]))
            .endOfBuiltInOptions()
            .flag(.offline)
            .property(.versionCode(7))
            .jvmArgs("-Xmx1g")
            .command()
        #expect(
            command.arguments == [
                "--offline", "-Dorg.gradle.jvmargs=-Xmx1g", "-PversionCode=7", "--", "profileReport", "--profile", "fast",
            ])
    }

    @Test("endOfBuiltInOptions is idempotent, false removes it, and it persists across appended tasks")
    func endOfBuiltInOptionsTwice() {
        #expect(Self.gradle().endOfBuiltInOptions().endOfBuiltInOptions().task(.clean).command().arguments == ["--", "clean"])
        #expect(Self.gradle().endOfBuiltInOptions().endOfBuiltInOptions(false).task(.clean).command().arguments == ["clean"])
        #expect(Self.gradle().endOfBuiltInOptions().task(.clean).task(.build).command().arguments == ["--", "clean", "build"])
    }

    @Test(
        "endOfBuiltInOptions renders before tasks only, never before another operation",
        arguments: [
            ({ @Sendable in $0.help() }, ["--help"]),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.status() }, ["--status"]),
            ({ @Sendable in $0.stop() }, ["--stop"]),
            ({ @Sendable in $0.foreground() }, ["--foreground"]),
            ({ @Sendable in $0.custom(["clean"]) }, ["clean"]),
            ({ @Sendable in $0 }, ["--", "clean"]),
        ] as [(@Sendable (Gradle) -> Gradle, [String])]
    )
    func endOfBuiltInOptionsSkipsOperations(build: @Sendable (Gradle) -> Gradle, expected: [String]) {
        #expect(build(Self.gradle().endOfBuiltInOptions().task(.clean)).command().arguments == expected)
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
            (.noParallel, ["--no-parallel"]),
            (.maxWorkers(2), ["--max-workers=2"]),
            (.configureOnDemand, ["--configure-on-demand"]),
            (.noConfigureOnDemand, ["--no-configure-on-demand"]),
            (.isolatedProjects, ["--isolated-projects"]),
            (.noIsolatedProjects, ["--no-isolated-projects"]),
            (.priority(.low), ["--priority", "low"]),
            (.watchFS, ["--watch-fs"]),
            (.noWatchFS, ["--no-watch-fs"]),
            (.continueAfterFailure, ["--continue"]),
            (.noContinue, ["--no-continue"]),
            (.continuous, ["--continuous"]),
            (.noRebuild, ["--no-rebuild"]),
            (.dryRun, ["--dry-run"]),
            (.excludeTask(.lint), ["-x", "lint"]),
            (.excludeTask(GradleTask.lint.qualified(module: "app")), ["-x", ":app:lint"]),
            (.offline, ["--offline"]),
            (.gradleUserHome("/tmp/gradle home"), ["--gradle-user-home", "/tmp/gradle home"]),
            (.includeBuild("../build-logic"), ["--include-build", "../build-logic"]),
            (.initScript("-init.gradle"), ["--init-script", "-init.gradle"]),
            (.projectCacheDir("/tmp/cache dir"), ["--project-cache-dir", "/tmp/cache dir"]),
            (.projectDir("./android"), ["--project-dir", "./android"]),
            (.systemProperty(key: "org.gradle.caching", value: "two words"), ["-Dorg.gradle.caching=two words"]),
            (.quiet, ["--quiet"]),
            (.warn, ["--warn"]),
            (.info, ["--info"]),
            (.debug, ["--debug"]),
            (.stacktrace, ["--stacktrace"]),
            (.fullStacktrace, ["--full-stacktrace"]),
            (.showVersion, ["--show-version"]),
            (.console(.plain), ["--console", "plain"]),
            (.consoleUnicode(.disable), ["--console-unicode", "disable"]),
            (.nonInteractive, ["--non-interactive"]),
            (.dependencyVerification(.lenient), ["--dependency-verification", "lenient"]),
            (.exportKeys, ["--export-keys"]),
            (.refreshKeys, ["--refresh-keys"]),
            (.updateLocks(["com.example:library", "com.example:other"]), ["--update-locks", "com.example:library,com.example:other"]),
            (.updateLocks([]), ["--update-locks", ""]),
            (.writeLocks, ["--write-locks"]),
            (.writeVerificationMetadata([.sha256, .pgp]), ["--write-verification-metadata", "sha256,pgp"]),
            (.warningMode(.fail), ["--warning-mode", "fail"]),
            (.configurationCacheProblems(.warn), ["--configuration-cache-problems", "warn"]),
            (.problemsReport, ["--problems-report"]),
            (.noProblemsReport, ["--no-problems-report"]),
            (.profile, ["--profile"]),
            (.propertyUpgradeReport, ["--property-upgrade-report"]),
            (.taskGraph, ["--task-graph"]),
            (.scan, ["--scan"]),
            (.noScan, ["--no-scan"]),
            (.develocityURL("https://develocity.example.test"), ["--develocity-url", "https://develocity.example.test"]),
            (.develocityPluginVersion("4.4.0"), ["--develocity-plugin-version", "4.4.0"]),
            (GradleFlag("--project-cache-dir", "/tmp/cache dir"), ["--project-cache-dir", "/tmp/cache dir"]),
        ] as [(GradleFlag, [String])]
    )
    func flags(flag: GradleFlag, expected: [String]) {
        #expect(flag.arguments == expected)
    }

    @Test("Flag value sets list the values gradle --help documents")
    func modes() {
        #expect(GradleWarningMode.allCases.map(\.rawValue) == ["all", "fail", "summary", "none"])
        #expect(GradleConsole.allCases.map(\.rawValue) == ["plain", "colored", "auto", "rich", "verbose"])
        #expect(GradleConsoleUnicode.allCases.map(\.rawValue) == ["auto", "disable", "enable"])
        #expect(GradlePriority.allCases.map(\.rawValue) == ["normal", "low"])
        #expect(GradleDependencyVerificationMode.allCases.map(\.rawValue) == ["strict", "lenient", "off"])
        #expect(GradleConfigurationCacheProblems.allCases.map(\.rawValue) == ["warn", "fail"])
        #expect(GradleVerificationChecksum.allCases.map(\.rawValue) == ["md5", "sha1", "sha256", "sha512", "pgp"])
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
