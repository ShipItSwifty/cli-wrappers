import Foundation
internal import WrapperSupport

/// A platform CocoaPods lints for (`--platforms`) or filters a search by.
public enum PodPlatform: String, Sendable, Equatable, Hashable, CaseIterable {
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

    /// The `pod search` flag that filters by this platform; macOS is `--osx` there.
    public var searchFlag: String {
        self == .macOS ? "--osx" : "--\(rawValue)"
    }
}

/// The validation options `pod spec lint` and `pod lib lint` share. The defaults add nothing to the
/// argv.
public struct PodLintOptions: Sendable, Equatable, Hashable {
    /// Skips the checks that download and build the spec (`--quick`).
    public var quick: Bool
    /// Passes even with warnings (`--allow-warnings`).
    public var allowWarnings: Bool
    /// Validates only this subspec (`--subspec`).
    public var subspec: String?
    /// Validates the subspecs, the tool's default; `false` passes `--no-subspecs`.
    public var subspecs: Bool
    /// Removes the build directory afterwards, the tool's default; `false` passes `--no-clean` to
    /// keep it for inspection.
    public var clean: Bool
    /// Stops at the first failing platform or subspec (`--fail-fast`).
    public var failFast: Bool
    /// Installs the spec as a static library (`--use-libraries`).
    public var useLibraries: Bool
    /// Uses modular headers (`--use-modular-headers`).
    public var useModularHeaders: Bool
    /// Installs the spec as a static framework (`--use-static-frameworks`).
    public var useStaticFrameworks: Bool
    /// The spec sources to resolve dependencies from, by name or URL (`--sources`,
    /// comma-separated); the trunk source when empty.
    public var sources: [String]
    /// The platforms to lint for (`--platforms`, comma-separated); every platform the spec
    /// supports when empty.
    public var platforms: [PodPlatform]
    /// Skips the checks that apply only to public specs (`--private`).
    public var `private`: Bool
    /// The `SWIFT_VERSION` to lint with (`--swift-version`).
    public var swiftVersion: String?
    /// Skips checking that the pod can be imported (`--skip-import-validation`).
    public var skipImportValidation: Bool
    /// Skips building and running tests (`--skip-tests`).
    public var skipTests: Bool
    /// The test specs to run (`--test-specs`, comma-separated).
    public var testSpecs: [String]
    /// Runs the Xcode static analyzer (`--analyze`).
    public var analyze: Bool
    /// The build configuration (`--configuration`); Release by default.
    public var configuration: String?
    /// The directory to validate in (`--validation-dir`); a temporary directory by default.
    public var validationDir: String?

    /// Creates lint options; the defaults add nothing to the argv.
    public init(
        quick: Bool = false,
        allowWarnings: Bool = false,
        subspec: String? = nil,
        subspecs: Bool = true,
        clean: Bool = true,
        failFast: Bool = false,
        useLibraries: Bool = false,
        useModularHeaders: Bool = false,
        useStaticFrameworks: Bool = false,
        sources: [String] = [],
        platforms: [PodPlatform] = [],
        private: Bool = false,
        swiftVersion: String? = nil,
        skipImportValidation: Bool = false,
        skipTests: Bool = false,
        testSpecs: [String] = [],
        analyze: Bool = false,
        configuration: String? = nil,
        validationDir: String? = nil
    ) {
        self.quick = quick
        self.allowWarnings = allowWarnings
        self.subspec = subspec
        self.subspecs = subspecs
        self.clean = clean
        self.failFast = failFast
        self.useLibraries = useLibraries
        self.useModularHeaders = useModularHeaders
        self.useStaticFrameworks = useStaticFrameworks
        self.sources = sources
        self.platforms = platforms
        self.private = `private`
        self.swiftVersion = swiftVersion
        self.skipImportValidation = skipImportValidation
        self.skipTests = skipTests
        self.testSpecs = testSpecs
        self.analyze = analyze
        self.configuration = configuration
        self.validationDir = validationDir
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.flag("--quick", quick)
        values.flag("--allow-warnings", allowWarnings)
        values.equalsOption("--subspec", subspec)
        values.flag("--no-subspecs", !subspecs)
        values.flag("--no-clean", !clean)
        values.flag("--fail-fast", failFast)
        values.flag("--use-libraries", useLibraries)
        values.flag("--use-modular-headers", useModularHeaders)
        values.flag("--use-static-frameworks", useStaticFrameworks)
        values.equalsOption("--sources", commaJoined(sources))
        values.equalsOption("--platforms", commaJoined(platforms.map(\.rawValue)))
        values.flag("--private", self.private)
        values.equalsOption("--swift-version", swiftVersion)
        values.flag("--skip-import-validation", skipImportValidation)
        values.flag("--skip-tests", skipTests)
        values.equalsOption("--test-specs", commaJoined(testSpecs))
        values.flag("--analyze", analyze)
        values.equalsOption("--configuration", configuration)
        values.equalsOption("--validation-dir", validationDir)
        return values.arguments
    }
}

/// The options of `pod repo push`. The defaults add nothing to the argv.
public struct PodRepoPushOptions: Sendable, Equatable, Hashable {
    /// Pushes even with lint warnings (`--allow-warnings`).
    public var allowWarnings: Bool
    /// Lints with the spec installed as a static library (`--use-libraries`).
    public var useLibraries: Bool
    /// Lints with modular headers (`--use-modular-headers`).
    public var useModularHeaders: Bool
    /// The spec sources to resolve dependencies from, by name or URL (`--sources`,
    /// comma-separated); every configured source by default.
    public var sources: [String]
    /// Commits to the local copy of the repo without pushing it (`--local-only`).
    public var localOnly: Bool
    /// Lints the spec first, the tool's default; `false` passes `--no-lint`.
    public var lint: Bool
    /// Skips the lint checks for public specs, the tool's default; `false` passes `--no-private`.
    public var `private`: Bool
    /// Skips checking that the pod can be imported (`--skip-import-validation`).
    public var skipImportValidation: Bool
    /// Skips building and running tests during lint (`--skip-tests`).
    public var skipTests: Bool
    /// The commit message (`--commit-message`); a generated one by default.
    public var commitMessage: String?
    /// Converts the spec to JSON before pushing (`--use-json`).
    public var useJSON: Bool
    /// The `SWIFT_VERSION` to lint with (`--swift-version`).
    public var swiftVersion: String?
    /// Allows overwriting an existing spec, the tool's default; `false` passes `--no-overwrite`.
    public var overwrite: Bool
    /// Updates the sources before pushing (`--update-sources`).
    public var updateSources: Bool
    /// The directory to validate in (`--validation-dir`); a temporary directory by default.
    public var validationDir: String?

    /// Creates push options; the defaults add nothing to the argv.
    public init(
        allowWarnings: Bool = false,
        useLibraries: Bool = false,
        useModularHeaders: Bool = false,
        sources: [String] = [],
        localOnly: Bool = false,
        lint: Bool = true,
        private: Bool = true,
        skipImportValidation: Bool = false,
        skipTests: Bool = false,
        commitMessage: String? = nil,
        useJSON: Bool = false,
        swiftVersion: String? = nil,
        overwrite: Bool = true,
        updateSources: Bool = false,
        validationDir: String? = nil
    ) {
        self.allowWarnings = allowWarnings
        self.useLibraries = useLibraries
        self.useModularHeaders = useModularHeaders
        self.sources = sources
        self.localOnly = localOnly
        self.lint = lint
        self.private = `private`
        self.skipImportValidation = skipImportValidation
        self.skipTests = skipTests
        self.commitMessage = commitMessage
        self.useJSON = useJSON
        self.swiftVersion = swiftVersion
        self.overwrite = overwrite
        self.updateSources = updateSources
        self.validationDir = validationDir
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = ArgumentList()
        values.flag("--allow-warnings", allowWarnings)
        values.flag("--use-libraries", useLibraries)
        values.flag("--use-modular-headers", useModularHeaders)
        values.equalsOption("--sources", commaJoined(sources))
        values.flag("--local-only", localOnly)
        values.flag("--no-lint", !lint)
        values.flag("--no-private", !self.private)
        values.flag("--skip-import-validation", skipImportValidation)
        values.flag("--skip-tests", skipTests)
        values.equalsOption("--commit-message", commitMessage)
        values.flag("--use-json", useJSON)
        values.equalsOption("--swift-version", swiftVersion)
        values.flag("--no-overwrite", !overwrite)
        values.flag("--update-sources", updateSources)
        values.equalsOption("--validation-dir", validationDir)
        return values.arguments
    }
}
