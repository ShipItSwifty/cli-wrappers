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

    // MARK: - Parallelism

    /// `--parallel`: build projects in parallel.
    public static let parallel = Self("--parallel")

    /// `--max-workers=<count>`: cap the number of concurrent workers.
    public static func maxWorkers(_ count: Int) -> Self {
        Self("--max-workers=\(count)")
    }

    // MARK: - Execution

    /// `--continue`: keep executing independent tasks after a task fails.
    public static let continueAfterFailure = Self("--continue")

    /// `--dry-run`: run the build with every task action disabled.
    public static let dryRun = Self("--dry-run")

    /// `-x <task>`: exclude a task (and its exclusive dependencies) from execution.
    public static func excludeTask(_ task: GradleTask) -> Self {
        Self("-x", task.name)
    }

    /// `--offline`: run without accessing network resources.
    public static let offline = Self("--offline")

    // MARK: - Output and diagnostics

    /// `--quiet`: log errors only.
    public static let quiet = Self("--quiet")

    /// `--info`: set the log level to info.
    public static let info = Self("--info")

    /// `--debug`: set the log level to debug.
    public static let debug = Self("--debug")

    /// `--stacktrace`: print the stack trace of every exception.
    public static let stacktrace = Self("--stacktrace")

    /// `--scan`: generate a Build Scan. Publishing one uploads build data to the scan server.
    public static let scan = Self("--scan")

    /// `--warning-mode <mode>`: which deprecation warnings to report.
    public static func warningMode(_ mode: GradleWarningMode) -> Self {
        Self("--warning-mode", mode.rawValue)
    }

    /// `--console <mode>`: which kind of console output to generate.
    public static func console(_ mode: GradleConsole) -> Self {
        Self("--console", mode.rawValue)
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
