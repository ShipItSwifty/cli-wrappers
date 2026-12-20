import Foundation

/// A typed `llvm-cov gcov` option and its raw arguments.
///
/// Pass these to ``LLVMCov/gcov(_:options:)``. They render the spellings `llvm-cov gcov --help`
/// lists: single-letter flags (`-b`), and `--name` for the options that have no single-letter
/// form.
public struct LLVMCovGcovOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, e.g. `LLVMCovGcovOption("-o", "obj")`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-a` (`--all-blocks`): a line for every basic block.
    public static let allBlocks = Self("-a")

    /// `-b` (`--branch-probabilities`): branch probabilities.
    public static let branchProbabilities = Self("-b")

    /// `-c` (`--branch-counts`): branch counts instead of percentages. Needs `branchProbabilities`.
    public static let branchCounts = Self("-c")

    /// `-u` (`--unconditional-branches`): unconditional branches too. Needs `branchProbabilities`.
    public static let unconditionalBranches = Self("-u")

    /// `-f` (`--function-summaries`): a coverage summary for each function.
    public static let functionSummaries = Self("-f")

    /// `--demangled-names` (`-m`): demangled function names.
    public static let demangledNames = Self("--demangled-names")

    /// `--intermediate-format` (`-i`): `.gcov` files in the intermediate text format.
    public static let intermediateFormat = Self("--intermediate-format")

    /// `-l` (`--long-file-names`): prefixes each `.gcov` file name with the main source file's.
    public static let longFileNames = Self("-l")

    /// `-p` (`--preserve-paths`): keeps the source path's components in each `.gcov` file name.
    public static let preservePaths = Self("-p")

    /// `-x` (`--hash-filenames`): hashes long path names in `.gcov` file names.
    public static let hashFilenames = Self("-x")

    /// `-n` (`--no-output`): writes no `.gcov` files.
    public static let noOutput = Self("-n")

    /// `-t` (`--stdout`): prints to standard output instead of writing `.gcov` files.
    public static let stdout = Self("-t")

    /// `-r` (`--relative-only`): only files with relative paths, or absolute paths under the
    /// `sourcePrefix`.
    public static let relativeOnly = Self("-r")

    /// `-s <prefix>` (`--source-prefix`): a source path prefix to remove from `.gcov` file names.
    public static func sourcePrefix(_ prefix: String) -> Self {
        Self("-s", prefix)
    }

    /// `-o <path>` (`--object-directory`, `--object-file`): the directory holding the `.gcno` and
    /// `.gcda` files, or an object file whose path locates them.
    public static func objectDirectory(_ path: String) -> Self {
        Self("-o", path)
    }

    /// `--gcda=<path>`: the `.gcda` file to read instead of the inferred one.
    public static func gcda(_ path: String) -> Self {
        Self("--gcda=\(path)")
    }

    /// `--gcno=<path>`: the `.gcno` file to read instead of the inferred one.
    public static func gcno(_ path: String) -> Self {
        Self("--gcno=\(path)")
    }
}
