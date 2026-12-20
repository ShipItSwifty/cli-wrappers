import Foundation

/// A platform accepted by Tuist's `--platform` and `--platforms` options.
public enum TuistPlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// iOS.
    case iOS = "ios"
    /// macOS.
    case macOS = "macos"
    /// tvOS.
    case tvOS = "tvos"
    /// watchOS.
    case watchOS = "watchos"
    /// visionOS.
    case visionOS = "visionos"
}

/// An output format accepted by `tuist graph --format`.
public enum TuistGraphFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// A Graphviz `dot` file.
    case dot
    /// JSON.
    case json
    /// A PNG image (the tool's default).
    case png
    /// An SVG image.
    case svg
}

/// A Graphviz layout algorithm accepted by `tuist graph --algorithm`.
public enum TuistGraphLayoutAlgorithm: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `dot`: hierarchical layout (the tool's default).
    case dot
    /// `neato`: spring model layout.
    case neato
    /// `twopi`: radial layout.
    case twopi
    /// `circo`: circular layout.
    case circo
    /// `fdp`: force-directed layout.
    case fdp
    /// `sfdp`: force-directed layout for large graphs.
    case sfdp
    /// `patchwork`: squarified tree map.
    case patchwork
}

/// A category accepted by `tuist clean`.
///
/// The set grows with Tuist releases, so this is open: the static members are the categories Tuist
/// documents, and ``init(_:)`` takes any other.
public struct TuistCleanCategory: Sendable, Equatable, Hashable {
    /// The category name passed to `tuist clean`.
    public let rawValue: String

    /// Creates a category from its `tuist clean` name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `plugins`.
    public static let plugins = Self("plugins")
    /// `generatedAutomationProjects`.
    public static let generatedAutomationProjects = Self("generatedAutomationProjects")
    /// `projectDescriptionHelpers`.
    public static let projectDescriptionHelpers = Self("projectDescriptionHelpers")
    /// `manifests`.
    public static let manifests = Self("manifests")
    /// `editProjects`.
    public static let editProjects = Self("editProjects")
    /// `runs`.
    public static let runs = Self("runs")
    /// `binaries`.
    public static let binaries = Self("binaries")
    /// `selectiveTests`.
    public static let selectiveTests = Self("selectiveTests")
    /// `generationMetadata`.
    public static let generationMetadata = Self("generationMetadata")
    /// `cargo`.
    public static let cargo = Self("cargo")
    /// `dependencies`: the project's resolved external dependencies.
    public static let dependencies = Self("dependencies")
}

/// A binary cache profile accepted by `--cache-profile` (`tuist generate`, `tuist cache warm`).
///
/// Open: the static members are Tuist's built-in profiles, and ``init(_:)`` names a custom profile
/// defined in `Tuist.swift`.
public struct TuistCacheProfile: Sendable, Equatable, Hashable {
    /// The profile name passed to `--cache-profile`.
    public let rawValue: String

    /// Creates a profile from its name, such as a custom profile defined in `Tuist.swift`.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `only-external`: replaces external dependencies only.
    public static let onlyExternal = Self("only-external")
    /// `all-possible`: replaces as many targets as possible with cached binaries.
    public static let allPossible = Self("all-possible")
    /// `none`: replaces nothing, so everything builds from source.
    public static let sourcesOnly = Self("none")
}

/// The destinations accepted by `--destination` (`tuist generate`, `tuist test`, `tuist cache warm`,
/// `tuist hash cache`).
public enum TuistCacheDestination: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Every destination (the tool's default).
    case all
    /// Simulators only.
    case simulator
    /// Devices only.
    case device
}

/// A manifest accepted by `tuist dump`.
public enum TuistManifest: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `Project.swift` (the tool's default).
    case project
    /// `Workspace.swift`.
    case workspace
    /// `Tuist.swift`.
    case config
    /// A scaffold template.
    case template
    /// `Plugin.swift`.
    case plugin
    /// `Tuist/Package.swift`.
    case package
}

/// A sharding granularity accepted by `--shard-granularity`.
public enum TuistShardGranularity: String, Sendable, Equatable, Hashable, CaseIterable {
    /// One shard unit per test module (the tool's default).
    case module
    /// One shard unit per test suite.
    case suite
}

/// How Tuist processes test results, accepted by `tuist test --inspect-mode`,
/// `tuist xcodebuild test --inspect-mode`, and `tuist inspect test --mode`.
public enum TuistTestProcessingMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Parses the result bundle on this machine.
    case local
    /// Uploads the result bundle for processing on the server.
    case remote
    /// Skips test analysis entirely.
    case off
}

/// What `--stress-new-tests` does with test cases a branch adds.
public enum TuistStressNewTestsMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Warns about a flaky new test case.
    case report
    /// Fails the run on a flaky new test case.
    case enforce
}

/// A build system accepted by `tuist init --build-system`.
public enum TuistInitBuildSystem: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Integrates an existing Xcode project or workspace.
    case xcode
    /// Creates a Tuist-generated Xcode project.
    case generatedXcode = "generated-xcode"
    /// Integrates a Gradle project.
    case gradle
    /// Integrates a Bazel workspace.
    case bazel
}

/// A build configuration accepted by the `tuist plugin` subcommands' `--configuration`.
public enum TuistPluginConfiguration: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Debug (the tool's default).
    case debug
    /// Release.
    case release
}

/// A check accepted by `tuist inspect dependencies --only`.
public enum TuistDependencyInspection: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Dependencies a target imports without declaring them.
    case implicit
    /// Dependencies a target declares without importing them.
    case redundant
}

/// An output format accepted by `tuist inspect dependencies --output`.
public enum TuistDependencyInspectionOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Human-readable text (the tool's default).
    case text
    /// A summary.
    case summary
    /// JSON.
    case json
}

/// A service `tuist setup` and `tuist teardown` manage.
public enum TuistSetupComponent: String, Sendable, Equatable, Hashable, CaseIterable {
    /// The Xcode compilation cache proxy.
    case cache
    /// The insights daemon that samples machine metrics.
    case insights
}
