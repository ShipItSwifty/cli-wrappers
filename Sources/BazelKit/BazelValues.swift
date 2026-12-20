/// A test size accepted by `--test_size_filters`.
public enum BazelTestSize: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `small`.
    case small
    /// `medium`.
    case medium
    /// `large`.
    case large
    /// `enormous`.
    case enormous
}

/// A test timeout accepted by `--test_timeout_filters`.
public enum BazelTestTimeout: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `short`.
    case short
    /// `moderate`.
    case moderate
    /// `long`.
    case long
    /// `eternal`.
    case eternal
}

/// A value accepted by `--test_summary`.
public enum BazelTestSummary: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `short`: every test that ran to completion (the tool's default).
    case short
    /// `short_uncached`: like ``short``, without cached tests. Bazel 8.6 and later in the 8.x line,
    /// and 9.1 and later.
    case shortUncached = "short_uncached"
    /// `terse`: only failed and flaky tests.
    case terse
    /// `detailed`: every test that ran to completion, with its test cases.
    case detailed
    /// `detailed_uncached`: like ``detailed``, without cached tests. Bazel 8.6 and later in the 8.x
    /// line, and 9.1 and later.
    case detailedUncached = "detailed_uncached"
    /// `testcase`: a summary at test case resolution, without failure details.
    case testcase
    /// `none`: no summary.
    case none
}

/// A value accepted by `--test_sharding_strategy`.
public enum BazelTestShardingStrategy: Sendable, Equatable, Hashable {
    /// `explicit`: shard only targets with a `shard_count` attribute (the tool's default).
    case explicit
    /// `disabled`: never shard.
    case disabled
    /// `forced=<shards>`: run every test in this many shards, whatever its `shard_count`.
    case forced(shards: Int)

    /// The value passed to `--test_sharding_strategy`.
    public var rawValue: String {
        switch self {
        case .explicit:
            "explicit"
        case .disabled:
            "disabled"
        case .forced(let shards):
            "forced=\(shards)"
        }
    }
}

/// A value accepted by `--combined_report`.
public enum BazelCombinedReport: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `none`: no combined report.
    case none
    /// `lcov`: one combined LCOV report.
    case lcov
}

/// A value accepted by `--remote_download_outputs`.
public enum BazelRemoteDownloadOutputs: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `all`: download every remote output.
    case all
    /// `minimal`: download only the outputs local actions need.
    case minimal
    /// `toplevel`: like ``minimal``, plus the outputs of the top-level targets (the tool's default).
    case toplevel
}

/// A value accepted by `--bes_upload_mode`.
public enum BazelBESUploadMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `wait_for_upload_complete`: the build waits for the upload to finish (the tool's default).
    case waitForUploadComplete = "wait_for_upload_complete"
    /// `nowait_for_upload_complete`: the next build waits for the upload to finish.
    case noWaitForUploadComplete = "nowait_for_upload_complete"
    /// `fully_async`: the next build waits for the client to finish sending, not for the server
    /// to acknowledge.
    case fullyAsync = "fully_async"
}

/// A value accepted by `--lockfile_mode`.
public enum BazelLockfileMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `update`: use the lockfile and update it when it changes (the tool's default).
    case update
    /// `refresh`: like ``update``, and also refresh mutable registry information from time to time.
    case refresh
    /// `error`: use the lockfile and fail when it is out of date.
    case error
    /// `off`: neither read nor write the lockfile.
    case off
}

/// A value accepted by `--strip`.
public enum BazelStripMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `always`.
    case always
    /// `sometimes`: strip only in `fastbuild` mode (the tool's default).
    case sometimes
    /// `never`.
    case never
}

/// A value accepted by the `--macos_qos_class` startup option.
public enum BazelMacOSQoSClass: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `user-interactive`.
    case userInteractive = "user-interactive"
    /// `user-initiated`.
    case userInitiated = "user-initiated"
    /// `default` (the tool's default).
    case `default`
    /// `utility`.
    case utility
    /// `background`.
    case background
}

/// A hash function accepted by the `--digest_function` startup option.
///
/// Bazel matches the name without regard to case, and a build may register more functions, so
/// this is open: the static members are the functions Bazel registers itself, and ``init(_:)``
/// takes any other name.
public struct BazelDigestFunction: Sendable, Equatable, Hashable {
    /// The name passed to `--digest_function`.
    public let rawValue: String

    /// Creates a digest function from its name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `SHA256`.
    public static let sha256 = Self("SHA256")
    /// `SHA1`.
    public static let sha1 = Self("SHA1")
    /// `BLAKE3`.
    public static let blake3 = Self("BLAKE3")
}

/// A value accepted by `bazel query --order_output`.
public enum BazelQueryOrderOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `no`: unordered, which is fastest.
    case no
    /// `deps`: dependency-ordered.
    case deps
    /// `auto`: `deps` for `proto`, `minrank`, `maxrank`, and `graph` output, `full` otherwise (the
    /// tool's default).
    case auto
    /// `full`: a fully deterministic order.
    case full
}

/// A value accepted by `bazel cquery --transitions`.
public enum BazelCQueryTransitions: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `none` (the tool's default).
    case none
    /// `lite`: the attribute each transition applies on and the transition's class name.
    case lite
    /// `full`: ``lite`` plus each transition's effect on the options.
    case full
}

/// A value accepted by `bazel mod --output`.
public enum BazelModOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text` (the tool's default).
    case text
    /// `json`: for the graph subcommands, `show_toolchains`, and `show_execution_platforms`.
    case json
    /// `graph`: for the graph subcommands, `show_toolchains`, and `show_execution_platforms`.
    case graph
    /// `streamed_proto`: for `show_repo`. Bazel 8.6 and later in the 8.x line, and 9.0 and later.
    case streamedProto = "streamed_proto"
    /// `streamed_jsonproto`: for `show_repo`. Bazel 8.6 and later in the 8.x line, and 9.0 and
    /// later.
    case streamedJSONProto = "streamed_jsonproto"
}

/// A value accepted by `bazel config --output`.
public enum BazelConfigOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text` (the tool's default).
    case text
    /// `json`.
    case json
}

/// A value accepted by `bazel mobile-install --start`.
public enum BazelMobileInstallStart: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `no`: do not restart the app after installing it (the tool's default).
    case no
    /// `cold`: restart the app from a clean state.
    case cold
    /// `warm`: save the app's state before installing and restore it afterwards.
    case warm
    /// `debug`: wait for a debugger before restarting from a clean state.
    case debug
}

/// A value accepted by `bazel dump --skyframe`.
public enum BazelSkyframeDump: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `off` (the tool's default).
    case off
    /// `summary`.
    case summary
    /// `count`.
    case count
    /// `value`.
    case value
    /// `deps`; filtered by `skykeyFilter`.
    case deps
    /// `rdeps`; filtered by `skykeyFilter`.
    case rdeps
    /// `changed`; filtered by `skykeyFilter`.
    case changed
    /// `function_graph`; filtered by `skykeyFilter`.
    case functionGraph = "function_graph"
    /// `active_directories`.
    case activeDirectories = "active_directories"
    /// `active_directories_frontier_deps`.
    case activeDirectoriesFrontierDeps = "active_directories_frontier_deps"
}

/// A value accepted by `bazel help --help_verbosity`.
public enum BazelHelpVerbosity: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `long`: every option with its full description.
    case long
    /// `medium`: each option with its type and default (the tool's default).
    case medium
    /// `short`: option names only.
    case short
}
