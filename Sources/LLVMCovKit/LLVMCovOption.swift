import Foundation
internal import WrapperSupport

/// A typed option shared by `llvm-cov report`, `show`, and `export`, and its raw arguments.
///
/// Configure these on ``LLVMCov`` with ``LLVMCov/option(_:)`` or ``LLVMCov/options(_:)``. They stay
/// configured when another of those three subcommands is selected and never reach `gcov`,
/// `--version`, or ``LLVMCov/custom(_:)``. Options a single subcommand takes are parameters of its
/// method, or a ``LLVMCovShowOption`` for `show`.
///
/// A boolean option whose `llvm-cov` default is `true`, or depends on the environment, takes the
/// value to set and renders `-name=true` or `-name=false`; one that defaults to `false` is a
/// static constant that renders `-name`.
public struct LLVMCovOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, e.g. `LLVMCovOption("-dump")`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    private init(arguments: [String]) {
        self.arguments = arguments
    }

    // MARK: - Inputs

    /// `-object=<path>`: another instrumented executable or object file whose coverage is
    /// included. Repeat it for several.
    public static func object(_ path: String) -> Self {
        Self("-object=\(path)")
    }

    /// `-arch=<arch>`: the architecture of a universal coverage binary to read, such as `arm64`.
    /// Repeat it once per binary, in the order the binaries are given.
    public static func arch(_ value: String) -> Self {
        Self("-arch=\(value)")
    }

    /// `-empty-profile`: reads no profile and reports every region as not executed, a baseline
    /// for code no test ran. Use it instead of `instrumentProfile:`.
    public static let emptyProfile = Self("-empty-profile")

    /// `-compilation-dir=<path>`: the base directory for relative paths in the coverage mapping.
    public static func compilationDir(_ path: String) -> Self {
        Self("-compilation-dir=\(path)")
    }

    /// `-path-equivalence=<from>,<to>`: reads source files recorded under `from` from `to`
    /// instead, for coverage built on another machine. Repeat it for several mappings.
    public static func pathEquivalence(from: String, to: String) -> Self {
        Self("-path-equivalence=\(from),\(to)")
    }

    /// `-debug-file-directory=<path>`: a directory to search for object files by build ID.
    /// Repeat it for several.
    public static func debugFileDirectory(_ path: String) -> Self {
        Self("-debug-file-directory=\(path)")
    }

    /// `-debuginfod=true|false`: whether to look up object files from the profile with
    /// debuginfod. Its default depends on how `llvm-cov` was built and on the environment.
    public static func debuginfod(_ enabled: Bool) -> Self {
        Self("-debuginfod=\(enabled)")
    }

    /// `-check-binary-ids`: fails when no object file is found for a binary ID in the profile.
    public static let checkBinaryIDs = Self("-check-binary-ids")

    // MARK: - Filters

    /// `-ignore-filename-regex=<pattern>`: skips source files whose path matches `pattern`.
    /// Repeat it for several patterns.
    public static func ignoreFilenameRegex(_ pattern: String) -> Self {
        Self("-ignore-filename-regex=\(pattern)")
    }

    /// `-name=<name>`: keeps only functions with this name. Repeat it for several.
    public static func name(_ value: String) -> Self {
        Self("-name=\(value)")
    }

    /// `-name-regex=<pattern>`: keeps only functions whose name matches `pattern`. Repeat it for
    /// several patterns.
    public static func nameRegex(_ pattern: String) -> Self {
        Self("-name-regex=\(pattern)")
    }

    /// `-name-allowlist=<path>`: keeps only functions listed in this file. Repeat it for several
    /// files.
    public static func nameAllowlist(_ path: String) -> Self {
        Self("-name-allowlist=\(path)")
    }

    /// `-line-coverage-gt=<percent>`: keeps only functions with line coverage above `percent`.
    public static func lineCoverageGt(_ percent: Double) -> Self {
        Self("-line-coverage-gt=\(fixedNotation(percent))")
    }

    /// `-line-coverage-lt=<percent>`: keeps only functions with line coverage below `percent`.
    public static func lineCoverageLt(_ percent: Double) -> Self {
        Self("-line-coverage-lt=\(fixedNotation(percent))")
    }

    /// `-region-coverage-gt=<percent>`: keeps only functions with region coverage above `percent`.
    public static func regionCoverageGt(_ percent: Double) -> Self {
        Self("-region-coverage-gt=\(fixedNotation(percent))")
    }

    /// `-region-coverage-lt=<percent>`: keeps only functions with region coverage below `percent`.
    public static func regionCoverageLt(_ percent: Double) -> Self {
        Self("-region-coverage-lt=\(fixedNotation(percent))")
    }

    // MARK: - Summary tables

    /// `-show-region-summary=true|false`: the region columns of a summary table; `llvm-cov`
    /// shows them by default.
    public static func showRegionSummary(_ enabled: Bool) -> Self {
        Self("-show-region-summary=\(enabled)")
    }

    /// `-show-branch-summary=true|false`: the branch columns of a summary table; `llvm-cov`
    /// shows them by default.
    public static func showBranchSummary(_ enabled: Bool) -> Self {
        Self("-show-branch-summary=\(enabled)")
    }

    /// `-show-instantiation-summary=true|false`: the template instantiation columns of a summary
    /// table; `llvm-cov` hides them by default.
    public static func showInstantiationSummary(_ enabled: Bool) -> Self {
        Self("-show-instantiation-summary=\(enabled)")
    }

    /// `-show-mcdc-summary=true|false`: the MC/DC columns of a summary table; `llvm-cov` hides them
    /// by default.
    public static func showMCDCSummary(_ enabled: Bool) -> Self {
        Self("-show-mcdc-summary=\(enabled)")
    }

    // MARK: - Output

    /// `-use-color=true|false`: forces colored output on or off; without it `llvm-cov` colors
    /// output only when it writes to a terminal. HTML output from `show` is always colored.
    public static func useColor(_ enabled: Bool) -> Self {
        Self("-use-color=\(enabled)")
    }

    /// `-Xdemangler=<path>` followed by one `-Xdemangler=<argument>` per argument: the program
    /// that demangles symbol names in the output, such as `c++filt` or `swift-demangle`.
    public static func xdemangler(_ path: String, arguments: [String] = []) -> Self {
        Self(arguments: ([path] + arguments).map { "-Xdemangler=\($0)" })
    }

    /// `-num-threads=<count>`: the number of merge threads; `0` or none autodetects.
    public static func numThreads(_ count: Int) -> Self {
        Self("-num-threads=\(count)")
    }
}
