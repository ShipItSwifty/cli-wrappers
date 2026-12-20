import Foundation

/// A global Gradle command-line flag, rendered before the tasks.
///
/// Task options such as `--tests` bind to the task before them, so they belong on the task:
/// ``GradleTask/filteringTests(_:)`` or ``GradleTask/appendingOptions(_:)``.
///
/// ## Usage
/// ```swift
/// let output = try await Gradle(context: shell)
///     .flags([.noDaemon, .buildCache, .warningMode(.all)])
///     .task(.assembleRelease)
///     .run()
/// ```
public struct GradleFlag: Sendable, Equatable, Hashable {
    /// The arguments this flag renders.
    public let arguments: [String]

    /// Creates a flag the factories below do not model, e.g. `GradleFlag("--dry-run")`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    // MARK: - Daemon

    /// `--no-daemon`: run the build without the Gradle daemon.
    public static let noDaemon = Self("--no-daemon")

    /// `--daemon`: use the Gradle daemon, starting it if needed.
    public static let daemon = Self("--daemon")

    // MARK: - Configuration

    /// `--gradle-user-home <path>`: the Gradle user home directory (Gradle's default is `~/.gradle`).
    public static func gradleUserHome(_ path: String) -> Self {
        Self("--gradle-user-home", path)
    }

    /// `--include-build <path>`: include another build in the composite. Repeat the flag for several.
    public static func includeBuild(_ path: String) -> Self {
        Self("--include-build", path)
    }

    /// `--init-script <path>`: run an initialization script. Repeat the flag for several.
    public static func initScript(_ path: String) -> Self {
        Self("--init-script", path)
    }

    /// `--project-cache-dir <path>`: the project-specific cache directory (Gradle's default is
    /// `.gradle` in the root project directory).
    public static func projectCacheDir(_ path: String) -> Self {
        Self("--project-cache-dir", path)
    }

    /// `--project-dir <path>`: the directory Gradle starts from.
    ///
    /// The process keeps its working directory and the `gradlew` lookup does not change. To run
    /// from the project directory and use its wrapper, use ``Gradle/projectDir(_:)`` instead.
    public static func projectDir(_ path: String) -> Self {
        Self("--project-dir", path)
    }

    /// `-D<key>=<value>`: set a JVM system property for the build.
    ///
    /// Arguments are visible to other local users in the process list; do not pass a secret here.
    public static func systemProperty(key: String, value: String) -> Self {
        Self("-D\(key)=\(value)")
    }

    // MARK: - Caching

    /// `--build-cache`: reuse task outputs from the Gradle build cache.
    public static let buildCache = Self("--build-cache")

    /// `--no-build-cache`: disable the Gradle build cache.
    public static let noBuildCache = Self("--no-build-cache")

    /// `--configuration-cache`: reuse the build configuration from previous builds.
    public static let configurationCache = Self("--configuration-cache")

    /// `--no-configuration-cache`: disable the configuration cache for this invocation.
    public static let noConfigurationCache = Self("--no-configuration-cache")

    /// `--rerun-tasks`: ignore previously cached task results.
    public static let rerunTasks = Self("--rerun-tasks")

    /// `--refresh-dependencies`: refresh the state of dependencies.
    public static let refreshDependencies = Self("--refresh-dependencies")

    // MARK: - Performance

    /// `--parallel`: build projects in parallel.
    public static let parallel = Self("--parallel")

    /// `--no-parallel`: disable parallel project execution.
    public static let noParallel = Self("--no-parallel")

    /// `--max-workers=<count>`: cap the number of concurrent workers.
    public static func maxWorkers(_ count: Int) -> Self {
        Self("--max-workers=\(count)")
    }

    /// `--configure-on-demand`: configure only the projects the requested tasks need. Incubating.
    public static let configureOnDemand = Self("--configure-on-demand")

    /// `--no-configure-on-demand`: disable configuration on demand. Incubating.
    public static let noConfigureOnDemand = Self("--no-configure-on-demand")

    /// `--isolated-projects`: enable Isolated Projects, which also enables the configuration
    /// cache. Incubating.
    public static let isolatedProjects = Self("--isolated-projects")

    /// `--no-isolated-projects`: disable Isolated Projects. Incubating.
    public static let noIsolatedProjects = Self("--no-isolated-projects")

    /// `--priority <priority>`: the scheduling priority of the daemon and every process it starts.
    public static func priority(_ priority: GradlePriority) -> Self {
        Self("--priority", priority.rawValue)
    }

    /// `--watch-fs`: watch the file system and reuse its state across builds.
    public static let watchFS = Self("--watch-fs")

    /// `--no-watch-fs`: disable file system watching.
    public static let noWatchFS = Self("--no-watch-fs")

    // MARK: - Execution

    /// `--continue`: keep executing independent tasks after a task fails.
    public static let continueAfterFailure = Self("--continue")

    /// `--no-continue`: stop executing tasks after a task fails.
    public static let noContinue = Self("--no-continue")

    /// `--continuous`: keep running and re-execute the tasks when their file inputs change.
    ///
    /// The build never exits on its own: start it with `spawn()` and stop it, or bound it with a
    /// timeout, instead of awaiting `run()`.
    public static let continuous = Self("--continuous")

    /// `--no-rebuild`: do not rebuild project dependencies. Gradle warns that it can give
    /// incorrect results.
    public static let noRebuild = Self("--no-rebuild")

    /// `--dry-run`: run the build with every task action disabled.
    public static let dryRun = Self("--dry-run")

    /// `-x <task>`: exclude a task (and its exclusive dependencies) from execution.
    public static func excludeTask(_ task: GradleTask) -> Self {
        Self("-x", task.name)
    }

    /// `--offline`: run without accessing network resources.
    public static let offline = Self("--offline")

    // MARK: - Logging

    /// `--quiet`: log errors only.
    public static let quiet = Self("--quiet")

    /// `--warn`: set the log level to warn.
    public static let warn = Self("--warn")

    /// `--info`: set the log level to info.
    public static let info = Self("--info")

    /// `--debug`: set the log level to debug.
    public static let debug = Self("--debug")

    /// `--stacktrace`: print the stack trace of every exception.
    public static let stacktrace = Self("--stacktrace")

    /// `--full-stacktrace`: print the full, very verbose stack trace of every exception.
    public static let fullStacktrace = Self("--full-stacktrace")

    /// `--show-version`: print the version information, then run the build.
    public static let showVersion = Self("--show-version")

    // MARK: - Console

    /// `--console <mode>`: which kind of console output to generate.
    public static func console(_ mode: GradleConsole) -> Self {
        Self("--console", mode.rawValue)
    }

    /// `--console-unicode <mode>`: which character types the console output may use.
    public static func consoleUnicode(_ mode: GradleConsoleUnicode) -> Self {
        Self("--console-unicode", mode.rawValue)
    }

    /// `--non-interactive`: never prompt. Incubating.
    public static let nonInteractive = Self("--non-interactive")

    // MARK: - Security

    /// `--dependency-verification <mode>`: the dependency verification mode.
    public static func dependencyVerification(_ mode: GradleDependencyVerificationMode) -> Self {
        Self("--dependency-verification", mode.rawValue)
    }

    /// `--export-keys`: export the public keys used for dependency verification, into the
    /// project's `gradle` directory.
    public static let exportKeys = Self("--export-keys")

    /// `--refresh-keys`: refresh the public keys used for dependency verification.
    public static let refreshKeys = Self("--refresh-keys")

    /// `--update-locks <group:name>[,<group:name>...]`: update the dependency lock state of the
    /// given modules only, which lets their versions change. Implies `--write-locks`. Incubating.
    ///
    /// - Parameter modules: Module notations such as `com.example:library`, joined with commas.
    public static func updateLocks(_ modules: [String]) -> Self {
        Self("--update-locks", modules.joined(separator: ","))
    }

    /// `--write-locks`: write the resolved versions of locked configurations to the lock files,
    /// ignoring the existing lock state.
    public static let writeLocks = Self("--write-locks")

    /// `--write-verification-metadata <kind>[,<kind>...]`: write the dependency verification
    /// metadata file (`gradle/verification-metadata.xml`) with the given checksums.
    public static func writeVerificationMetadata(_ checksums: [GradleVerificationChecksum]) -> Self {
        Self("--write-verification-metadata", checksums.map(\.rawValue).joined(separator: ","))
    }

    // MARK: - Diagnostics

    /// `--warning-mode <mode>`: which deprecation warnings to report.
    public static func warningMode(_ mode: GradleWarningMode) -> Self {
        Self("--warning-mode", mode.rawValue)
    }

    /// `--configuration-cache-problems <mode>`: whether configuration cache problems fail the
    /// build or only warn.
    public static func configurationCacheProblems(_ mode: GradleConfigurationCacheProblems) -> Self {
        Self("--configuration-cache-problems", mode.rawValue)
    }

    /// `--problems-report`: generate the HTML problems report. Incubating.
    public static let problemsReport = Self("--problems-report")

    /// `--no-problems-report`: do not generate the HTML problems report. Incubating.
    public static let noProblemsReport = Self("--no-problems-report")

    /// `--profile`: write a build execution time report under `<build_dir>/reports/profile`.
    public static let profile = Self("--profile")

    /// `--property-upgrade-report`: run the build with the experimental property upgrade report.
    /// Incubating.
    public static let propertyUpgradeReport = Self("--property-upgrade-report")

    /// `--task-graph`: print the task graph instead of executing the tasks.
    public static let taskGraph = Self("--task-graph")

    // MARK: - Develocity

    /// `--scan`: generate a Build Scan. Publishing one uploads build data to the scan server.
    public static let scan = Self("--scan")

    /// `--no-scan`: do not create a Build Scan.
    public static let noScan = Self("--no-scan")

    /// `--develocity-url <url>`: the Develocity server a Build Scan is published to. Applies the
    /// Develocity plugin when the build has not applied it.
    public static func develocityURL(_ url: String) -> Self {
        Self("--develocity-url", url)
    }

    /// `--develocity-plugin-version <version>`: the Develocity plugin version applied when
    /// `--scan` or ``develocityURL(_:)`` applies the plugin.
    public static func develocityPluginVersion(_ version: String) -> Self {
        Self("--develocity-plugin-version", version)
    }
}

/// A value for ``GradleFlag/warningMode(_:)``, as listed by `gradle --help`.
public enum GradleWarningMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Report every warning.
    case all
    /// Report every warning and fail the build if there are any.
    case fail
    /// Print a summary (Gradle's default).
    case summary
    /// Report none.
    case none
}

/// A value for ``GradleFlag/console(_:)``, as listed by `gradle --help`.
public enum GradleConsole: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Plain text, no color or rich output; suited to log files.
    case plain
    /// Colored output without rich features.
    case colored
    /// Detect from the terminal (Gradle's default).
    case auto
    /// Color and rich features such as progress bars.
    case rich
    /// Rich output that also lists every task as it runs.
    case verbose
}

/// A value for ``GradleFlag/consoleUnicode(_:)``, as listed by `gradle --help`.
public enum GradleConsoleUnicode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Detect from the terminal (Gradle's default).
    case auto
    /// ASCII characters only.
    case disable
    /// Unicode characters allowed.
    case enable
}

/// A value for ``GradleFlag/priority(_:)``, as listed by `gradle --help`.
public enum GradlePriority: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Normal scheduling priority (Gradle's default).
    case normal
    /// Low scheduling priority.
    case low
}

/// A value for ``GradleFlag/dependencyVerification(_:)``, as listed by `gradle --help`.
public enum GradleDependencyVerificationMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Fail the build on a verification failure (Gradle's default).
    case strict
    /// Report verification failures without failing the build.
    case lenient
    /// Skip dependency verification.
    case off
}

/// A value for ``GradleFlag/configurationCacheProblems(_:)``, as listed by `gradle --help`.
public enum GradleConfigurationCacheProblems: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Report problems as warnings.
    case warn
    /// Fail the build on a problem (Gradle's default).
    case fail
}

/// A value for ``GradleFlag/writeVerificationMetadata(_:)``: the checksum kinds Gradle can write,
/// plus `pgp` for signatures.
///
/// Gradle considers `md5` and `sha1` insecure, and rejects `pgp` on its own without a checksum
/// to fall back on.
public enum GradleVerificationChecksum: String, Sendable, Equatable, Hashable, CaseIterable {
    /// MD5 checksums.
    case md5
    /// SHA-1 checksums.
    case sha1
    /// SHA-256 checksums.
    case sha256
    /// SHA-512 checksums.
    case sha512
    /// PGP signature verification data.
    case pgp
}
