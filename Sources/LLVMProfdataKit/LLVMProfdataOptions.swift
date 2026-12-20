/// A typed `llvm-profdata merge` option and its raw arguments. Valued options render as one
/// `--name=value` argument, as `llvm-profdata merge --help` prints them.
public struct LLVMProfdataMergeOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    ///
    /// - Parameters:
    ///   - flag: The option's flag, or a whole `--name=value` argument.
    ///   - values: Further arguments that follow the flag, each its own argument.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--instr`: the inputs are instrumentation profiles (llvm-profdata's default).
    public static let instr = Self("--instr")
    /// `--sample`: the inputs are sample profiles.
    public static let sample = Self("--sample")
    /// `--binary`: write the binary encoding.
    public static let binary = Self("--binary")
    /// `--extbinary`: write the extensible binary encoding (llvm-profdata's default).
    public static let extbinary = Self("--extbinary")
    /// `--text`: write the text encoding.
    public static let text = Self("--text")
    /// `--gcc`: write the GCC encoding; only meaningful with ``sample``.
    public static let gcc = Self("--gcc")
    /// `--sparse`: write a sparse profile; only meaningful for instrumentation profiles.
    public static let sparse = Self("--sparse")

    /// `--failure-mode=<mode>`: how invalid input profiles fail the merge.
    ///
    /// - Parameter mode: The failure mode.
    public static func failureMode(_ mode: LLVMProfdataFailureMode) -> Self {
        Self("--failure-mode=\(mode.rawValue)")
    }

    /// `--num-threads=<count>`: the number of merge threads; llvm-profdata picks one by default.
    ///
    /// - Parameter count: The number of threads.
    public static func numThreads(_ count: Int) -> Self {
        Self("--num-threads=\(count)")
    }

    /// `--weighted-input=<weight>,<path>`: an input profile whose counts are multiplied by `weight`.
    ///
    /// - Parameters:
    ///   - weight: The weight.
    ///   - path: The input profile.
    public static func weightedInput(weight: Int, path: String) -> Self {
        Self("--weighted-input=\(weight),\(path)")
    }

    /// `--input-files=<path>`: a file of newline-separated `[<weight>,]<filename>` entries.
    ///
    /// - Parameter path: The file that lists the inputs.
    public static func inputFiles(_ path: String) -> Self {
        Self("--input-files=\(path)")
    }

    /// `--binary-file=<path>`: an unstripped binary to correlate a raw profile with.
    ///
    /// - Parameter path: The binary.
    public static func binaryFile(_ path: String) -> Self {
        Self("--binary-file=\(path)")
    }

    /// `--debug-info=<path>`: debug info to correlate a raw profile with.
    ///
    /// - Parameter path: The file that holds the debug info.
    public static func debugInfo(_ path: String) -> Self {
        Self("--debug-info=\(path)")
    }

    /// `--profiled-binary=<path>`: the binary the profile was collected from.
    ///
    /// - Parameter path: The binary.
    public static func profiledBinary(_ path: String) -> Self {
        Self("--profiled-binary=\(path)")
    }

    /// `--remapping-file=<path>`: a symbol remapping file.
    ///
    /// - Parameter path: The remapping file.
    public static func remappingFile(_ path: String) -> Self {
        Self("--remapping-file=\(path)")
    }

    /// `--function=<filter>`: only functions matching the filter.
    ///
    /// - Parameter filter: The function filter.
    public static func function(_ filter: String) -> Self {
        Self("--function=\(filter)")
    }

    /// `--no-function=<filter>`: excludes functions matching the filter.
    ///
    /// - Parameter filter: The function filter.
    public static func noFunction(_ filter: String) -> Self {
        Self("--no-function=\(filter)")
    }
}

/// A typed `llvm-profdata show` option and its raw arguments. Valued options render as one
/// `--name=value` argument, as `llvm-profdata show --help` prints them.
public struct LLVMProfdataShowOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    ///
    /// - Parameters:
    ///   - flag: The option's flag, or a whole `--name=value` argument.
    ///   - values: Further arguments that follow the flag, each its own argument.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--all-functions`: details for every function.
    public static let allFunctions = Self("--all-functions")
    /// `--counts`: counter values for the shown functions.
    public static let counts = Self("--counts")
    /// `--covered`: only functions that ran.
    public static let covered = Self("--covered")
    /// `--detailed-summary`: a detailed profile summary.
    public static let detailedSummary = Self("--detailed-summary")
    /// `--instr`: the file is an instrumentation profile (llvm-profdata's default).
    public static let instr = Self("--instr")
    /// `--sample`: the file is a sample profile.
    public static let sample = Self("--sample")
    /// `--memory`: the file is a MemProf memory access profile.
    public static let memory = Self("--memory")
    /// `--binary-ids`: the binary IDs in the profile.
    public static let binaryIDs = Self("--binary-ids")
    /// `--profile-version`: the profile version.
    public static let profileVersion = Self("--profile-version")
    /// `--text`: the instrumentation profile in text dump format.
    public static let text = Self("--text")

    /// `--function=<filter>`: only functions matching the filter.
    ///
    /// - Parameter filter: The function filter.
    public static func function(_ filter: String) -> Self {
        Self("--function=\(filter)")
    }

    /// `--topn=<count>`: the functions with the largest internal counts.
    ///
    /// - Parameter count: How many functions to list.
    public static func topN(_ count: Int) -> Self {
        Self("--topn=\(count)")
    }

    /// `--show-format=<format>`: the output format; llvm-profdata's default is text.
    ///
    /// - Parameter format: The output format.
    public static func showFormat(_ format: LLVMProfdataShowFormat) -> Self {
        Self("--show-format=\(format.rawValue)")
    }

    /// `--output=<path>`: writes the output to a file instead of stdout.
    ///
    /// - Parameter path: The output file.
    public static func output(_ path: String) -> Self {
        Self("--output=\(path)")
    }

    /// `--value-cutoff=<count>`: leaves out functions whose maximum count is below `count`.
    ///
    /// - Parameter count: The cutoff.
    public static func valueCutoff(_ count: Int) -> Self {
        Self("--value-cutoff=\(count)")
    }
}

/// How `llvm-profdata merge --failure-mode` treats invalid input profiles.
public enum LLVMProfdataFailureMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Do not fail; print warnings.
    case warn
    /// Fail if any profile is invalid.
    case any
    /// Fail only if every profile is invalid.
    case all
}

/// An output format of `llvm-profdata show --show-format`.
public enum LLVMProfdataShowFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Plain text (llvm-profdata's default).
    case text
    /// JSON.
    case json
    /// YAML.
    case yaml
}
