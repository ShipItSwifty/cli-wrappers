/// A typed option for the `swiftlint` command.
public struct SwiftLintOption: Sendable, Equatable, Hashable {

    /// The raw arguments emitted for this option.
    public let arguments: [String]

    /// Creates a `SwiftLintOption` from raw arguments.
    public init(_ arguments: String...) {
        precondition(!arguments.isEmpty, "A swiftlint option must include at least one argument.")
        self.arguments = arguments
    }

    private init(arguments: [String]) {
        precondition(!arguments.isEmpty, "A swiftlint option must include at least one argument.")
        self.arguments = arguments
    }

    /// Creates a custom swiftlint option.
    public static func custom(_ flag: String, values: String...) -> Self {
        Self(arguments: [flag] + values)
    }

    // MARK: - Lint Options

    /// `--config <path>` — A configuration file; repeat it for a parent-child chain.
    public static func config(_ path: String) -> Self {
        Self("--config", path)
    }

    /// `--strict` — Upgrade warnings to serious violations, so they fail the run.
    public static let strict = Self("--strict")

    /// `--lenient` — Downgrade serious violations to warnings.
    public static let lenient = Self("--lenient")

    /// `--quiet` — Print only violations.
    public static let quiet = Self("--quiet")

    /// `--no-cache` — Ignore the lint cache.
    public static let noCache = Self("--no-cache")

    /// `--force-exclude` — Exclude files in the configuration's `excluded` even when passed as paths or
    /// script input files.
    public static let forceExclude = Self("--force-exclude")

    /// `--use-script-input-files` — Lint the files named by `SCRIPT_INPUT_FILE_*` variables.
    public static let useScriptInputFiles = Self("--use-script-input-files")

    /// `--use-script-input-file-lists` — Lint the files listed in the `.xcfilelist` files named by
    /// `SCRIPT_INPUT_FILE_LIST_*` variables, one path per line; SwiftLint skips a list with another
    /// extension. Unlike `useScriptInputFiles`, the environment stays small however many files are linted.
    public static let useScriptInputFileLists = Self("--use-script-input-file-lists")

    /// `--reporter <name>` — The report format, such as `xcode`, `json` or `github-actions-logging`.
    public static func reporter(_ name: String) -> Self {
        Self("--reporter", name)
    }

    /// `--output <path>` — Write the report to a file.
    public static func output(_ path: String) -> Self {
        Self("--output", path)
    }

    /// `--working-directory <path>` — SwiftLint changes to this directory after resolving paths and
    /// configuration against the launch directory, so relative paths do not follow it. To lint another
    /// directory, set the process working directory instead.
    public static func workingDirectory(_ path: String) -> Self {
        Self("--working-directory", path)
    }
}
