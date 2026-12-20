import SwiftyShell
import Testing

@testable import GradleKit

@Suite("GradleTask — built-in tasks")
struct GradleBuiltInTaskTests {
    @Test(
        "Built-in tasks render no options at Gradle's defaults",
        arguments: [
            (GradleTask.assemble, ["assemble"]),
            (.check, ["check"]),
            (.help(), ["help"]),
            (.tasks(), ["tasks"]),
            (.projects, ["projects"]),
            (.properties(), ["properties"]),
            (.buildEnvironment, ["buildEnvironment"]),
            (.javaToolchains, ["javaToolchains"]),
            (.dependencies(), ["dependencies"]),
            (.dependencyInsight(dependency: "com.example:library"), ["dependencyInsight", "--dependency", "com.example:library"]),
            (.outgoingVariants(), ["outgoingVariants"]),
            (.resolvableConfigurations(), ["resolvableConfigurations"]),
            (.artifactTransforms(), ["artifactTransforms"]),
            (.wrapper(), ["wrapper"]),
            (.initBuild(), ["init"]),
            (.updateDaemonJvm(), ["updateDaemonJvm"]),
        ] as [(GradleTask, [String])]
    )
    func defaults(task: GradleTask, expected: [String]) {
        #expect(task.arguments == expected)
    }

    @Test(
        "Built-in task options render the spelling gradle help --task lists",
        arguments: [
            (GradleTask.help(task: GradleTask.assembleRelease.qualified(module: "app")), ["help", "--task", ":app:assembleRelease"]),
            (
                .tasks(all: true, group: "build", groups: ["help", "build setup"], provenance: true, types: true),
                ["tasks", "--all", "--group", "build", "--groups", "help", "--groups", "build setup", "--provenance", "--types"]
            ),
            (.tasks(all: false, provenance: false, types: false), ["tasks", "--no-all", "--no-provenance", "--no-types"]),
            (.properties(property: "version"), ["properties", "--property", "version"]),
            (.dependencies(configuration: "releaseRuntimeClasspath"), ["dependencies", "--configuration", "releaseRuntimeClasspath"]),
            (
                .dependencyInsight(
                    dependency: "com.example:library", configuration: "debugCompileClasspath", singlePath: true, allVariants: true),
                [
                    "dependencyInsight", "--dependency", "com.example:library", "--configuration", "debugCompileClasspath", "--single-path",
                    "--all-variants",
                ]
            ),
            (
                .dependencyInsight(dependency: "-dash", singlePath: false, allVariants: false),
                ["dependencyInsight", "--dependency", "-dash", "--no-single-path", "--no-all-variants"]
            ),
            (.outgoingVariants(variant: "apiElements", all: true), ["outgoingVariants", "--variant", "apiElements", "--all"]),
            (.outgoingVariants(all: false), ["outgoingVariants", "--no-all"]),
            (
                .resolvableConfigurations(configuration: "compileClasspath", all: true, recursive: true),
                ["resolvableConfigurations", "--configuration", "compileClasspath", "--all", "--recursive"]
            ),
            (.resolvableConfigurations(all: false, recursive: false), ["resolvableConfigurations", "--no-all", "--no-recursive"]),
            (.artifactTransforms(type: "com.example.Transform"), ["artifactTransforms", "--type", "com.example.Transform"]),
        ] as [(GradleTask, [String])]
    )
    func reportOptions(task: GradleTask, expected: [String]) {
        #expect(task.arguments == expected)
    }

    @Test("wrapper renders every option")
    func wrapper() {
        let task = GradleTask.wrapper(
            gradleVersion: "9.9.4",
            distributionType: .all,
            gradleDistributionURL: "https://example.test/gradle 9.zip",
            gradleDistributionSHA256Sum: "abc123",
            networkTimeout: 10_000,
            retries: 3,
            retryBackOffMilliseconds: 500,
            validateURL: true
        )
        #expect(
            task.arguments == [
                "wrapper", "--gradle-version", "9.9.4", "--distribution-type", "ALL", "--gradle-distribution-url",
                "https://example.test/gradle 9.zip", "--gradle-distribution-sha256-sum", "abc123", "--network-timeout", "10000",
                "--retries", "3", "--retry-back-off-ms", "500", "--validate-url",
            ])
        #expect(
            GradleTask.wrapper(gradleVersion: "latest", distributionType: .bin, validateURL: false).arguments == [
                "wrapper", "--gradle-version", "latest", "--distribution-type", "BIN", "--no-validate-url",
            ])
    }

    @Test("init renders every option")
    func initBuild() {
        let task = GradleTask.initBuild(
            type: .kotlinApplication,
            dsl: .kotlin,
            projectName: "example app",
            package: "com.example.app",
            testFramework: .junitJupiter,
            javaVersion: 21,
            into: "./generated",
            insecureProtocol: .upgrade,
            splitProject: true,
            incubating: true,
            comments: true,
            useDefaults: true,
            overwrite: true
        )
        #expect(
            task.arguments == [
                "init", "--type", "kotlin-application", "--dsl", "kotlin", "--project-name", "example app", "--package",
                "com.example.app", "--test-framework", "junit-jupiter", "--java-version", "21", "--into", "./generated",
                "--insecure-protocol", "UPGRADE", "--split-project", "--incubating", "--comments", "--use-defaults", "--overwrite",
            ])
        #expect(
            GradleTask.initBuild(splitProject: false, incubating: false, comments: false, useDefaults: false, overwrite: false)
                .arguments == [
                    "init", "--no-split-project", "--no-incubating", "--no-comments", "--no-use-defaults", "--no-overwrite",
                ])
        #expect(
            GradleTask.initBuild(type: GradleInitType("custom-type"), testFramework: GradleTestFramework("custom")).arguments == [
                "init", "--type", "custom-type", "--test-framework", "custom",
            ])
    }

    @Test("updateDaemonJvm renders every option")
    func updateDaemonJvm() {
        #expect(
            GradleTask.updateDaemonJvm(jvmVersion: 21, jvmVendor: .adoptium, nativeImageCapable: true).arguments == [
                "updateDaemonJvm", "--jvm-version", "21", "--jvm-vendor", "ADOPTIUM", "--native-image-capable",
            ])
        #expect(
            GradleTask.updateDaemonJvm(jvmVendor: GradleJVMVendor("EXAMPLE"), nativeImageCapable: false).arguments == [
                "updateDaemonJvm", "--jvm-vendor", "EXAMPLE", "--no-native-image-capable",
            ])
    }

    @Test("Built-in tasks keep their options when qualified and take more task options after them")
    func composition() {
        let task = GradleTask.dependencies(configuration: "releaseRuntimeClasspath")
            .qualified(module: "app")
            .appendingOptions([.rerun])
        #expect(task.arguments == [":app:dependencies", "--configuration", "releaseRuntimeClasspath", "--rerun"])

        let command = Gradle(context: ShellContext(environment: [:]), fileExists: { _ in false })
            .flag(.offline)
            .task(.help(task: .assembleRelease))
            .task(.tasks(all: true))
            .command()
        #expect(command.arguments == ["--offline", "help", "--task", "assembleRelease", "tasks", "--all"])
    }

    @Test("Value sets list what gradle help --task documents for Gradle 9.9.4")
    func values() {
        #expect(GradleDistributionType.allCases.map(\.rawValue) == ["ALL", "BIN"])
        #expect(GradleDSL.allCases.map(\.rawValue) == ["groovy", "kotlin"])
        #expect(GradleInsecureProtocol.allCases.map(\.rawValue) == ["ALLOW", "FAIL", "UPGRADE", "WARN"])
        #expect(
            [
                GradleInitType.basic, .cppApplication, .cppLibrary, .groovyApplication, .groovyGradlePlugin, .groovyLibrary,
                .javaApplication, .javaGradlePlugin, .javaLibrary, .kotlinApplication, .kotlinGradlePlugin, .kotlinLibrary, .pom,
                .scalaApplication, .scalaLibrary, .swiftApplication, .swiftLibrary,
            ].map(\.rawValue) == [
                "basic", "cpp-application", "cpp-library", "groovy-application", "groovy-gradle-plugin", "groovy-library",
                "java-application", "java-gradle-plugin", "java-library", "kotlin-application", "kotlin-gradle-plugin",
                "kotlin-library", "pom", "scala-application", "scala-library", "swift-application", "swift-library",
            ])
        #expect(
            [
                GradleTestFramework.cpptest, .junit, .junitJupiter, .kotlintest, .scalatest, .spock, .testng, .xctest,
            ].map(\.rawValue) == ["cpptest", "junit", "junit-jupiter", "kotlintest", "scalatest", "spock", "testng", "xctest"])
        #expect(
            [
                GradleJVMVendor.adoptium, .adoptOpenJDK, .amazon, .apple, .azul, .bellsoft, .graalVM, .hewlettPackard, .ibm,
                .jetBrains, .microsoft, .oracle, .sap, .tencent,
            ].map(\.rawValue) == [
                "ADOPTIUM", "ADOPTOPENJDK", "AMAZON", "APPLE", "AZUL", "BELLSOFT", "GRAAL_VM", "HEWLETT_PACKARD", "IBM",
                "JETBRAINS", "MICROSOFT", "ORACLE", "SAP", "TENCENT",
            ])
    }
}
