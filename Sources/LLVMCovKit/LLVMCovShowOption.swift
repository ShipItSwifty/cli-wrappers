import Foundation
internal import WrapperSupport

/// A typed `llvm-cov show` view option and its raw arguments.
///
/// Pass these to ``LLVMCov/show(binary:instrumentProfile:sources:format:outputDir:options:)``;
/// they belong to that one call and are dropped when another subcommand is selected. A boolean
/// option whose `llvm-cov` default is `true` takes the value to set and renders `-name=true` or
/// `-name=false`; one that defaults to `false` is a static constant that renders `-name`.
public struct LLVMCovShowOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, e.g. `LLVMCovShowOption("-dump")`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-show-line-counts`: the execution count of each line.
    public static let showLineCounts = Self("-show-line-counts")

    /// `-show-regions`: the execution count of each region.
    public static let showRegions = Self("-show-regions")

    /// `-show-line-counts-or-regions`: the execution count of each line, or of each region on lines
    /// that have several.
    public static let showLineCountsOrRegions = Self("-show-line-counts-or-regions")

    /// `-show-branches=<mode>`: coverage of each branch condition, as true/false counts or percents.
    public static func showBranches(_ mode: LLVMCovShowBranches) -> Self {
        Self("-show-branches=\(mode.rawValue)")
    }

    /// `-show-mcdc`: MC/DC coverage of each applicable boolean expression.
    public static let showMCDC = Self("-show-mcdc")

    /// `-show-expansions`: expanded source regions, such as macro expansions, inline.
    public static let showExpansions = Self("-show-expansions")

    /// `-show-instantiations=true|false`: each template or generic instantiation separately;
    /// `llvm-cov` shows them by default.
    public static func showInstantiations(_ enabled: Bool) -> Self {
        Self("-show-instantiations=\(enabled)")
    }

    /// `-binary-counters`: `1` or `0` for lines and branches instead of execution counts.
    public static let binaryCounters = Self("-binary-counters")

    /// `-show-directory-coverage`: a coverage summary per directory, in the index written to the
    /// output directory.
    public static let showDirectoryCoverage = Self("-show-directory-coverage")

    /// `-show-created-time=true|false`: the creation time on each page; `llvm-cov` shows it by
    /// default. `false` makes the output reproducible.
    public static func showCreatedTime(_ enabled: Bool) -> Self {
        Self("-show-created-time=\(enabled)")
    }

    /// `-project-title=<title>`: the project title shown in the report.
    public static func projectTitle(_ title: String) -> Self {
        Self("-project-title=\(title)")
    }

    /// `-tab-size=<count>`: the tab width in HTML output; `llvm-cov`'s default is 2.
    public static func tabSize(_ count: Int) -> Self {
        Self("-tab-size=\(count)")
    }

    /// `-coverage-watermark=<high>,<low>`: the coverage percentages at which HTML output switches
    /// between its high, medium, and low colors.
    public static func coverageWatermark(high: Double, low: Double) -> Self {
        Self("-coverage-watermark=\(fixedNotation(high)),\(fixedNotation(low))")
    }
}

/// An output format of `llvm-cov show -format`. `show` rejects `lcov`, which only `export` writes.
public enum LLVMCovShowFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text`: annotated plain text (llvm-cov's default).
    case text
    /// `html`: annotated HTML pages.
    case html
}

/// How `llvm-cov show -show-branches` reports each branch condition.
public enum LLVMCovShowBranches: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `count`: how many times each condition was true and false.
    case count
    /// `percent`: the share of evaluations each condition was true and false.
    case percent
}
