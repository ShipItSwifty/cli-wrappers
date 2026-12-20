/// A typed Bazel startup option, placed before the command (`bazel <startup options> <command>`).
public struct BazelStartupOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates a startup option the factories below do not model, such as `--host_jvm_args=-Xmx4g`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--output_base=<path>`: the server's output base.
    public static func outputBase(_ path: String) -> Self {
        Self("--output_base=\(path)")
    }

    /// `--output_user_root=<path>`: the directory output bases are created in.
    public static func outputUserRoot(_ path: String) -> Self {
        Self("--output_user_root=\(path)")
    }

    /// `--bazelrc=<path>`: an additional rc file.
    public static func bazelrc(_ path: String) -> Self {
        Self("--bazelrc=\(path)")
    }

    /// `--ignore_all_rc_files`: read no rc files.
    public static let ignoreAllRCFiles = Self("--ignore_all_rc_files")

    /// `--batch`: run without a server process.
    public static let batch = Self("--batch")
}

/// A typed Bazel command option (`bazel <command> <options> <targets>`).
public struct BazelOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, such as `--remote_cache=grpc://cache.example.test`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--config=<name>`: a configuration from `.bazelrc`.
    public static func config(_ name: String) -> Self {
        Self("--config=\(name)")
    }

    /// `--compilation_mode=<mode>`.
    public static func compilationMode(_ mode: BazelCompilationMode) -> Self {
        Self("--compilation_mode=\(mode.rawValue)")
    }

    /// `--platforms=<label>`: the target platform.
    public static func platforms(_ label: String) -> Self {
        Self("--platforms=\(label)")
    }

    /// `--ios_multi_cpus=<cpus>`, comma-separated, such as `sim_arm64`.
    public static func iosMultiCPUs(_ cpus: [String]) -> Self {
        Self("--ios_multi_cpus=\(cpus.joined(separator: ","))")
    }

    /// `--build_event_json_file=<path>`: newline-delimited Build Event Protocol JSON.
    public static func buildEventJSONFile(_ path: String) -> Self {
        Self("--build_event_json_file=\(path)")
    }

    /// `--build_event_binary_file=<path>`: the Build Event Protocol as delimited binary protos.
    public static func buildEventBinaryFile(_ path: String) -> Self {
        Self("--build_event_binary_file=\(path)")
    }

    /// `--test_output=<mode>`.
    public static func testOutput(_ mode: BazelTestOutput) -> Self {
        Self("--test_output=\(mode.rawValue)")
    }

    /// `--test_filter=<filter>`, passed to the test runner (for example `ExampleTests/testLaunch`).
    public static func testFilter(_ filter: String) -> Self {
        Self("--test_filter=\(filter)")
    }

    /// `--test_tag_filters=<tags>`, comma-separated; prefix a tag with `-` to exclude it.
    public static func testTagFilters(_ tags: [String]) -> Self {
        Self("--test_tag_filters=\(tags.joined(separator: ","))")
    }

    /// `--build_tag_filters=<tags>`, comma-separated; prefix a tag with `-` to exclude it.
    public static func buildTagFilters(_ tags: [String]) -> Self {
        Self("--build_tag_filters=\(tags.joined(separator: ","))")
    }

    /// `--runs_per_test=<count>`.
    public static func runsPerTest(_ count: Int) -> Self {
        Self("--runs_per_test=\(count)")
    }

    /// `--flaky_test_attempts=<count>`.
    public static func flakyTestAttempts(_ count: Int) -> Self {
        Self("--flaky_test_attempts=\(count)")
    }

    /// `--test_env=<name>[=<value>]`; without a value the variable is inherited from the client.
    public static func testEnv(_ name: String, _ value: String? = nil) -> Self {
        Self("--test_env=\(value.map { "\(name)=\($0)" } ?? name)")
    }

    /// `--action_env=<name>[=<value>]`; without a value the variable is inherited from the client.
    public static func actionEnv(_ name: String, _ value: String? = nil) -> Self {
        Self("--action_env=\(value.map { "\(name)=\($0)" } ?? name)")
    }

    /// `--define=<name>=<value>`.
    public static func define(_ name: String, _ value: String) -> Self {
        Self("--define=\(name)=\(value)")
    }

    /// `--keep_going`: continue after an error as far as possible.
    public static let keepGoing = Self("--keep_going")

    /// `--jobs=<count>`: the number of concurrent jobs.
    public static func jobs(_ count: Int) -> Self {
        Self("--jobs=\(count)")
    }

    /// `--color=<setting>`: colored output (the tool defaults to ``BazelAutoSetting/auto``).
    public static func color(_ setting: BazelAutoSetting) -> Self {
        Self("--color=\(setting.rawValue)")
    }

    /// `--curses=<setting>`: cursor control in the progress display (the tool defaults to
    /// ``BazelAutoSetting/auto``).
    public static func curses(_ setting: BazelAutoSetting) -> Self {
        Self("--curses=\(setting.rawValue)")
    }

    /// `--noshow_progress`: no progress messages.
    public static let noShowProgress = Self("--noshow_progress")

    /// `--verbose_failures`: print the full command line of a failing command.
    public static let verboseFailures = Self("--verbose_failures")
}

/// A value accepted by `--compilation_mode`.
public enum BazelCompilationMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `fastbuild` (the tool's default).
    case fastbuild
    /// `dbg`.
    case dbg
    /// `opt`.
    case opt
}

/// A value accepted by `--test_output`.
public enum BazelTestOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `summary` (the tool's default).
    case summary
    /// `errors`: the logs of failing tests.
    case errors
    /// `all`: the logs of every test.
    case all
    /// `streamed`: every test's output as it runs; tests run one at a time.
    case streamed
}

/// A `yes`, `no`, or `auto` value, as `--color` and `--curses` take.
public enum BazelAutoSetting: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `yes`.
    case yes
    /// `no`.
    case no
    /// `auto`: decided from the terminal.
    case auto
}

/// A value accepted by `bazel query --output`.
public enum BazelQueryOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `label` (the tool's default).
    case label
    /// `label_kind`.
    case labelKind = "label_kind"
    /// `build`.
    case build
    /// `minrank`.
    case minrank
    /// `maxrank`.
    case maxrank
    /// `package`.
    case package
    /// `location`.
    case location
    /// `graph`.
    case graph
    /// `xml`.
    case xml
    /// `proto`.
    case proto
    /// `streamed_jsonproto`.
    case streamedJSONProto = "streamed_jsonproto"
    /// `streamed_proto`.
    case streamedProto = "streamed_proto"
}

/// A value accepted by `bazel cquery --output`.
public enum BazelCQueryOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `label` (the tool's default).
    case label
    /// `label_kind`.
    case labelKind = "label_kind"
    /// `transitions`; also needs `--transitions=lite` or `--transitions=full`.
    case transitions
    /// `proto`.
    case proto
    /// `streamed_proto`.
    case streamedProto = "streamed_proto"
    /// `textproto`.
    case textproto
    /// `jsonproto`.
    case jsonproto
    /// `build`.
    case build
    /// `graph`.
    case graph
    /// `starlark`; takes the expression from `--starlark:expr` or `--starlark:file`.
    case starlark
    /// `files`.
    case files
}

/// A value accepted by `bazel aquery --output`.
public enum BazelAQueryOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text` (the tool's default).
    case text
    /// `summary`.
    case summary
    /// `commands`.
    case commands
    /// `proto`.
    case proto
    /// `streamed_proto`.
    case streamedProto = "streamed_proto"
    /// `textproto`.
    case textproto
    /// `jsonproto`.
    case jsonproto
}

/// A `bazel mod` subcommand.
///
/// The set grows with Bazel releases, so this is open: the static members are the subcommands
/// Bazel declares, and ``init(_:)`` takes any other.
public struct BazelModSubcommand: Sendable, Equatable, Hashable {
    /// The subcommand name passed after `mod`.
    public let rawValue: String

    /// Creates a subcommand from its name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `deps`.
    public static let deps = Self("deps")
    /// `graph`.
    public static let graph = Self("graph")
    /// `all_paths`.
    public static let allPaths = Self("all_paths")
    /// `path`.
    public static let path = Self("path")
    /// `explain`.
    public static let explain = Self("explain")
    /// `show_repo`.
    public static let showRepo = Self("show_repo")
    /// `show_extension`.
    public static let showExtension = Self("show_extension")
    /// `show_toolchains`.
    public static let showToolchains = Self("show_toolchains")
    /// `show_execution_platforms`.
    public static let showExecutionPlatforms = Self("show_execution_platforms")
    /// `dump_repo_mapping`.
    public static let dumpRepoMapping = Self("dump_repo_mapping")
    /// **Mutating**: `tidy`, which rewrites `MODULE.bazel`.
    public static let tidy = Self("tidy")
}
