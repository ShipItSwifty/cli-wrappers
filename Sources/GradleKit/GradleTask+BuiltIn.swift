import Foundation
internal import WrapperSupport

// MARK: - Gradle's built-in tasks

extension GradleTask {
    // MARK: Lifecycle

    /// `assemble` — Assemble the outputs of the project.
    public static let assemble = GradleTask("assemble")

    /// `check` — Run every verification task of the project.
    public static let check = GradleTask("check")

    // MARK: Help

    /// `help [--task <task>]` — Print Gradle's help message, or the details of one task.
    ///
    /// For Gradle's command-line usage, use ``Gradle/help()`` instead.
    ///
    /// - Parameter task: The task to describe (`--task`), e.g. `.assembleRelease` or a
    ///   module-qualified task.
    public static func help(task: GradleTask? = nil) -> GradleTask {
        var options = ArgumentList()
        options.option("--task", task?.name)
        return GradleTask(name: "help", renderedOptions: options.arguments)
    }

    /// `tasks [--all] [--group <group>] [--groups <group>]... [--provenance] [--types]` — List the
    /// tasks runnable from the project.
    ///
    /// - Parameters:
    ///   - all: `true` passes `--all` to list every task with more detail, `false` passes
    ///     `--no-all`, `nil` passes neither.
    ///   - group: Show only the tasks of this group (`--group`).
    ///   - groups: Show only the tasks of these groups, one `--groups` each.
    ///   - provenance: `true` passes `--provenance` to show where each task comes from, `false`
    ///     passes `--no-provenance`, `nil` passes neither.
    ///   - types: `true` passes `--types` to show each task's class, `false` passes `--no-types`,
    ///     `nil` passes neither.
    public static func tasks(
        all: Bool? = nil,
        group: String? = nil,
        groups: [String] = [],
        provenance: Bool? = nil,
        types: Bool? = nil
    ) -> GradleTask {
        var options = ArgumentList()
        options.toggle("all", all)
        options.option("--group", group)
        options.repeated("--groups", groups)
        options.toggle("provenance", provenance)
        options.toggle("types", types)
        return GradleTask(name: "tasks", renderedOptions: options.arguments)
    }

    /// `projects` — List the subprojects of the project.
    public static let projects = GradleTask("projects")

    /// `properties [--property <name>]` — Print the properties of the project.
    ///
    /// - Parameter property: Print only this property (`--property`).
    public static func properties(property: String? = nil) -> GradleTask {
        var options = ArgumentList()
        options.option("--property", property)
        return GradleTask(name: "properties", renderedOptions: options.arguments)
    }

    /// `buildEnvironment` — Print the build script dependencies of the project.
    public static let buildEnvironment = GradleTask("buildEnvironment")

    /// `javaToolchains` — List the Java toolchains Gradle detects.
    public static let javaToolchains = GradleTask("javaToolchains")

    // MARK: Dependency reports

    /// `dependencies [--configuration <name>]` — Print the dependency tree of the project.
    ///
    /// - Parameter configuration: Report only this configuration (`--configuration`), e.g.
    ///   `releaseRuntimeClasspath`.
    public static func dependencies(configuration: String? = nil) -> GradleTask {
        var options = ArgumentList()
        options.option("--configuration", configuration)
        return GradleTask(name: "dependencies", renderedOptions: options.arguments)
    }

    /// `dependencyInsight --dependency <notation> [--configuration <name>] [--single-path]
    /// [--all-variants]` — Explain how one dependency was selected.
    ///
    /// - Parameters:
    ///   - dependency: The dependency to explain (`--dependency`), e.g. `com.example:library`.
    ///   - configuration: The configuration to look in (`--configuration`).
    ///   - singlePath: `true` passes `--single-path` to show at most one path to the dependency,
    ///     `false` passes `--no-single-path`, `nil` passes neither.
    ///   - allVariants: `true` passes `--all-variants` to show every variant of the dependency,
    ///     `false` passes `--no-all-variants`, `nil` passes neither.
    public static func dependencyInsight(
        dependency: String,
        configuration: String? = nil,
        singlePath: Bool? = nil,
        allVariants: Bool? = nil
    ) -> GradleTask {
        var options = ArgumentList()
        options.option("--dependency", dependency)
        options.option("--configuration", configuration)
        options.toggle("single-path", singlePath)
        options.toggle("all-variants", allVariants)
        return GradleTask(name: "dependencyInsight", renderedOptions: options.arguments)
    }

    /// `outgoingVariants [--variant <name>] [--all]` — Print the variants the project publishes.
    ///
    /// - Parameters:
    ///   - variant: Report only this variant (`--variant`).
    ///   - all: `true` passes `--all` to include legacy and deprecated configurations and variants
    ///     without attributes, `false` passes `--no-all`, `nil` passes neither.
    public static func outgoingVariants(variant: String? = nil, all: Bool? = nil) -> GradleTask {
        var options = ArgumentList()
        options.option("--variant", variant)
        options.toggle("all", all)
        return GradleTask(name: "outgoingVariants", renderedOptions: options.arguments)
    }

    /// `resolvableConfigurations [--configuration <name>] [--all] [--recursive]` — Print the
    /// configurations the project can resolve.
    ///
    /// - Parameters:
    ///   - configuration: Report only this configuration (`--configuration`).
    ///   - all: `true` passes `--all` to include legacy and deprecated configurations, `false`
    ///     passes `--no-all`, `nil` passes neither.
    ///   - recursive: `true` passes `--recursive` to list every configuration the reported ones
    ///     extend, transitively, `false` passes `--no-recursive`, `nil` passes neither.
    public static func resolvableConfigurations(
        configuration: String? = nil,
        all: Bool? = nil,
        recursive: Bool? = nil
    ) -> GradleTask {
        var options = ArgumentList()
        options.option("--configuration", configuration)
        options.toggle("all", all)
        options.toggle("recursive", recursive)
        return GradleTask(name: "resolvableConfigurations", renderedOptions: options.arguments)
    }

    /// `artifactTransforms [--type <class>]` — Print the artifact transforms the project can run.
    ///
    /// - Parameter type: Report only transforms of this class (`--type`).
    public static func artifactTransforms(type: String? = nil) -> GradleTask {
        var options = ArgumentList()
        options.option("--type", type)
        return GradleTask(name: "artifactTransforms", renderedOptions: options.arguments)
    }

    // MARK: Build setup

    /// **Mutating**: `wrapper [options]` — Generate or update the Gradle Wrapper files
    /// (`gradlew`, `gradlew.bat`, and `gradle/wrapper/`) in the project.
    ///
    /// - Parameters:
    ///   - gradleVersion: The Gradle version the wrapper runs (`--gradle-version`), e.g. `9.9.4`,
    ///     or one of the labels `latest`, `release-candidate`, `release-milestone`,
    ///     `release-nightly`, and `nightly`.
    ///   - distributionType: The distribution the wrapper downloads (`--distribution-type`).
    ///   - gradleDistributionURL: The URL to download the distribution from
    ///     (`--gradle-distribution-url`).
    ///   - gradleDistributionSHA256Sum: The SHA-256 sum of the distribution
    ///     (`--gradle-distribution-sha256-sum`).
    ///   - networkTimeout: The timeout, in milliseconds, of the wrapper's network operations
    ///     (`--network-timeout`).
    ///   - retries: The number of download retries (`--retries`).
    ///   - retryBackOffMilliseconds: The initial back-off between retries, in milliseconds, doubled
    ///     after each failure (`--retry-back-off-ms`).
    ///   - validateURL: `true` passes `--validate-url` to check the distribution URL, `false`
    ///     passes `--no-validate-url`, `nil` passes neither.
    public static func wrapper(
        gradleVersion: String? = nil,
        distributionType: GradleDistributionType? = nil,
        gradleDistributionURL: String? = nil,
        gradleDistributionSHA256Sum: String? = nil,
        networkTimeout: Int? = nil,
        retries: Int? = nil,
        retryBackOffMilliseconds: Int? = nil,
        validateURL: Bool? = nil
    ) -> GradleTask {
        var options = ArgumentList()
        options.option("--gradle-version", gradleVersion)
        options.option("--distribution-type", distributionType?.rawValue)
        options.option("--gradle-distribution-url", gradleDistributionURL)
        options.option("--gradle-distribution-sha256-sum", gradleDistributionSHA256Sum)
        options.option("--network-timeout", networkTimeout)
        options.option("--retries", retries)
        options.option("--retry-back-off-ms", retryBackOffMilliseconds)
        options.toggle("validate-url", validateURL)
        return GradleTask(name: "wrapper", renderedOptions: options.arguments)
    }

    /// **Mutating**: `init [options]` — Generate a new Gradle build (Gradle's Build Init plugin).
    ///
    /// Gradle prompts for every setting not given unless the run is non-interactive
    /// (``GradleFlag/nonInteractive``) or `useDefaults` is `true`.
    ///
    /// - Parameters:
    ///   - type: The kind of project to generate (`--type`).
    ///   - dsl: The build script language (`--dsl`).
    ///   - projectName: The project name (`--project-name`).
    ///   - package: The package of the generated source files (`--package`).
    ///   - testFramework: The test framework (`--test-framework`).
    ///   - javaVersion: The Java version the project targets (`--java-version`).
    ///   - into: The directory to generate the project in (`--into`).
    ///   - insecureProtocol: How to handle insecure Maven repository URLs (`--insecure-protocol`).
    ///   - splitProject: `true` passes `--split-project` to split the build into several
    ///     subprojects, `false` passes `--no-split-project`, `nil` passes neither.
    ///   - incubating: `true` passes `--incubating` to let the build use incubating features,
    ///     `false` passes `--no-incubating`, `nil` passes neither.
    ///   - comments: `true` passes `--comments` to add explanatory comments, `false` passes
    ///     `--no-comments`, `nil` passes neither.
    ///   - useDefaults: `true` passes `--use-defaults` to use the default of every option not
    ///     given, `false` passes `--no-use-defaults`, `nil` passes neither.
    ///   - overwrite: `true` passes `--overwrite` to allow overwriting existing files, `false`
    ///     passes `--no-overwrite`, `nil` passes neither.
    public static func initBuild(
        type: GradleInitType? = nil,
        dsl: GradleDSL? = nil,
        projectName: String? = nil,
        package: String? = nil,
        testFramework: GradleTestFramework? = nil,
        javaVersion: Int? = nil,
        into: String? = nil,
        insecureProtocol: GradleInsecureProtocol? = nil,
        splitProject: Bool? = nil,
        incubating: Bool? = nil,
        comments: Bool? = nil,
        useDefaults: Bool? = nil,
        overwrite: Bool? = nil
    ) -> GradleTask {
        var options = ArgumentList()
        options.option("--type", type?.rawValue)
        options.option("--dsl", dsl?.rawValue)
        options.option("--project-name", projectName)
        options.option("--package", package)
        options.option("--test-framework", testFramework?.rawValue)
        options.option("--java-version", javaVersion)
        options.option("--into", into)
        options.option("--insecure-protocol", insecureProtocol?.rawValue)
        options.toggle("split-project", splitProject)
        options.toggle("incubating", incubating)
        options.toggle("comments", comments)
        options.toggle("use-defaults", useDefaults)
        options.toggle("overwrite", overwrite)
        return GradleTask(name: "init", renderedOptions: options.arguments)
    }

    /// **Mutating**: `updateDaemonJvm [options]` — Generate or update the Daemon JVM criteria
    /// (`gradle/gradle-daemon-jvm.properties`) of the build.
    ///
    /// - Parameters:
    ///   - jvmVersion: The JVM version the daemon needs (`--jvm-version`), e.g. `21`.
    ///   - jvmVendor: The JVM vendor the daemon needs (`--jvm-vendor`).
    ///   - nativeImageCapable: `true` passes `--native-image-capable` to require a JVM that can
    ///     build native images, `false` passes `--no-native-image-capable`, `nil` passes neither.
    public static func updateDaemonJvm(
        jvmVersion: Int? = nil,
        jvmVendor: GradleJVMVendor? = nil,
        nativeImageCapable: Bool? = nil
    ) -> GradleTask {
        var options = ArgumentList()
        options.option("--jvm-version", jvmVersion)
        options.option("--jvm-vendor", jvmVendor?.rawValue)
        options.toggle("native-image-capable", nativeImageCapable)
        return GradleTask(name: "updateDaemonJvm", renderedOptions: options.arguments)
    }
}

// MARK: - Option values

/// A value for the `distributionType` of ``GradleTask/wrapper(gradleVersion:distributionType:gradleDistributionURL:gradleDistributionSHA256Sum:networkTimeout:retries:retryBackOffMilliseconds:validateURL:)``,
/// as listed by `gradle help --task wrapper`.
public enum GradleDistributionType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// The full distribution, with sources and documentation.
    case all = "ALL"
    /// The binary-only distribution.
    case bin = "BIN"
}

/// A build script language for ``GradleTask/initBuild(type:dsl:projectName:package:testFramework:javaVersion:into:insecureProtocol:splitProject:incubating:comments:useDefaults:overwrite:)``,
/// as listed by `gradle help --task init`.
public enum GradleDSL: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Groovy build scripts.
    case groovy
    /// Kotlin build scripts.
    case kotlin
}

/// How ``GradleTask/initBuild(type:dsl:projectName:package:testFramework:javaVersion:into:insecureProtocol:splitProject:incubating:comments:useDefaults:overwrite:)``
/// handles insecure Maven repository URLs, as listed by `gradle help --task init`.
public enum GradleInsecureProtocol: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Keep the insecure URL.
    case allow = "ALLOW"
    /// Fail on an insecure URL.
    case fail = "FAIL"
    /// Switch the URL to HTTPS.
    case upgrade = "UPGRADE"
    /// Keep the insecure URL and warn.
    case warn = "WARN"
}

/// A project type for ``GradleTask/initBuild(type:dsl:projectName:package:testFramework:javaVersion:into:insecureProtocol:splitProject:incubating:comments:useDefaults:overwrite:)``.
///
/// The members are the types `gradle help --task init` lists for Gradle 9.9.4; create another
/// with ``init(_:)``.
public struct GradleInitType: Sendable, Equatable, Hashable {
    /// The value passed to `--type`.
    public let rawValue: String

    /// Creates a project type the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `basic`.
    public static let basic = Self("basic")
    /// `cpp-application`.
    public static let cppApplication = Self("cpp-application")
    /// `cpp-library`.
    public static let cppLibrary = Self("cpp-library")
    /// `groovy-application`.
    public static let groovyApplication = Self("groovy-application")
    /// `groovy-gradle-plugin`.
    public static let groovyGradlePlugin = Self("groovy-gradle-plugin")
    /// `groovy-library`.
    public static let groovyLibrary = Self("groovy-library")
    /// `java-application`.
    public static let javaApplication = Self("java-application")
    /// `java-gradle-plugin`.
    public static let javaGradlePlugin = Self("java-gradle-plugin")
    /// `java-library`.
    public static let javaLibrary = Self("java-library")
    /// `kotlin-application`.
    public static let kotlinApplication = Self("kotlin-application")
    /// `kotlin-gradle-plugin`.
    public static let kotlinGradlePlugin = Self("kotlin-gradle-plugin")
    /// `kotlin-library`.
    public static let kotlinLibrary = Self("kotlin-library")
    /// `pom`: convert a Maven build.
    public static let pom = Self("pom")
    /// `scala-application`.
    public static let scalaApplication = Self("scala-application")
    /// `scala-library`.
    public static let scalaLibrary = Self("scala-library")
    /// `swift-application`.
    public static let swiftApplication = Self("swift-application")
    /// `swift-library`.
    public static let swiftLibrary = Self("swift-library")
}

/// A test framework for ``GradleTask/initBuild(type:dsl:projectName:package:testFramework:javaVersion:into:insecureProtocol:splitProject:incubating:comments:useDefaults:overwrite:)``.
///
/// The members are the frameworks `gradle help --task init` lists for Gradle 9.9.4; create another
/// with ``init(_:)``.
public struct GradleTestFramework: Sendable, Equatable, Hashable {
    /// The value passed to `--test-framework`.
    public let rawValue: String

    /// Creates a test framework the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `cpptest`.
    public static let cpptest = Self("cpptest")
    /// `junit`: JUnit 4.
    public static let junit = Self("junit")
    /// `junit-jupiter`: JUnit 5 and later.
    public static let junitJupiter = Self("junit-jupiter")
    /// `kotlintest`.
    public static let kotlintest = Self("kotlintest")
    /// `scalatest`.
    public static let scalatest = Self("scalatest")
    /// `spock`.
    public static let spock = Self("spock")
    /// `testng`.
    public static let testng = Self("testng")
    /// `xctest`.
    public static let xctest = Self("xctest")
}

/// A JVM vendor for ``GradleTask/updateDaemonJvm(jvmVersion:jvmVendor:nativeImageCapable:)``.
///
/// The members are the vendors `gradle help --task updateDaemonJvm` lists for Gradle 9.9.4;
/// create another with ``init(_:)``.
public struct GradleJVMVendor: Sendable, Equatable, Hashable {
    /// The value passed to `--jvm-vendor`.
    public let rawValue: String

    /// Creates a vendor the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `ADOPTIUM`.
    public static let adoptium = Self("ADOPTIUM")
    /// `ADOPTOPENJDK`.
    public static let adoptOpenJDK = Self("ADOPTOPENJDK")
    /// `AMAZON`.
    public static let amazon = Self("AMAZON")
    /// `APPLE`.
    public static let apple = Self("APPLE")
    /// `AZUL`.
    public static let azul = Self("AZUL")
    /// `BELLSOFT`.
    public static let bellsoft = Self("BELLSOFT")
    /// `GRAAL_VM`.
    public static let graalVM = Self("GRAAL_VM")
    /// `HEWLETT_PACKARD`.
    public static let hewlettPackard = Self("HEWLETT_PACKARD")
    /// `IBM`.
    public static let ibm = Self("IBM")
    /// `JETBRAINS`.
    public static let jetBrains = Self("JETBRAINS")
    /// `MICROSOFT`.
    public static let microsoft = Self("MICROSOFT")
    /// `ORACLE`.
    public static let oracle = Self("ORACLE")
    /// `SAP`.
    public static let sap = Self("SAP")
    /// `TENCENT`.
    public static let tencent = Self("TENCENT")
}
