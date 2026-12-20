import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for Gradle invocations through the Gradle Wrapper (`gradlew`) or `gradle`.
///
/// **Mutating**: Gradle tasks build, write into the project's `build` directories and the Gradle
/// user home, and can publish artifacts or install onto devices, depending on the task selected.
///
/// The command renders global ``GradleFlag``s first, then the JVM-args system property and `-P`
/// ``GradleProperty`` values, then `--` when ``endOfBuiltInOptions(_:)`` is set, then the tasks,
/// each followed by its own task options. Flags, properties, ``jvmArgs(_:)``,
/// ``endOfBuiltInOptions(_:)``, and ``projectDir(_:)`` persist when the tasks change. ``task(_:)``
/// and ``tasks(_:)`` append; ``help()``, ``version()``, ``status()``, ``stop()``, ``foreground()``,
/// and ``custom(_:)`` replace the tasks.
///
/// ## Executable
/// 1. Any `executablePath` other than the bare default `gradlew` is used unchanged.
/// 2. `gradlew` is looked up in ``projectDir(_:)`` when set, otherwise in the command's working
///    directory, through the injected `fileExists`.
/// 3. `gradle` on `PATH` is the fallback.
///
/// ## Usage
/// ```swift
/// // Build a release AAB
/// let output = try await Gradle(context: shell)
///     .projectDir("./android")
///     .flag(.noDaemon)
///     .task(.bundleRelease)
///     .run()
///
/// // Run one unit test class
/// let result = try await Gradle(context: shell)
///     .task(GradleTask.unitTest(variant: "debug").filteringTests(["com.example.app.LoginTest"]))
///     .run()
/// ```
///
/// ## Streaming long builds
/// For long-running builds (e.g. `bundle<Variant>` can take many minutes), do not capture the
/// whole log in memory: SwiftyShell captures without a limit by default, so a verbose build grows
/// the captured output without bound. Write the full log to a file and keep only a bounded tail
/// for diagnostics with `OutputDestination.log(path:append:tailBytes:tee:)`, optionally echoing
/// live progress to the parent process with `tee`:
/// ```swift
/// let output = try await Gradle(context: shell)
///     .task(.bundleRelease)
///     .stdout(.log(path: "build/gradle.log", append: false, tailBytes: 65_536, tee: .stdout))
///     .stderr(.tee)
///     .run()
/// ```
/// Alternatively, set a hard cap with `.outputLimit(_:)`; the command
/// is terminated and throws once the combined captured output exceeds it.
public struct Gradle: RunnableCommandFamily {
    private var spec: CommandSpec
    private var taskList: [GradleTask] = []
    private var propertyList: [GradleProperty] = []
    private var flagList: [GradleFlag] = []
    private var projectDirectory: String?
    private var jvmArguments: String?
    private var separatesBuiltInOptions = false
    private let executablePath: String
    private let fileExists: @Sendable (String) -> Bool

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    // MARK: - Init

    /// Creates a `Gradle` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The Gradle executable. The bare name `gradlew` (the default) is looked
    ///     up in the project directory or the command's working directory, falling back to
    ///     `gradle` on `PATH`; any other value is used unchanged.
    ///   - fileExists: Predicate used to look for `gradlew`. Injected so tests never touch the
    ///     file system.
    public init(
        context: ShellContext = ShellContext(),
        executablePath: String = "gradlew",
        fileExists: @escaping @Sendable (String) -> Bool = { FileManager.default.fileExists(atPath: $0) }
    ) {
        self.spec = CommandSpec(executable: executablePath, context: context)
        self.executablePath = executablePath
        self.fileExists = fileExists
    }

    // MARK: - Configuration

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built Gradle command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built Gradle command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// Appends a global Gradle flag (e.g. `.noDaemon`, `.buildCache`), rendered before the tasks.
    public func flag(_ flag: GradleFlag) -> Self {
        modified(self) { $0.flagList.append(flag) }
    }

    /// Appends global Gradle flags, rendered before the tasks.
    public func flags(_ values: [GradleFlag]) -> Self {
        modified(self) { $0.flagList += values }
    }

    /// Appends a `-P` project property.
    ///
    /// Arguments are visible to other local users in the process list. Pass a secret (a signing
    /// password, a token) as an `ORG_GRADLE_PROJECT_<name>` environment variable through
    /// ``updatingConfiguration(_:)`` instead; Gradle reads it as the same project property.
    public func property(_ property: GradleProperty) -> Self {
        modified(self) { $0.propertyList.append(property) }
    }

    /// Appends `-P` project properties. See ``property(_:)`` about secrets.
    public func properties(_ values: [GradleProperty]) -> Self {
        modified(self) { $0.propertyList += values }
    }

    /// `-Dorg.gradle.jvmargs=<args>`: JVM arguments for the build; `nil` removes it.
    public func jvmArgs(_ args: String?) -> Self {
        modified(self) { $0.jvmArguments = args }
    }

    /// `--` before the tasks: Gradle reads every later argument as a task or a task option, so a
    /// task option that shares its name with a built-in option (`--profile`) reaches the task.
    ///
    /// Rendered only when tasks are selected with ``task(_:)`` or ``tasks(_:)``; ``help()``,
    /// ``version()``, ``status()``, ``stop()``, ``foreground()``, and ``custom(_:)`` never get it.
    public func endOfBuiltInOptions(_ enabled: Bool = true) -> Self {
        modified(self) { $0.separatesBuiltInOptions = enabled }
    }

    /// Sets the Gradle project directory; `nil` removes it.
    ///
    /// Gradle finds its build from the working directory, so the command runs with this directory
    /// as its working directory (unless ``updatingConfiguration(_:)`` sets one), and `gradlew` is
    /// looked up in it.
    public func projectDir(_ path: String?) -> Self {
        modified(self) { $0.projectDirectory = path }
    }

    // MARK: - Tasks and operations

    /// Appends a task (e.g. `.assembleRelease`), with any task options after it. Replaces an
    /// operation selected with ``help()``, ``version()``, ``status()``, ``stop()``,
    /// ``foreground()``, or ``custom(_:)``.
    public func task(_ task: GradleTask) -> Self {
        tasks([task])
    }

    /// Appends tasks, each followed by its own task options. Replaces an operation selected with
    /// ``help()``, ``version()``, ``status()``, ``stop()``, ``foreground()``, or ``custom(_:)``.
    public func tasks(_ values: [GradleTask]) -> Self {
        modified(self) {
            if !$0.spec.arguments.isEmpty {
                $0.spec.select([])
            }
            $0.taskList += values
        }
    }

    /// `gradle --help` — Print Gradle's command-line usage. Replaces the tasks.
    ///
    /// For help about the project or one of its tasks, run the `help` task instead:
    /// ``GradleTask/help(task:)``.
    public func help() -> Self {
        operation(["--help"])
    }

    /// `gradle --version` — Report the Gradle, Kotlin, and JVM versions. Replaces the tasks.
    public func version() -> Self {
        operation(["--version"])
    }

    /// `gradle --status` — List running and recently stopped Gradle daemons. Replaces the tasks.
    public func status() -> Self {
        operation(["--status"])
    }

    /// **Mutating**: `gradle --stop` — Stop the running Gradle daemons. Replaces the tasks.
    public func stop() -> Self {
        operation(["--stop"])
    }

    /// `gradle --foreground` — Start a Gradle daemon in the foreground. Replaces the tasks.
    ///
    /// The daemon never exits on its own: start it with `spawn()` and stop it, or bound it with a
    /// timeout, instead of awaiting `run()`.
    public func foreground() -> Self {
        operation(["--foreground"])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model, in place of the tasks. Flags, properties,
    /// and JVM arguments are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the tasks (or the selected operation), replacing earlier
    /// ones. Gradle binds an option to the task before it, so prefer
    /// ``GradleTask/appendingOptions(_:)`` for a task option and ``flag(_:)`` for a global flag.
    /// Appending tasks keeps them; selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    // MARK: - RunnableCommandFamily

    /// Builds the raw `gradlew` (or `gradle`) command. Pure: launches nothing and only consults
    /// the injected `fileExists`.
    public func command() -> Command {
        modified(spec) { built in
            built.executable = resolveExecutable()

            var globals = ArgumentList()
            globals.append(contentsOf: flagList.flatMap(\.arguments))
            globals.equalsOption("-Dorg.gradle.jvmargs", jvmArguments)
            globals.append(contentsOf: propertyList.flatMap(\.arguments))
            globals.flag("--", separatesBuiltInOptions && !taskList.isEmpty)
            built.globalArguments = globals.arguments
            built.arguments += taskList.flatMap(\.arguments)

            // Gradle resolves its project root (settings.gradle) from the process's working
            // directory, not from the wrapper script's location, so a project directory other than
            // the process cwd must become the command's working directory. An explicit working
            // directory on the configuration wins.
            if let projectDirectory, built.config.workingDirectoryOverride == nil {
                built.config = built.config.workingDirectory(projectDirectory)
            }
        }.command()
    }

    // MARK: - Private

    private func operation(_ values: [String]) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.taskList = []
        }
    }

    private func resolveExecutable() -> String {
        guard executablePath == "gradlew" else { return executablePath }

        let directory = projectDirectory ?? spec.config.workingDirectoryOverride ?? context.workingDirectory ?? "."
        let candidate = "\(directory)/gradlew"
        if fileExists(candidate) {
            // Resolve to an absolute path against the current process's cwd: the child process
            // may run with the project directory as its working directory, which would otherwise
            // make this relative path resolve against the wrong base.
            return URL(fileURLWithPath: candidate).path
        }
        return "gradle"
    }
}
