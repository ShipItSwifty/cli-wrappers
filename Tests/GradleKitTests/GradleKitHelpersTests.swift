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

    @Test("Flavored factories keep their existing output")
    func flavoredFactories() {
        #expect(GradleTask.assemble(flavor: "paid", variant: "debug").name == "assemblePaidDebug")
        #expect(GradleTask.bundle(flavor: "free", variant: "release").name == "bundleFreeRelease")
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
        let task = GradleTask("detekt", options: ["--auto-correct"]).appendingOptions(["--build-upon-default-config"])
        #expect(task.arguments == ["detekt", "--auto-correct", "--build-upon-default-config"])
        #expect(GradleTask(":app:detekt").arguments == [":app:detekt"])
        #expect(GradleTask.clean.qualified(module: "  ").arguments == ["clean"])
        #expect(GradleTask.clean.qualified(module: ":lib:").arguments == [":lib:clean"])
    }

    @Test("qualified(module:) preserves task options")
    func qualifiedPreservesOptions() {
        let task = GradleTask.testDebugUnitTest
            .filteringTests(["com.example.A"])
            .qualified(module: "app")
        #expect(task.arguments == [":app:testDebugUnitTest", "--tests", "com.example.A"])
    }
}
