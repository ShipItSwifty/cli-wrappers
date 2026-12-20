import SwiftyShell
import Testing

@testable import GradleKit

@Suite("GradleKit — task helpers and flags")
struct GradleKitHelpersTests {

    // MARK: - Variant task names

    @Test(
        "variantTask upper-cases only the first character of each segment",
        arguments: [
            (GradleTask.variantTask(prefix: "assemble", variant: "release"), "assembleRelease"),
            (GradleTask.variantTask(prefix: "bundle", variant: "stagingRelease"), "bundleStagingRelease"),
            (GradleTask.variantTask(prefix: "bundle", flavor: "free", variant: "release"), "bundleFreeRelease"),
            (GradleTask.variantTask(prefix: "bundle", flavor: "freeTier", variant: "release"), "bundleFreeTierRelease"),
            (GradleTask.variantTask(prefix: "assemble", flavor: "", variant: "debug"), "assembleDebug"),
            (GradleTask.variantTask(prefix: "test", variant: "debug", suffix: "UnitTest"), "testDebugUnitTest"),
        ]
    )
    func variantTaskNames(task: GradleTask, expected: String) {
        #expect(task.name == expected)
    }

    @Test("Variant factories match AGP task names")
    func variantFactories() {
        #expect(GradleTask.assemble(variant: "prodRelease").name == "assembleProdRelease")
        #expect(GradleTask.bundle(variant: "release") == .bundleRelease)
        #expect(GradleTask.lint(variant: "debug") == .lintDebug)
        #expect(GradleTask.unitTest(variant: "debug") == .testDebugUnitTest)
        #expect(GradleTask.connectedAndroidTest(variant: "debug") == .connectedDebugAndroidTest)
        #expect(GradleTask.managedDeviceAndroidTest(device: "pixel6Api34", variant: "debug").name == "pixel6Api34DebugAndroidTest")
    }

    @Test("A flavor goes before the variant; nil or empty adds no segment")
    func flavoredFactories() {
        #expect(GradleTask.assemble(variant: "debug", flavor: "paid").name == "assemblePaidDebug")
        #expect(GradleTask.bundle(variant: "release", flavor: "free").name == "bundleFreeRelease")
        #expect(GradleTask.bundle(variant: "release", flavor: "freeTier").name == "bundleFreeTierRelease")
        #expect(GradleTask.assemble(variant: "release", flavor: "") == .assembleRelease)
        #expect(GradleTask.assemble(variant: "release", flavor: nil) == .assembleRelease)
        #expect(GradleTask.linkFramework(configuration: "release", target: "iosArm64") == .linkReleaseFrameworkIosArm64)
    }

    // MARK: - Task options

    @Test("filteringTests appends a --tests pair per pattern")
    func filteringTests() {
        let task = GradleTask.testDebugUnitTest.filteringTests(["com.example.A.one", "com.example.B"])
        #expect(task.name == "testDebugUnitTest")
        #expect(task.arguments == ["testDebugUnitTest", "--tests", "com.example.A.one", "--tests", "com.example.B"])
    }

    @Test("filteringTests with no patterns leaves the task unchanged")
    func filteringTestsEmpty() {
        #expect(GradleTask.testDebugUnitTest.filteringTests([]) == .testDebugUnitTest)
    }

    @Test("appendingOptions keeps earlier options and a custom task renders its name")
    func appendingOptions() {
        let task = GradleTask("detekt", options: [GradleTaskOption("--auto-correct")])
            .appendingOptions([GradleTaskOption("--config", "two words.yml")])
        #expect(task.arguments == ["detekt", "--auto-correct", "--config", "two words.yml"])
        #expect(task.options == ["--auto-correct", "--config", "two words.yml"])
        #expect(GradleTask.test.appendingOptions([]) == .test)
        #expect(GradleTask(":app:detekt").arguments == [":app:detekt"])
        #expect(GradleTask.clean.qualified(module: "  ").arguments == ["clean"])
        #expect(GradleTask.clean.qualified(module: ":lib:").arguments == [":lib:clean"])
    }

    @Test(
        "Task options render Gradle's spelling",
        arguments: [
            (GradleTaskOption.rerun, ["--rerun"]),
            (.tests("com.example.*Test"), ["--tests", "com.example.*Test"]),
            (.tests("-leading dash"), ["--tests", "-leading dash"]),
            (.failFast, ["--fail-fast"]),
            (.noFailFast, ["--no-fail-fast"]),
            (.debugJVM, ["--debug-jvm"]),
            (.noDebugJVM, ["--no-debug-jvm"]),
            (.testDryRun, ["--test-dry-run"]),
            (.noTestDryRun, ["--no-test-dry-run"]),
            (GradleTaskOption("--auto-correct"), ["--auto-correct"]),
        ] as [(GradleTaskOption, [String])]
    )
    func taskOptions(option: GradleTaskOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test("Typed options follow their own task on the full command line")
    func taskOptionsInCommand() {
        let command = Gradle(context: ShellContext(environment: [:]), fileExists: { _ in false })
            .flag(.offline)
            .task(GradleTask.unitTest(variant: "debug").appendingOptions([.tests("com.example.A"), .failFast]))
            .task(GradleTask.lint.appendingOptions([.rerun]))
            .command()
        #expect(
            command.arguments == ["--offline", "testDebugUnitTest", "--tests", "com.example.A", "--fail-fast", "lint", "--rerun"])
    }

    @Test("qualified(module:) preserves task options")
    func qualifiedPreservesOptions() {
        let task = GradleTask.testDebugUnitTest
            .filteringTests(["com.example.A"])
            .qualified(module: "app")
        #expect(task.arguments == [":app:testDebugUnitTest", "--tests", "com.example.A"])
    }
}
