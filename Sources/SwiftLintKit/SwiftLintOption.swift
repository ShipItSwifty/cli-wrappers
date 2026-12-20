/// A typed option shared by `swiftlint lint` and `swiftlint analyze`, and its raw arguments.
///
/// Options only one of the two subcommands takes are parameters of
/// ``SwiftLint/lint(_:useStdin:cachePath:noCache:enableAllRules:disableSourceKit:silenceDeprecationWarnings:)``
/// and ``SwiftLint/analyze(_:compilerLogPath:compileCommands:)``.
public struct SwiftLintOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--config <path>`: a configuration file; add it several times for a parent-child chain.
    public static func config(_ path: String) -> Self {
        Self("--config=\(path)")
    }

    /// **Mutating**: `--fix [--format]`: correct violations where possible, rewriting the files.
    ///
    /// - Parameter format: Also reformat the files the way Xcode does, through SourceKit
    ///   (`--format`), which SwiftLint applies only together with `--fix`.
    public static func fix(format: Bool = false) -> Self {
        format ? Self("--fix", "--format") : Self("--fix")
    }

    /// `--strict`: upgrade warnings to serious violations, so they fail the run. SwiftLint rejects
    /// it together with ``lenient``.
    public static let strict = Self("--strict")

    /// `--lenient`: downgrade serious violations to warnings. SwiftLint rejects it together with
    /// ``strict``.
    public static let lenient = Self("--lenient")

    /// `--quiet`: print only violations, without status logs.
    public static let quiet = Self("--quiet")

    /// `--use-alternative-excluding`: use another algorithm to apply the configuration's
    /// `excluded` paths, which may be faster.
    public static let useAlternativeExcluding = Self("--use-alternative-excluding")

    /// `--benchmark`: save timings to `benchmark_files.txt` and `benchmark_rules.txt` in the
    /// working directory.
    public static let benchmark = Self("--benchmark")

    /// `--baseline <path>`: filter out the violations recorded in this baseline file.
    public static func baseline(_ path: String) -> Self {
        Self("--baseline=\(path)")
    }

    /// `--write-baseline <path>`: save the detected violations to this file as a new baseline.
    public static func writeBaseline(_ path: String) -> Self {
        Self("--write-baseline=\(path)")
    }

    /// `--progress`: show a live progress bar instead of a line per file.
    public static let progress = Self("--progress")

    /// `--check-for-updates`: after the run, check whether a later SwiftLint is available, which
    /// needs network access.
    public static let checkForUpdates = Self("--check-for-updates")

    /// `--only-rule <rule>`: run only this rule, ignoring `only_rules`, `opt_in_rules`, and
    /// `disabled_rules`. Add it several times to run several rules.
    public static func onlyRule(_ ruleID: String) -> Self {
        Self("--only-rule=\(ruleID)")
    }

    /// `--force-exclude`: exclude files in the configuration's `excluded` even when passed as paths or
    /// script input files.
    public static let forceExclude = Self("--force-exclude")

    /// `--use-script-input-files`: lint the files named by `SCRIPT_INPUT_FILE_*` variables.
    public static let useScriptInputFiles = Self("--use-script-input-files")

    /// `--use-script-input-file-lists`: lint the files listed in the `.xcfilelist` files named by
    /// `SCRIPT_INPUT_FILE_LIST_*` variables, one path per line; SwiftLint skips a list with another
    /// extension. Unlike ``useScriptInputFiles``, the environment stays small however many files are
    /// linted.
    public static let useScriptInputFileLists = Self("--use-script-input-file-lists")

    /// `--reporter <reporter>`: the report format (the tool defaults to ``SwiftLintReporter/xcode``).
    public static func reporter(_ reporter: SwiftLintReporter) -> Self {
        Self("--reporter=\(reporter.rawValue)")
    }

    /// `--output <path>`: write the report to a file instead of stdout.
    public static func output(_ path: String) -> Self {
        Self("--output=\(path)")
    }

    /// `--working-directory <path>`: SwiftLint changes to this directory after resolving paths and
    /// configuration against the launch directory, so relative paths do not follow it. To lint another
    /// directory, set the process working directory instead.
    public static func workingDirectory(_ path: String) -> Self {
        Self("--working-directory=\(path)")
    }
}

/// Selects enabled or disabled rules, as `swiftlint rules` and `swiftlint generate-docs` take with
/// their mutually exclusive `--enabled` and `--disabled` flags.
public enum SwiftLintRuleEnablement: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--enabled`: only enabled rules.
    case enabled
    /// `--disabled`: only disabled rules.
    case disabled

    /// The arguments this value renders.
    public var arguments: [String] { ["--\(rawValue)"] }
}

/// A report format accepted by `--reporter` of `swiftlint lint`, `swiftlint analyze`, and
/// `swiftlint baseline`.
///
/// The set grows with SwiftLint releases, so this is open: the static members are the reporters
/// `swiftlint reporters` lists, and ``init(_:)`` takes any other identifier.
public struct SwiftLintReporter: Sendable, Equatable, Hashable {
    /// The reporter identifier passed to `--reporter`.
    public let rawValue: String

    /// Creates a reporter from its identifier.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `csv`: comma-separated values.
    public static let csv = Self("csv")
    /// `checkstyle`: Checkstyle XML.
    public static let checkstyle = Self("checkstyle")
    /// `codeclimate`: a JSON array in Code Climate format.
    public static let codeClimate = Self("codeclimate")
    /// `emoji`: a human-readable format with emoji.
    public static let emoji = Self("emoji")
    /// `github-actions-logging`: messages GitHub Actions annotates.
    public static let githubActionsLogging = Self("github-actions-logging")
    /// `gitlab`: JUnit XML as GitLab reads it.
    public static let gitLab = Self("gitlab")
    /// `html`: HTML.
    public static let html = Self("html")
    /// `json`: a JSON array.
    public static let json = Self("json")
    /// `junit`: JUnit XML.
    public static let junit = Self("junit")
    /// `markdown`: Markdown tables.
    public static let markdown = Self("markdown")
    /// `relative-path`: violations with relative paths.
    public static let relativePath = Self("relative-path")
    /// `sarif`: the Static Analysis Results Interchange Format.
    public static let sarif = Self("sarif")
    /// `sonarqube`: SonarQube's import format.
    public static let sonarQube = Self("sonarqube")
    /// `summary`: a summary table of all violations.
    public static let summary = Self("summary")
    /// `xcode`: the format Xcode shows in the IDE (the tool's default).
    public static let xcode = Self("xcode")
}
