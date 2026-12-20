import Foundation
import GradleKit
import SwiftyShell

/// Compiles the Swift samples in GradleKit's DocC catalog and doc comments. Never called.
enum GradleKitSnippets {
    /// A sample in `Sources/GradleKit/Gradle.swift`.
    static func gradleSample1(shell: ShellContext) async throws {
        // Build a release AAB
        let output = try await Gradle(context: shell)
            .projectDir("./android")
            .flag(.noDaemon)
            .task(.bundleRelease)
            .run()

        // Run one unit test class
        let result = try await Gradle(context: shell)
            .task(GradleTask.unitTest(variant: "debug").filteringTests(["com.example.app.LoginTest"]))
            .run()
        _ = output
        _ = result
    }

    /// A sample in `Sources/GradleKit/Gradle.swift`.
    static func gradleSample2(shell: ShellContext) async throws {
        let output = try await Gradle(context: shell)
            .task(.bundleRelease)
            .stdout(.log(path: "build/gradle.log", append: false, tailBytes: 65_536, tee: .stdout))
            .stderr(.tee)
            .run()
        _ = output
    }

    /// A sample in `Sources/GradleKit/GradleFlag.swift`.
    static func gradleFlagSample1(shell: ShellContext) async throws {
        let output = try await Gradle(context: shell)
            .flags([.noDaemon, .buildCache, .warningMode(.all)])
            .task(.assembleRelease)
            .run()
        _ = output
    }

    /// A sample in `Sources/GradleKit/GradleKit.docc/GradleKit.md`.
    static func gradleKitCatalogSample1(shell: ShellContext) async throws {
        let output = try await Gradle(context: shell)
            .projectDir("./android")
            .flags([.noDaemon, .console(.plain)])
            .task(GradleTask.bundleRelease.qualified(module: "app"))
            .run()
        _ = output
    }

    /// A sample in `Sources/GradleKit/GradleProperty.swift`.
    static func gradlePropertySample1(shell: ShellContext) async throws {
        let output = try await Gradle(context: shell)
            .property(GradleProperty(key: "flavorName", value: "staging"))
            .task(.bundleRelease)
            .run()
        _ = output
    }

    /// A sample in `Sources/GradleKit/GradleTask.swift`.
    static func gradleTaskSample1(shell: ShellContext) async throws {
        let output = try await Gradle(context: shell)
            .task(.bundleRelease)
            .run()
        _ = output
    }

    /// A sample in `Sources/GradleKit/GradleTask.swift`.
    static func gradleTaskSample2() async throws {
        // bundleFreeRelease
        let bundle = GradleTask.variantTask(prefix: "bundle", flavor: "free", variant: "release")
        // testDebugUnitTest
        let unitTest = GradleTask.variantTask(prefix: "test", variant: "debug", suffix: "UnitTest")
        _ = bundle
        _ = unitTest
    }

    /// A sample in `Sources/GradleKit/GradleTask.swift`.
    static func gradleTaskSample3() async throws {
        let task = GradleTask.unitTest(variant: "debug")
            .qualified(module: "app")
            .filteringTests(["com.example.FooTest.testBar"])
        // → :app:testDebugUnitTest --tests com.example.FooTest.testBar
        _ = task
    }

    /// A sample in `Sources/GradleKit/GradleTaskOption.swift`.
    static func gradleTaskOptionSample1() {
        let task = GradleTask.unitTest(variant: "debug")
            .appendingOptions([.tests("com.example.app.LoginTest"), .failFast, .rerun])
        // testDebugUnitTest --tests com.example.app.LoginTest --fail-fast --rerun

        let detekt = GradleTask("detekt").appendingOptions([GradleTaskOption("--auto-correct")])
        _ = detekt
        _ = task
    }

    /// A sample in `Sources/GradleKit/GradleTask.swift`.
    static func gradleTaskSample4() {
        let rerunnable = GradleTask.test.appendingOptions([.failFast, .rerun])
        // → test --fail-fast --rerun
        _ = rerunnable
    }
}
