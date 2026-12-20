import Foundation
internal import WrapperSupport

// MARK: - Crashlytics signal commands
//
// `android signals` reads field crash, ANR, and heap dump data from Crashlytics with the signed-in
// account (`android auth`). The `crashes` and `heaps` groups take the Firebase app id
// (`--firebase-app`, e.g. `1:123456789012:android:0123456789abcdef`), rendered before the
// subcommand. `format` defaults to `nil`, the tool's text output.

extension AndroidCLI {

    /// `android signals context [--firebase-project=<id>] [--format=<format>]` — List the
    /// Crashlytics projects and apps the account can read.
    ///
    /// - Parameters:
    ///   - firebaseProject: Pass `--firebase-project` to list the Android apps of this Firebase
    ///     project.
    ///   - format: Pass `--format`.
    public func signalsContext(firebaseProject: String? = nil, format: AndroidCLIOutputFormat? = nil) -> Self {
        var args = ArgumentList(["signals", "context"])
        args.equalsOption("--firebase-project", firebaseProject)
        args.equalsOption("--format", format?.rawValue)
        return operation(args.arguments)
    }

    /// `android signals crashes --firebase-app=<id> list [options]` — List crash, ANR, and non-fatal
    /// issue clusters with their affected user and event counts.
    ///
    /// - Parameters:
    ///   - firebaseApp: The Firebase app id (`--firebase-app`).
    ///   - filter: The API level, app version, and device filters.
    ///   - type: Pass `--type` to list one issue type. The tool lists every type without it.
    ///   - sortBy: Pass `--sort-by` with the count to sort by, descending.
    ///   - minEventCount: Pass `--min-event-count` to skip issues with fewer events.
    ///   - minUserCount: Pass `--min-user-count` to skip issues affecting fewer users.
    ///   - limit: Pass `--limit` with the most issues to return, `1` to `5000`. The tool defaults
    ///     to `100`.
    ///   - timeframe: Pass `--timeframe`. The tool defaults to the last 7 days.
    ///   - format: Pass `--format`.
    public func signalsCrashesList(
        firebaseApp: String,
        filter: AndroidCLISignalsFilter = AndroidCLISignalsFilter(),
        type: AndroidCLIIssueType? = nil,
        sortBy: AndroidCLICrashSort? = nil,
        minEventCount: Int? = nil,
        minUserCount: Int? = nil,
        limit: Int? = nil,
        timeframe: AndroidCLISignalsTimeframe? = nil,
        format: AndroidCLIOutputFormat? = nil
    ) -> Self {
        var args = signalsArguments(group: "crashes", command: "list", firebaseApp: firebaseApp)
        args.append(contentsOf: filter.arguments)
        args.equalsOption("--type", type?.rawValue)
        args.equalsOption("--sort-by", sortBy?.rawValue)
        args.equalsOption("--min-event-count", minEventCount)
        args.equalsOption("--min-user-count", minUserCount)
        args.equalsOption("--limit", limit)
        args.equalsOption("--timeframe", timeframe?.rawValue)
        args.equalsOption("--format", format?.rawValue)
        return operation(args.arguments)
    }

    /// `android signals crashes --firebase-app=<id> describe [options] <issue-id>` — Show an issue
    /// cluster's metadata, OS and device distributions, stack trace, custom keys, and logs.
    ///
    /// - Parameters:
    ///   - issueID: The issue id from
    ///     ``signalsCrashesList(firebaseApp:filter:type:sortBy:minEventCount:minUserCount:limit:timeframe:format:)``,
    ///     e.g. `firebase/abc123`.
    ///   - firebaseApp: The Firebase app id (`--firebase-app`).
    ///   - include: The sections to show, joined with commas into `--include`. Empty shows every
    ///     section.
    ///   - sampleID: Pass `--sample-id` to inspect this sample event instead of the tool's pick.
    ///   - timeframe: Pass `--timeframe` for the distributions' time window.
    ///   - format: Pass `--format`.
    public func signalsCrashesDescribe(
        issueID: String,
        firebaseApp: String,
        include: [AndroidCLICrashSection] = [],
        sampleID: String? = nil,
        timeframe: AndroidCLISignalsTimeframe? = nil,
        format: AndroidCLIOutputFormat? = nil
    ) -> Self {
        var args = signalsArguments(group: "crashes", command: "describe", firebaseApp: firebaseApp)
        args.commaSeparated("--include", include.map(\.rawValue))
        args.equalsOption("--sample-id", sampleID)
        args.equalsOption("--timeframe", timeframe?.rawValue)
        args.equalsOption("--format", format?.rawValue)
        args.append(issueID)
        return operation(args.arguments)
    }

    /// `android signals crashes --firebase-app=<id> facets [options] <dimension>…` — Break crash
    /// event counts down by one or more dimensions and list the valid filter values.
    ///
    /// - Parameters:
    ///   - dimensions: The dimensions to break down by.
    ///   - firebaseApp: The Firebase app id (`--firebase-app`).
    ///   - filter: The API level, app version, and device filters.
    ///   - type: Pass `--type` to count one issue type.
    ///   - limit: Pass `--limit` with the most top-level results to return.
    ///   - timeframe: Pass `--timeframe`.
    ///   - format: Pass `--format`.
    public func signalsCrashesFacets(
        dimensions: [AndroidCLICrashDimension],
        firebaseApp: String,
        filter: AndroidCLISignalsFilter = AndroidCLISignalsFilter(),
        type: AndroidCLIIssueType? = nil,
        limit: Int? = nil,
        timeframe: AndroidCLISignalsTimeframe? = nil,
        format: AndroidCLIOutputFormat? = nil
    ) -> Self {
        var args = signalsArguments(group: "crashes", command: "facets", firebaseApp: firebaseApp)
        args.append(contentsOf: filter.arguments)
        args.equalsOption("--type", type?.rawValue)
        args.equalsOption("--limit", limit)
        args.equalsOption("--timeframe", timeframe?.rawValue)
        args.equalsOption("--format", format?.rawValue)
        args.append(contentsOf: dimensions.map(\.rawValue))
        return operation(args.arguments)
    }

    /// `android signals crashes --firebase-app=<id> samples [options] <issue-id>` — List sample
    /// events of an issue cluster with their timestamps, devices, and API levels.
    ///
    /// - Parameters:
    ///   - issueID: The issue id, e.g. `firebase/abc123`.
    ///   - firebaseApp: The Firebase app id (`--firebase-app`).
    ///   - filter: The API level, app version, and device filters.
    ///   - limit: Pass `--limit` with the most events to return.
    ///   - timeframe: Pass `--timeframe`.
    ///   - format: Pass `--format`.
    public func signalsCrashesSamples(
        issueID: String,
        firebaseApp: String,
        filter: AndroidCLISignalsFilter = AndroidCLISignalsFilter(),
        limit: Int? = nil,
        timeframe: AndroidCLISignalsTimeframe? = nil,
        format: AndroidCLIOutputFormat? = nil
    ) -> Self {
        var args = signalsArguments(group: "crashes", command: "samples", firebaseApp: firebaseApp)
        args.append(contentsOf: filter.arguments)
        args.equalsOption("--limit", limit)
        args.equalsOption("--timeframe", timeframe?.rawValue)
        args.equalsOption("--format", format?.rawValue)
        args.append(issueID)
        return operation(args.arguments)
    }

    /// `android signals heaps --firebase-app=<id> list [options]` — List heap dumps collected on
    /// low-memory events.
    ///
    /// - Parameters:
    ///   - firebaseApp: The Firebase app id (`--firebase-app`).
    ///   - filter: The API level, app version, and device filters.
    ///   - kind: Pass `--kind` with the low-memory event kind. The tool defaults to every kind.
    ///   - sortBy: Pass `--sort-by`. The tool sorts by collection time without it.
    ///   - limit: Pass `--limit` with the most heap dumps to return.
    ///   - timeframe: Pass `--timeframe`.
    ///   - format: Pass `--format`.
    public func signalsHeapsList(
        firebaseApp: String,
        filter: AndroidCLISignalsFilter = AndroidCLISignalsFilter(),
        kind: AndroidCLIHeapKind? = nil,
        sortBy: AndroidCLIHeapSort? = nil,
        limit: Int? = nil,
        timeframe: AndroidCLISignalsTimeframe? = nil,
        format: AndroidCLIOutputFormat? = nil
    ) -> Self {
        var args = signalsArguments(group: "heaps", command: "list", firebaseApp: firebaseApp)
        args.append(contentsOf: filter.arguments)
        args.equalsOption("--kind", kind?.rawValue)
        args.equalsOption("--sort-by", sortBy?.rawValue)
        args.equalsOption("--limit", limit)
        args.equalsOption("--timeframe", timeframe?.rawValue)
        args.equalsOption("--format", format?.rawValue)
        return operation(args.arguments)
    }

    /// `android signals heaps --firebase-app=<id> describe [options] <heap-id>` — Show a heap dump's
    /// issue, metadata, custom keys, and logs.
    ///
    /// - Parameters:
    ///   - heapID: The heap dump id from
    ///     ``signalsHeapsList(firebaseApp:filter:kind:sortBy:limit:timeframe:format:)``.
    ///   - firebaseApp: The Firebase app id (`--firebase-app`).
    ///   - include: The sections to show, joined with commas into `--include`. Empty shows every
    ///     section.
    ///   - format: Pass `--format`.
    public func signalsHeapsDescribe(
        heapID: String,
        firebaseApp: String,
        include: [AndroidCLIHeapSection] = [],
        format: AndroidCLIOutputFormat? = nil
    ) -> Self {
        var args = signalsArguments(group: "heaps", command: "describe", firebaseApp: firebaseApp)
        args.commaSeparated("--include", include.map(\.rawValue))
        args.equalsOption("--format", format?.rawValue)
        args.append(heapID)
        return operation(args.arguments)
    }

    /// `android signals heaps --firebase-app=<id> download [options] --output=<dir> <heap-id>…` —
    /// Download heap dumps as Perfetto traces.
    ///
    /// - Parameters:
    ///   - heapIDs: The heap dumps to download.
    ///   - firebaseApp: The Firebase app id (`--firebase-app`).
    ///   - output: The directory to download into (`--output`); the tool creates it when missing.
    ///   - force: Pass `--force` to download heap dumps whose files already exist again.
    ///   - format: Pass `--format`.
    public func signalsHeapsDownload(
        heapIDs: [String],
        firebaseApp: String,
        output: String,
        force: Bool = false,
        format: AndroidCLIOutputFormat? = nil
    ) -> Self {
        var args = signalsArguments(group: "heaps", command: "download", firebaseApp: firebaseApp)
        args.equalsOption("--output", output)
        args.flag("--force", force)
        args.equalsOption("--format", format?.rawValue)
        args.append(contentsOf: heapIDs)
        return operation(args.arguments)
    }

    private func signalsArguments(group: String, command: String, firebaseApp: String) -> ArgumentList {
        ArgumentList(["signals", group, "--firebase-app=\(firebaseApp)", command])
    }
}

/// The API level, app version, and device filters of the `android signals` list commands.
public struct AndroidCLISignalsFilter: Sendable, Equatable, Hashable {
    /// `--api-level`: an API level or OS version, e.g. `34`, `API 34`, or `Android 14`.
    public var apiLevel: String?
    /// `--app-version`: a version name or build version, e.g. `1.2.3` or `1.2.3 (1042)`.
    public var appVersion: String?
    /// `--device`, once each: device marketing names, model codes, or manufacturers, e.g.
    /// `Pixel 8` or `Samsung`.
    public var devices: [String]

    /// Creates a filter. An empty filter renders no arguments.
    public init(apiLevel: String? = nil, appVersion: String? = nil, devices: [String] = []) {
        self.apiLevel = apiLevel
        self.appVersion = appVersion
        self.devices = devices
    }

    /// The arguments this filter renders.
    public var arguments: [String] {
        var args = ArgumentList()
        args.equalsOption("--api-level", apiLevel)
        args.equalsOption("--app-version", appVersion)
        args.repeatedEquals("--device", devices)
        return args.arguments
    }
}

/// A `--timeframe` window of the `android signals` commands.
public enum AndroidCLISignalsTimeframe: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `24h`.
    case last24Hours = "24h"
    /// `7d`: the tool's default.
    case last7Days = "7d"
    /// `30d`.
    case last30Days = "30d"
    /// `60d`.
    case last60Days = "60d"
    /// `90d`.
    case last90Days = "90d"
}

/// An issue type for `android signals crashes` (`--type`).
///
/// The tool also accepts `fatal` as another name for ``crash``.
public enum AndroidCLIIssueType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `crash`.
    case crash
    /// `anr`.
    case anr
    /// `non-fatal`.
    case nonFatal = "non-fatal"
}

/// The `--sort-by` count of ``AndroidCLI/signalsCrashesList(firebaseApp:filter:type:sortBy:minEventCount:minUserCount:limit:timeframe:format:)``.
public enum AndroidCLICrashSort: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `users`.
    case users
    /// `events`.
    case events
}

/// A dimension for ``AndroidCLI/signalsCrashesFacets(dimensions:firebaseApp:filter:type:limit:timeframe:format:)``.
///
/// The tool also accepts `version` for ``appVersion`` and `os` for ``apiLevel``.
public enum AndroidCLICrashDimension: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `app-version`.
    case appVersion = "app-version"
    /// `api-level`.
    case apiLevel = "api-level"
    /// `device`.
    case device
}

/// A section of ``AndroidCLI/signalsCrashesDescribe(issueID:firebaseApp:include:sampleID:timeframe:format:)``.
public enum AndroidCLICrashSection: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `all`: the tool's default.
    case all
    /// `stack`.
    case stack
    /// `distributions`.
    case distributions
    /// `metadata`.
    case metadata
    /// `logs`.
    case logs
    /// `keys`.
    case keys
}

/// A section of ``AndroidCLI/signalsHeapsDescribe(heapID:firebaseApp:include:format:)``.
public enum AndroidCLIHeapSection: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `all`: the tool's default.
    case all
    /// `keys`.
    case keys
    /// `logs`.
    case logs
}

/// The low-memory event kind of ``AndroidCLI/signalsHeapsList(firebaseApp:filter:kind:sortBy:limit:timeframe:format:)``
/// (`--kind`).
public enum AndroidCLIHeapKind: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `oom`.
    case oom
    /// `mlk`.
    case mlk
    /// `all`: the tool's default.
    case all
}

/// The `--sort-by` order of ``AndroidCLI/signalsHeapsList(firebaseApp:filter:kind:sortBy:limit:timeframe:format:)``.
public enum AndroidCLIHeapSort: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `time`: the tool's default.
    case time
    /// `size`.
    case size
}
