import Foundation
internal import WrapperSupport

// MARK: - xcodebuild

extension Tuist {
    /// `tuist xcodebuild build [--run-report-path <path>] <xcodebuildArguments>…`: runs `xcodebuild build`
    /// and reports the build to the Tuist server. The successor of the deprecated `tuist build`.
    ///
    /// Tuist options render before `xcodebuildArguments`, because Tuist stops reading its own options at the
    /// first `xcodebuild` argument and forwards the rest, including ``trailingArguments(_:)``.
    ///
    /// - Parameters:
    ///   - xcodebuildArguments: The `xcodebuild` arguments, such as `-scheme` and `-destination`.
    ///   - runReportPath: Where to save a JSON report of the run with its dashboard URLs
    ///     (`--run-report-path`).
    public func xcodebuildBuild(xcodebuildArguments: [String], runReportPath: String? = nil) -> Self {
        var args = ArgumentList(["xcodebuild", "build"])
        args.option("--run-report-path", runReportPath)
        return select(Operation(leading: args.arguments, tail: xcodebuildArguments))
    }

    /// `tuist xcodebuild build-for-testing [--selective-testing | --no-selective-testing]
    /// [<sharding>…] <xcodebuildArguments>…`: runs `xcodebuild build-for-testing` with Tuist's
    /// insights, optionally planning test shards.
    ///
    /// - Parameters:
    ///   - xcodebuildArguments: The `xcodebuild` arguments.
    ///   - selectiveTesting: Build only the tests whose inputs changed (`--selective-testing`) or
    ///     every test (`--no-selective-testing`); `nil` keeps the tool's default. Tuist releases
    ///     after 4.220 take the flag; 4.220 and earlier reject it.
    ///   - sharding: How to split the built tests into shards.
    public func xcodebuildBuildForTesting(
        xcodebuildArguments: [String],
        selectiveTesting: Bool? = nil,
        sharding: TuistShardPlan? = nil
    ) -> Self {
        var args = ArgumentList(["xcodebuild", "build-for-testing"])
        args.toggle("selective-testing", selectiveTesting)
        args.append(contentsOf: sharding?.arguments ?? [])
        return select(Operation(leading: args.arguments, tail: xcodebuildArguments))
    }

    /// `tuist xcodebuild test [<options>…] <xcodebuildArguments>…`: runs `xcodebuild test` and
    /// reports the results to the Tuist server.
    ///
    /// - Parameters:
    ///   - xcodebuildArguments: The `xcodebuild` arguments.
    ///   - selectiveTesting: Run only the tests whose inputs changed (`--selective-testing`) or
    ///     every test (`--no-selective-testing`); `nil` keeps the tool's default. Tuist releases
    ///     after 4.220 take the flag; 4.220 and earlier reject it.
    ///   - skipQuarantine: Run quarantined tests too (`--skip-quarantine`).
    ///   - shard: The shard of a plan to run.
    ///   - inspectMode: How test results are processed (`--inspect-mode`); `nil` keeps the tool's
    ///     default.
    ///   - snapshots: Upload the images SwiftUI previews render (`--snapshots`) or not
    ///     (`--no-snapshots`); `nil` keeps the tool's default.
    ///   - snapshotSet: The snapshot set uploaded images belong to (`--snapshot-set`).
    ///   - stressNewTests: Rerun test cases the branch adds to find flaky ones
    ///     (`--stress-new-tests`).
    ///   - runReportPath: Where to save a JSON report of the run (`--run-report-path`).
    public func xcodebuildTest(
        xcodebuildArguments: [String],
        selectiveTesting: Bool? = nil,
        skipQuarantine: Bool = false,
        shard: TuistShard? = nil,
        inspectMode: TuistTestProcessingMode? = nil,
        snapshots: Bool? = nil,
        snapshotSet: String? = nil,
        stressNewTests: TuistStressNewTestsMode? = nil,
        runReportPath: String? = nil
    ) -> Self {
        var args = ArgumentList(["xcodebuild", "test"])
        args.toggle("selective-testing", selectiveTesting)
        args.flag("--skip-quarantine", skipQuarantine)
        args.append(contentsOf: shard?.arguments ?? [])
        args.option("--inspect-mode", inspectMode?.rawValue)
        args.toggle("snapshots", snapshots)
        args.option("--snapshot-set", snapshotSet)
        args.option("--stress-new-tests", stressNewTests?.rawValue)
        args.option("--run-report-path", runReportPath)
        return select(Operation(leading: args.arguments, tail: xcodebuildArguments))
    }

    /// `tuist xcodebuild test-without-building [<options>…] <xcodebuildArguments>…`: runs
    /// `xcodebuild test-without-building` and reports the results to the Tuist server.
    ///
    /// - Parameters:
    ///   - xcodebuildArguments: The `xcodebuild` arguments, such as `-xctestrun`.
    ///   - skipQuarantine: Run quarantined tests too (`--skip-quarantine`).
    ///   - shard: The shard of a plan to run.
    ///   - inspectMode: How test results are processed (`--inspect-mode`); `nil` keeps the tool's
    ///     default.
    ///   - snapshots: Upload the images SwiftUI previews render (`--snapshots`) or not
    ///     (`--no-snapshots`); `nil` keeps the tool's default.
    ///   - snapshotSet: The snapshot set uploaded images belong to (`--snapshot-set`).
    public func xcodebuildTestWithoutBuilding(
        xcodebuildArguments: [String],
        skipQuarantine: Bool = false,
        shard: TuistShard? = nil,
        inspectMode: TuistTestProcessingMode? = nil,
        snapshots: Bool? = nil,
        snapshotSet: String? = nil
    ) -> Self {
        var args = ArgumentList(["xcodebuild", "test-without-building"])
        args.flag("--skip-quarantine", skipQuarantine)
        args.append(contentsOf: shard?.arguments ?? [])
        args.option("--inspect-mode", inspectMode?.rawValue)
        args.toggle("snapshots", snapshots)
        args.option("--snapshot-set", snapshotSet)
        return select(Operation(leading: args.arguments, tail: xcodebuildArguments))
    }

    /// `tuist xcodebuild archive <xcodebuildArguments>…`: runs `xcodebuild archive` with Tuist's
    /// insights.
    ///
    /// - Parameter xcodebuildArguments: The `xcodebuild` arguments, such as `-scheme` and
    ///   `-archivePath`.
    public func xcodebuildArchive(xcodebuildArguments: [String]) -> Self {
        select(Operation(leading: ["xcodebuild", "archive"], tail: xcodebuildArguments))
    }
}

// MARK: - Inspect

extension Tuist {
    /// `tuist inspect build [--derived-data-path <path>]`: reports the latest build in derived data
    /// to the Tuist server. Run it after building with `xcodebuild` directly.
    ///
    /// - Parameter derivedDataPath: The derived data directory (`--derived-data-path`); the
    ///   project's default when `nil`.
    public func inspectBuild(derivedDataPath: String? = nil) -> Self {
        var args = ArgumentList(["inspect", "build"])
        args.option("--derived-data-path", derivedDataPath)
        return select(Operation(leading: args.arguments, shared: [.path]))
    }

    /// `tuist inspect test [--derived-data-path <path>] [--mode <mode>] [<resultBundlePath>]`:
    /// reports test results to the Tuist server.
    ///
    /// - Parameters:
    ///   - resultBundlePath: The `.xcresult` bundle to report; the latest one in derived data when
    ///     `nil`.
    ///   - derivedDataPath: The derived data directory (`--derived-data-path`).
    ///   - mode: How the results are processed (`--mode`); `nil` keeps the tool's default.
    public func inspectTest(
        _ resultBundlePath: String? = nil,
        derivedDataPath: String? = nil,
        mode: TuistTestProcessingMode? = nil
    ) -> Self {
        var args = ArgumentList(["inspect", "test"])
        args.option("--derived-data-path", derivedDataPath)
        args.option("--mode", mode?.rawValue)
        return select(Operation(leading: args.arguments, shared: [.path], tail: resultBundlePath.map { [$0] } ?? []))
    }

    /// `tuist inspect bundle <bundle> [<options>…]`: analyzes an app bundle (`.app`, `.xcarchive`,
    /// `.ipa`, `.aab`, or `.apk`) and reports it to the Tuist server.
    ///
    /// The bundle renders right after the subcommand, because `--tags` takes every value up to the
    /// next option.
    ///
    /// - Parameters:
    ///   - bundle: The bundle path, or an app name to resolve from Xcode build products.
    ///   - platforms: The platforms to inspect an app name for (`--platforms`, once each).
    ///   - derivedDataPath: The derived data directory to find the app in (`--derived-data-path`).
    ///   - tags: Tags to attach to the bundle (`--tags`, once each).
    ///   - json: Print JSON (`--json`).
    public func inspectBundle(
        _ bundle: String,
        platforms: [TuistPlatform] = [],
        derivedDataPath: String? = nil,
        tags: [String] = [],
        json: Bool = false
    ) -> Self {
        var args = ArgumentList(["inspect", "bundle", bundle])
        args.repeated("--platforms", platforms.map(\.rawValue))
        args.option("--derived-data-path", derivedDataPath)
        args.flag("--json", json)
        args.repeated("--tags", tags)
        return select(Operation(leading: args.arguments, shared: [.path, .configuration]))
    }

    /// `tuist inspect dependencies [--only <check>…] [--output <format>]`: checks a generated
    /// project for implicit and redundant dependencies, failing when it finds any.
    ///
    /// Replaces the deprecated `tuist inspect implicit-imports` and `tuist inspect redundant-imports`.
    ///
    /// - Parameters:
    ///   - only: The checks to run (`--only`, once each); every check when empty.
    ///   - output: The output format (`--output`); `nil` keeps the tool's default, text.
    public func inspectDependencies(
        only: [TuistDependencyInspection] = [],
        output: TuistDependencyInspectionOutput? = nil
    ) -> Self {
        var args = ArgumentList(["inspect", "dependencies"])
        args.repeated("--only", only.map(\.rawValue))
        args.option("--output", output?.rawValue)
        return select(Operation(leading: args.arguments, shared: [.path]))
    }

    /// `tuist share [<options>…] [<apps>…]`: uploads an app or CLI preview to the Tuist server and
    /// prints a link to it.
    ///
    /// - Parameters:
    ///   - apps: App names, `.app` bundles, `.ipa` or `.apk` files, an executable, or a CLI
    ///     distribution directory; the project's runnable schemes when empty.
    ///   - platforms: The platforms to share an app name for (`--platforms`, once each).
    ///   - derivedDataPath: The derived data directory to find the apps in (`--derived-data-path`).
    ///   - executable: The executable inside a CLI distribution directory (`--executable`).
    ///   - icon: A PNG icon for an executable preview (`--icon`).
    ///   - track: The preview's track, such as `beta` (`--track`).
    ///   - releaseNotes: Plain-text release notes (`--release-notes`).
    ///   - json: Print JSON (`--json`).
    public func share(
        _ apps: [String] = [],
        platforms: [TuistPlatform] = [],
        derivedDataPath: String? = nil,
        executable: String? = nil,
        icon: String? = nil,
        track: String? = nil,
        releaseNotes: String? = nil,
        json: Bool = false
    ) -> Self {
        var args = ArgumentList(["share"])
        args.repeated("--platforms", platforms.map(\.rawValue))
        args.option("--derived-data-path", derivedDataPath)
        args.option("--executable", executable)
        args.option("--icon", icon)
        args.option("--track", track)
        args.option("--release-notes", releaseNotes)
        args.flag("--json", json)
        return select(Operation(leading: args.arguments, shared: [.path, .configuration], tail: apps))
    }
}
