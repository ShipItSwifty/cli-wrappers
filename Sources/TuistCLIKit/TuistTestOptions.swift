import Foundation
internal import WrapperSupport

/// The options of `tuist test` beyond the scheme, test plan, and configured options. The defaults
/// add nothing to the argv.
///
/// The deprecated `--derived-data-path` and `--retry-count` are not modelled; pass `-derivedDataPath`
/// or `-retry-tests-on-failure -test-iterations <n>` to `xcodebuild` instead.
public struct TuistTestOptions: Sendable, Equatable, Hashable {
    /// Cleans the project before testing (`--clean`).
    public var clean: Bool
    /// Builds only, or runs previously built tests, instead of building and testing in one go.
    public var phase: TuistTestPhase?
    /// Generates the project and skips testing (`--generate-only`).
    public var generateOnly: Bool
    /// Skips the UI test or unit test targets (`--skip-ui-tests` / `--skip-unit-tests`).
    public var skip: TuistTestKind?
    /// Test identifiers to run, as `Target[/Class[/method]]` or `tag:name[/Class[/method]]`
    /// (`--test-targets`).
    public var testTargets: [String]
    /// Test identifiers to skip, in the same format as ``testTargets`` (`--skip-test-targets`).
    public var skipTestTargets: [String]
    /// Test plan configurations to run (`--filter-configurations`).
    public var filterConfigurations: [String]
    /// Test plan configurations to skip (`--skip-configurations`).
    public var skipConfigurations: [String]
    /// Uses cached binaries (`--binary-cache`) or sources only (`--no-binary-cache`); `nil` keeps
    /// the tool's default, which uses them.
    public var binaryCache: Bool?
    /// Skips tests whose inputs did not change (`--selective-testing`) or runs every test
    /// (`--no-selective-testing`); `nil` keeps the tool's default, which skips them.
    public var selectiveTesting: Bool?
    /// The destinations to use cached binaries for (`--destination`); `nil` keeps the tool's
    /// default, every destination. `.device` needs a device `-destination` passed to `xcodebuild`.
    public var destination: TuistCacheDestination?
    /// Runs the simulator under Rosetta (`--rosetta`).
    public var rosetta: Bool
    /// Where to save the result bundle (`--result-bundle-path`).
    public var resultBundlePath: String?
    /// A directory for each run's code coverage as LCOV (`--coverage-output-path`).
    public var coverageOutputPath: String?
    /// Where to save a JSON report of the run with its dashboard URLs (`--run-report-path`).
    public var runReportPath: String?
    /// Does not persist the results test selection relies on to the server (`--no-upload`).
    public var noUpload: Bool
    /// Runs quarantined tests too (`--skip-quarantine`).
    public var skipQuarantine: Bool
    /// How test results are processed (`--inspect-mode`); `nil` keeps the tool's default.
    public var inspectMode: TuistTestProcessingMode?
    /// Uploads the images SwiftUI previews render for comparison (`--snapshots`) or not
    /// (`--no-snapshots`); `nil` keeps the tool's default, which uploads them on CI for connected
    /// projects. Tuist rejects `--snapshots` together with a build-only ``phase``.
    public var snapshots: Bool?
    /// The snapshot set uploaded images belong to (`--snapshot-set`); the scheme by default.
    public var snapshotSet: String?
    /// Reruns test cases the branch adds to find flaky ones (`--stress-new-tests`).
    public var stressNewTests: TuistStressNewTestsMode?

    /// Creates test options; the defaults add nothing to the argv.
    public init(
        clean: Bool = false,
        phase: TuistTestPhase? = nil,
        generateOnly: Bool = false,
        skip: TuistTestKind? = nil,
        testTargets: [String] = [],
        skipTestTargets: [String] = [],
        filterConfigurations: [String] = [],
        skipConfigurations: [String] = [],
        binaryCache: Bool? = nil,
        selectiveTesting: Bool? = nil,
        destination: TuistCacheDestination? = nil,
        rosetta: Bool = false,
        resultBundlePath: String? = nil,
        coverageOutputPath: String? = nil,
        runReportPath: String? = nil,
        noUpload: Bool = false,
        skipQuarantine: Bool = false,
        inspectMode: TuistTestProcessingMode? = nil,
        snapshots: Bool? = nil,
        snapshotSet: String? = nil,
        stressNewTests: TuistStressNewTestsMode? = nil
    ) {
        self.clean = clean
        self.phase = phase
        self.generateOnly = generateOnly
        self.skip = skip
        self.testTargets = testTargets
        self.skipTestTargets = skipTestTargets
        self.filterConfigurations = filterConfigurations
        self.skipConfigurations = skipConfigurations
        self.binaryCache = binaryCache
        self.selectiveTesting = selectiveTesting
        self.destination = destination
        self.rosetta = rosetta
        self.resultBundlePath = resultBundlePath
        self.coverageOutputPath = coverageOutputPath
        self.runReportPath = runReportPath
        self.noUpload = noUpload
        self.skipQuarantine = skipQuarantine
        self.inspectMode = inspectMode
        self.snapshots = snapshots
        self.snapshotSet = snapshotSet
        self.stressNewTests = stressNewTests
    }

    /// The arguments these options render. Each test identifier and configuration gets its own
    /// flag.
    public var arguments: [String] {
        var values = ArgumentList()
        values.flag("--clean", clean)
        values.append(contentsOf: phase?.arguments ?? [])
        values.flag("--generate-only", generateOnly)
        values.append(contentsOf: skip?.arguments ?? [])
        values.repeated("--test-targets", testTargets)
        values.repeated("--skip-test-targets", skipTestTargets)
        values.repeated("--filter-configurations", filterConfigurations)
        values.repeated("--skip-configurations", skipConfigurations)
        values.toggle("binary-cache", binaryCache)
        values.toggle("selective-testing", selectiveTesting)
        values.option("--destination", destination?.rawValue)
        values.flag("--rosetta", rosetta)
        values.option("--result-bundle-path", resultBundlePath)
        values.option("--coverage-output-path", coverageOutputPath)
        values.option("--run-report-path", runReportPath)
        values.flag("--no-upload", noUpload)
        values.flag("--skip-quarantine", skipQuarantine)
        values.option("--inspect-mode", inspectMode?.rawValue)
        values.toggle("snapshots", snapshots)
        values.option("--snapshot-set", snapshotSet)
        values.option("--stress-new-tests", stressNewTests?.rawValue)
        return values.arguments
    }
}

/// A kind of test target `tuist test` can skip. Tuist rejects skipping both, so this holds one.
public enum TuistTestKind: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Unit test targets (`--skip-unit-tests`).
    case unitTests = "unit-tests"
    /// UI test targets (`--skip-ui-tests`).
    case uiTests = "ui-tests"

    /// The flag that skips this kind.
    public var arguments: [String] {
        ["--skip-\(rawValue)"]
    }
}

/// Which half of a split `tuist test` run to perform. Tuist rejects `--build-only` together with
/// `--without-building`, and accepts shard planning only when building and a shard index only when
/// testing without building, so each case carries the options it allows.
public enum TuistTestPhase: Sendable, Equatable, Hashable {
    /// Builds the tests without running them (`--build-only`); `sharding` plans shards for later
    /// ``withoutBuilding(shard:)`` runs.
    case buildOnly(sharding: TuistShardPlan? = nil)
    /// Runs tests an earlier ``buildOnly(sharding:)`` run built (`--without-building`); `shard`
    /// picks one shard of its plan.
    case withoutBuilding(shard: TuistShard? = nil)

    /// The arguments this phase renders.
    public var arguments: [String] {
        switch self {
        case .buildOnly(let sharding):
            ["--build-only"] + (sharding?.arguments ?? [])
        case .withoutBuilding(let shard):
            ["--without-building"] + (shard?.arguments ?? [])
        }
    }
}

/// How to split built tests into shards, for `tuist test` with a build-only phase and
/// `tuist xcodebuild build-for-testing`. Sharding needs a project connected to the Tuist server.
public struct TuistShardPlan: Sendable, Equatable, Hashable {
    /// The minimum number of shards (`--shard-min`).
    public var min: Int?
    /// The maximum number of shards (`--shard-max`).
    public var max: Int?
    /// The exact number of shards (`--shard-total`); Tuist rejects it with ``min`` or ``max``.
    public var total: Int?
    /// The target maximum duration of a shard, in milliseconds (`--shard-max-duration`).
    public var maxDuration: Int?
    /// What a shard unit is (`--shard-granularity`); `nil` keeps the tool's default, `module`.
    public var granularity: TuistShardGranularity?
    /// An explicit shard reference (`--shard-reference`); Tuist derives one on supported CI
    /// providers.
    public var reference: String?
    /// Does not upload the test products (`--shard-skip-upload`), for runners that receive them
    /// another way.
    public var skipUpload: Bool
    /// Where to write the shard archive instead of uploading it (`--shard-archive-path`).
    public var archivePath: String?

    /// Creates a shard plan; the defaults add nothing to the argv.
    public init(
        min: Int? = nil,
        max: Int? = nil,
        total: Int? = nil,
        maxDuration: Int? = nil,
        granularity: TuistShardGranularity? = nil,
        reference: String? = nil,
        skipUpload: Bool = false,
        archivePath: String? = nil
    ) {
        self.min = min
        self.max = max
        self.total = total
        self.maxDuration = maxDuration
        self.granularity = granularity
        self.reference = reference
        self.skipUpload = skipUpload
        self.archivePath = archivePath
    }

    /// The arguments this plan renders.
    public var arguments: [String] {
        var values = ArgumentList()
        values.option("--shard-min", min)
        values.option("--shard-max", max)
        values.option("--shard-total", total)
        values.option("--shard-max-duration", maxDuration)
        values.option("--shard-granularity", granularity?.rawValue)
        values.option("--shard-reference", reference)
        values.flag("--shard-skip-upload", skipUpload)
        values.option("--shard-archive-path", archivePath)
        return values.arguments
    }
}

/// One shard of a plan to run, for `tuist test` without building and `tuist xcodebuild test` /
/// `test-without-building`.
public struct TuistShard: Sendable, Equatable, Hashable {
    /// The zero-based shard index (`--shard-index`).
    public var index: Int?
    /// An explicit shard reference (`--shard-reference`); Tuist derives one on supported CI
    /// providers.
    public var reference: String?
    /// The shard plan identifier the build job printed (`--shard-plan-id`).
    public var planID: String?
    /// A local shard archive to extract instead of downloading the test products
    /// (`--shard-archive-path`).
    public var archivePath: String?

    /// Creates a shard selection; the defaults add nothing to the argv.
    public init(index: Int? = nil, reference: String? = nil, planID: String? = nil, archivePath: String? = nil) {
        self.index = index
        self.reference = reference
        self.planID = planID
        self.archivePath = archivePath
    }

    /// The arguments this shard renders.
    public var arguments: [String] {
        var values = ArgumentList()
        values.option("--shard-index", index)
        values.option("--shard-reference", reference)
        values.option("--shard-plan-id", planID)
        values.option("--shard-archive-path", archivePath)
        return values.arguments
    }
}
