internal import WrapperSupport

/// A typed Bazel startup option, placed before the command (`bazel <startup options> <command>`).
///
/// The factories cover the startup options a build or CI driver sets; any other, such as
/// `--io_nice_level=7`, renders through ``init(_:_:)``.
public struct BazelStartupOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates a startup option the factories below do not model, such as `--io_nice_level=7`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--output_base=<path>`: the server's output base.
    public static func outputBase(_ path: String) -> Self {
        Self("--output_base=\(path)")
    }

    /// `--output_user_root=<path>`: the directory output bases are created in.
    public static func outputUserRoot(_ path: String) -> Self {
        Self("--output_user_root=\(path)")
    }

    /// `--bazelrc=<path>`: an additional rc file; add it several times for several files.
    public static func bazelrc(_ path: String) -> Self {
        Self("--bazelrc=\(path)")
    }

    /// `--ignore_all_rc_files`: read no rc files.
    public static let ignoreAllRCFiles = Self("--ignore_all_rc_files")

    /// `--batch`: run without a server process. Bazel 9 deprecates it and plans to remove it, while Bazel 8 still accepts it;
    /// running ``Bazel/shutdown(iffHeapSizeGreaterThan:)`` afterwards also leaves no server behind.
    public static let batch = Self("--batch")

    /// `--nohome_rc`: do not read `$HOME/.bazelrc`.
    public static let noHomeRC = Self("--nohome_rc")

    /// `--nosystem_rc`: do not read the system-wide bazelrc.
    public static let noSystemRC = Self("--nosystem_rc")

    /// `--noworkspace_rc`: do not read the workspace's `.bazelrc`.
    public static let noWorkspaceRC = Self("--noworkspace_rc")

    /// `--host_jvm_args=<argument>`: one argument for the JVM that runs the server, such as
    /// `-Xmx4g`; add it several times for several arguments.
    public static func hostJVMArgs(_ argument: String) -> Self {
        Self("--host_jvm_args=\(argument)")
    }

    /// `--server_javabase=<path>`: the JVM that runs the server.
    public static func serverJavabase(_ path: String) -> Self {
        Self("--server_javabase=\(path)")
    }

    /// `--max_idle_secs=<seconds>`: how long the server waits idle before shutting down; `0`
    /// keeps it running.
    public static func maxIdleSecs(_ seconds: Int) -> Self {
        Self("--max_idle_secs=\(seconds)")
    }

    /// `--shutdown_on_low_sys_mem`: with ``maxIdleSecs(_:)`` set, shut an idle server down when the
    /// system runs low on memory.
    public static let shutdownOnLowSysMem = Self("--shutdown_on_low_sys_mem")

    /// `--noblock_for_lock`: exit at once instead of waiting for a running command to finish.
    public static let noBlockForLock = Self("--noblock_for_lock")

    /// `--local_startup_timeout_secs=<seconds>`: the longest the client waits to connect to the
    /// server.
    public static func localStartupTimeoutSecs(_ seconds: Int) -> Self {
        Self("--local_startup_timeout_secs=\(seconds)")
    }

    /// `--quiet`: print only errors from the client, no informational messages.
    public static let quiet = Self("--quiet")

    /// `--client_debug`: log client debug information to stderr.
    public static let clientDebug = Self("--client_debug")

    /// `--unlimit_coredumps`: raise the soft core dump limit to the hard limit.
    public static let unlimitCoredumps = Self("--unlimit_coredumps")

    /// `--macos_qos_class=<class>`: the QoS class of the server on macOS; ignored elsewhere.
    public static func macosQoSClass(_ qosClass: BazelMacOSQoSClass) -> Self {
        Self("--macos_qos_class=\(qosClass.rawValue)")
    }

    /// `--digest_function=<function>`: the hash function for file digests; it must match the
    /// remote cache's.
    public static func digestFunction(_ function: BazelDigestFunction) -> Self {
        Self("--digest_function=\(function.rawValue)")
    }

    /// `--failure_detail_out=<path>`: where the server writes a `failure_detail` protobuf message
    /// if it fails and cannot report the failure normally.
    public static func failureDetailOut(_ path: String) -> Self {
        Self("--failure_detail_out=\(path)")
    }

    /// `--server_jvm_out=<path>`: where the server's JVM output is written.
    public static func serverJVMOut(_ path: String) -> Self {
        Self("--server_jvm_out=\(path)")
    }
}

/// A typed Bazel command option (`bazel <command> <options> <targets>`).
///
/// The factories cover the options a build, test, or CI driver needs; Bazel has thousands more,
/// and any of them renders through ``init(_:_:)``. Unless its documentation says otherwise, a
/// factory's option belongs to `build` and the commands that inherit its options (`test`, `run`,
/// `coverage`, `cquery`, `aquery`, `info`, `fetch`, `vendor`, `config`, `print_action`,
/// `canonicalize-flags`, `mobile-install`); `query` and `mod` accept only some of them.
///
/// Header and credential values reach the process's argv, which other users can read with `ps`;
/// prefer ``credentialHelper(_:scope:)`` or an rc file for secrets.
public struct BazelOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, such as `--remote_proxy=unix:/tmp/proxy`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    // MARK: Configuration

    /// `--config=<name>`: a configuration from `.bazelrc`; add it several times for several.
    public static func config(_ name: String) -> Self {
        Self("--config=\(name)")
    }

    /// `--announce_rc`: print the options the rc files add.
    public static let announceRC = Self("--announce_rc")

    /// `--enable_platform_specific_config`: also read `build:linux`, `build:macos`, and similar
    /// rc lines for the host OS.
    public static let enablePlatformSpecificConfig = Self("--enable_platform_specific_config")

    /// `--compilation_mode=<mode>`.
    public static func compilationMode(_ mode: BazelCompilationMode) -> Self {
        Self("--compilation_mode=\(mode.rawValue)")
    }

    /// `--host_compilation_mode=<mode>`: the mode tools built for the execution platform use (the
    /// tool defaults to ``BazelCompilationMode/opt``).
    public static func hostCompilationMode(_ mode: BazelCompilationMode) -> Self {
        Self("--host_compilation_mode=\(mode.rawValue)")
    }

    /// `--define=<name>=<value>`.
    public static func define(_ name: String, _ value: String) -> Self {
        Self("--define=\(name)=\(value)")
    }

    /// `--action_env=<name>[=<value>]`; without a value the variable is inherited from the client.
    public static func actionEnv(_ name: String, _ value: String? = nil) -> Self {
        Self("--action_env=\(environmentAssignment(name, value))")
    }

    /// `--host_action_env=<name>[=<value>]`: an environment variable for actions in the execution
    /// configuration; without a value it is inherited from the client.
    public static func hostActionEnv(_ name: String, _ value: String? = nil) -> Self {
        Self("--host_action_env=\(environmentAssignment(name, value))")
    }

    /// `--repo_env=<name>[=<value>]`: an environment variable for repository rules only; without a
    /// value it is inherited from the client.
    public static func repoEnv(_ name: String, _ value: String? = nil) -> Self {
        Self("--repo_env=\(environmentAssignment(name, value))")
    }

    // MARK: Build control

    /// `--keep_going`: continue after an error as far as possible.
    public static let keepGoing = Self("--keep_going")

    /// `--jobs=<count>`: the number of concurrent jobs.
    public static func jobs(_ count: Int) -> Self {
        Self("--jobs=\(count)")
    }

    /// `--local_resources=<resource>=<amount>`: the amount of one local resource Bazel may use,
    /// such as `("cpu", "4")` or `("memory", "HOST_RAM*.5")`; add it once per resource.
    public static func localResources(_ resource: String, _ amount: String) -> Self {
        Self("--local_resources=\(resource)=\(amount)")
    }

    /// `--nobuild`: stop after loading and analysis, executing no actions.
    public static let noBuild = Self("--nobuild")

    /// `--check_up_to_date`: build nothing; fail when any target is out of date.
    public static let checkUpToDate = Self("--check_up_to_date")

    /// `--target_pattern_file=<path>`: read the target patterns from this file instead of the
    /// command line, so pass no targets with it.
    public static func targetPatternFile(_ path: String) -> Self {
        Self("--target_pattern_file=\(path)")
    }

    /// `--build_tests_only`: build only the `*_test` and `test_suite` targets among those requested.
    public static let buildTestsOnly = Self("--build_tests_only")

    /// `--build_tag_filters=<tags>`, comma-separated; prefix a tag with `-` to exclude it.
    public static func buildTagFilters(_ tags: [String]) -> Self {
        Self("--build_tag_filters=\(tags.joined(separator: ","))")
    }

    /// `--output_groups=<groups>`, comma-separated; prefix a group with `+` to add it to the
    /// default set or `-` to remove it, or give bare names to replace the set.
    public static func outputGroups(_ groups: [String]) -> Self {
        Self("--output_groups=\(groups.joined(separator: ","))")
    }

    /// `--aspects=<aspects>`, comma-separated, such as `//tools:lint.bzl%lint_aspect`: aspects
    /// applied to the top-level targets.
    public static func aspects(_ aspects: [String]) -> Self {
        Self("--aspects=\(aspects.joined(separator: ","))")
    }

    /// `--compile_one_dependency`: build one target that depends on each given source file, as
    /// `print_action` needs.
    public static let compileOneDependency = Self("--compile_one_dependency")

    /// `--show_result=<count>`: list each target's outputs when at most `count` targets were
    /// requested (the tool defaults to `1`; `0` prints none).
    public static func showResult(_ count: Int) -> Self {
        Self("--show_result=\(count)")
    }

    /// `--symlink_prefix=<prefix>`: the prefix of the convenience symlinks (`bazel-bin` and so on);
    /// `/` creates none.
    public static func symlinkPrefix(_ prefix: String) -> Self {
        Self("--symlink_prefix=\(prefix)")
    }

    /// `--nobuild_runfile_links`: write runfiles symlink trees only when a local action, test, or
    /// run needs them.
    public static let noBuildRunfileLinks = Self("--nobuild_runfile_links")

    /// `--stamp`: stamp binaries with the date, user, host, and workspace status.
    public static let stamp = Self("--stamp")

    /// `--embed_label=<label>`: a source control revision or release label embedded in binaries.
    public static func embedLabel(_ label: String) -> Self {
        Self("--embed_label=\(label)")
    }

    /// `--workspace_status_command=<path>`: a program that prints the key/value pairs used for
    /// stamping.
    public static func workspaceStatusCommand(_ path: String) -> Self {
        Self("--workspace_status_command=\(path)")
    }

    // MARK: Platforms and toolchains

    /// `--platforms=<label>`: the target platform.
    public static func platforms(_ label: String) -> Self {
        Self("--platforms=\(label)")
    }

    /// `--host_platform=<label>`: the platform that describes the host.
    public static func hostPlatform(_ label: String) -> Self {
        Self("--host_platform=\(label)")
    }

    /// `--extra_toolchains=<labels>`, comma-separated: toolchains considered before the registered
    /// ones.
    public static func extraToolchains(_ labels: [String]) -> Self {
        Self("--extra_toolchains=\(labels.joined(separator: ","))")
    }

    /// `--extra_execution_platforms=<labels>`, comma-separated: execution platforms considered
    /// before the registered ones.
    public static func extraExecutionPlatforms(_ labels: [String]) -> Self {
        Self("--extra_execution_platforms=\(labels.joined(separator: ","))")
    }

    /// `--android_platforms=<labels>`, comma-separated: the platforms `android_binary` targets
    /// build for; several make a fat APK.
    public static func androidPlatforms(_ labels: [String]) -> Self {
        Self("--android_platforms=\(labels.joined(separator: ","))")
    }

    /// `--features=<feature>`: enable a feature, or disable it with a leading `-`; add it once per
    /// feature.
    public static func features(_ feature: String) -> Self {
        Self("--features=\(feature)")
    }

    /// `--strip=<mode>`: whether binaries and shared libraries are stripped.
    public static func strip(_ mode: BazelStripMode) -> Self {
        Self("--strip=\(mode.rawValue)")
    }

    /// `--copt=<option>`: an option for every C, C++, and Objective-C compile.
    public static func copt(_ option: String) -> Self {
        Self("--copt=\(option)")
    }

    /// `--conlyopt=<option>`: an option for C compiles.
    public static func conlyopt(_ option: String) -> Self {
        Self("--conlyopt=\(option)")
    }

    /// `--cxxopt=<option>`: an option for C++ compiles.
    public static func cxxopt(_ option: String) -> Self {
        Self("--cxxopt=\(option)")
    }

    /// `--objccopt=<option>`: an option for Objective-C and Objective-C++ compiles.
    public static func objccopt(_ option: String) -> Self {
        Self("--objccopt=\(option)")
    }

    /// `--linkopt=<option>`: an option for links.
    public static func linkopt(_ option: String) -> Self {
        Self("--linkopt=\(option)")
    }

    /// `--host_copt=<option>`: an option for C compiles of tools built for the execution platform.
    public static func hostCopt(_ option: String) -> Self {
        Self("--host_copt=\(option)")
    }

    /// `--apple_generate_dsym`: generate `.dSYM` debug symbol files.
    public static let appleGenerateDSYM = Self("--apple_generate_dsym")

    /// `--ios_multi_cpus=<cpus>`, comma-separated, such as `sim_arm64`.
    public static func iosMultiCPUs(_ cpus: [String]) -> Self {
        Self("--ios_multi_cpus=\(cpus.joined(separator: ","))")
    }

    /// `--macos_cpus=<cpus>`, comma-separated: the architectures of macOS binaries.
    public static func macosCPUs(_ cpus: [String]) -> Self {
        Self("--macos_cpus=\(cpus.joined(separator: ","))")
    }

    /// `--tvos_cpus=<cpus>`, comma-separated: the architectures of tvOS binaries.
    public static func tvosCPUs(_ cpus: [String]) -> Self {
        Self("--tvos_cpus=\(cpus.joined(separator: ","))")
    }

    /// `--watchos_cpus=<cpus>`, comma-separated: the architectures of watchOS binaries.
    public static func watchosCPUs(_ cpus: [String]) -> Self {
        Self("--watchos_cpus=\(cpus.joined(separator: ","))")
    }

    /// `--visionos_cpus=<cpus>`, comma-separated: the architectures of visionOS binaries.
    public static func visionosCPUs(_ cpus: [String]) -> Self {
        Self("--visionos_cpus=\(cpus.joined(separator: ","))")
    }

    /// `--ios_minimum_os=<version>`, such as `17.0`.
    public static func iosMinimumOS(_ version: String) -> Self {
        Self("--ios_minimum_os=\(version)")
    }

    /// `--macos_minimum_os=<version>`, such as `14.0`.
    public static func macosMinimumOS(_ version: String) -> Self {
        Self("--macos_minimum_os=\(version)")
    }

    /// `--ios_sdk_version=<version>`: the iOS SDK to build with; the selected Xcode's default when
    /// unset.
    public static func iosSDKVersion(_ version: String) -> Self {
        Self("--ios_sdk_version=\(version)")
    }

    /// `--xcode_version=<version>`: the Xcode version used for Apple build actions.
    public static func xcodeVersion(_ version: String) -> Self {
        Self("--xcode_version=\(version)")
    }

    // MARK: Testing

    /// `--test_output=<mode>`.
    public static func testOutput(_ mode: BazelTestOutput) -> Self {
        Self("--test_output=\(mode.rawValue)")
    }

    /// `--test_summary=<format>`: the format of the test summary printed at the end.
    public static func testSummary(_ format: BazelTestSummary) -> Self {
        Self("--test_summary=\(format.rawValue)")
    }

    /// `--test_filter=<filter>`, passed to the test runner (for example `ExampleTests/testLaunch`).
    public static func testFilter(_ filter: String) -> Self {
        Self("--test_filter=\(filter)")
    }

    /// `--test_tag_filters=<tags>`, comma-separated; prefix a tag with `-` to exclude it.
    public static func testTagFilters(_ tags: [String]) -> Self {
        Self("--test_tag_filters=\(tags.joined(separator: ","))")
    }

    /// `--test_size_filters=<sizes>`: run only tests of the `include` sizes (every size when empty)
    /// that are not of the `exclude` sizes.
    public static func testSizeFilters(include: [BazelTestSize], exclude: [BazelTestSize] = []) -> Self {
        let values = include.map(\.rawValue) + exclude.map { "-\($0.rawValue)" }
        return Self("--test_size_filters=\(values.joined(separator: ","))")
    }

    /// `--test_timeout_filters=<timeouts>`: run only tests of the `include` timeouts (every timeout
    /// when empty) that are not of the `exclude` timeouts.
    public static func testTimeoutFilters(include: [BazelTestTimeout], exclude: [BazelTestTimeout] = []) -> Self {
        let values = include.map(\.rawValue) + exclude.map { "-\($0.rawValue)" }
        return Self("--test_timeout_filters=\(values.joined(separator: ","))")
    }

    /// `--test_lang_filters=<languages>`, comma-separated, such as `cc` or `java`; prefix a
    /// language with `-` to exclude it.
    public static func testLangFilters(_ languages: [String]) -> Self {
        Self("--test_lang_filters=\(languages.joined(separator: ","))")
    }

    /// `--test_timeout=<seconds>`: one timeout for every test, overriding the size-based defaults.
    public static func testTimeout(_ seconds: Int) -> Self {
        Self("--test_timeout=\(seconds)")
    }

    /// `--test_arg=<argument>`: an argument passed to every test executable; add it once per
    /// argument.
    public static func testArg(_ argument: String) -> Self {
        Self("--test_arg=\(argument)")
    }

    /// `--test_env=<name>[=<value>]`; without a value the variable is inherited from the client.
    public static func testEnv(_ name: String, _ value: String? = nil) -> Self {
        Self("--test_env=\(environmentAssignment(name, value))")
    }

    /// `--test_sharding_strategy=<strategy>`.
    public static func testShardingStrategy(_ strategy: BazelTestShardingStrategy) -> Self {
        Self("--test_sharding_strategy=\(strategy.rawValue)")
    }

    /// `--runs_per_test=<count>`.
    public static func runsPerTest(_ count: Int) -> Self {
        Self("--runs_per_test=\(count)")
    }

    /// `--flaky_test_attempts=<count>`.
    public static func flakyTestAttempts(_ count: Int) -> Self {
        Self("--flaky_test_attempts=\(count)")
    }

    /// `--cache_test_results=<setting>`: ``BazelAutoSetting/no`` reruns every test,
    /// ``BazelAutoSetting/yes`` caches every result but `external` tests (the tool defaults to
    /// ``BazelAutoSetting/auto``).
    public static func cacheTestResults(_ setting: BazelAutoSetting) -> Self {
        Self("--cache_test_results=\(setting.rawValue)")
    }

    /// `--notest_keep_going`: stop the whole build at the first test that does not pass.
    public static let noTestKeepGoing = Self("--notest_keep_going")

    /// `--check_tests_up_to_date`: run no tests; fail when any test result is out of date.
    public static let checkTestsUpToDate = Self("--check_tests_up_to_date")

    /// `--test_runner_fail_fast`: ask the test runner to stop at the first failing test case.
    public static let testRunnerFailFast = Self("--test_runner_fail_fast")

    /// `--test_tmpdir=<path>`: the base temporary directory for tests.
    public static func testTmpdir(_ path: String) -> Self {
        Self("--test_tmpdir=\(path)")
    }

    /// `--run_under=<command>`: a command prefix, such as `valgrind`, placed before the test or
    /// `run` executable.
    public static func runUnder(_ command: String) -> Self {
        Self("--run_under=\(command)")
    }

    // MARK: Coverage

    /// `--collect_code_coverage`: instrument code and collect coverage while testing; the
    /// `coverage` command sets it itself.
    public static let collectCodeCoverage = Self("--collect_code_coverage")

    /// `--instrumentation_filter=<filters>`, comma-separated regular expressions; prefix one with
    /// `-` to exclude matching targets from instrumentation.
    public static func instrumentationFilter(_ filters: [String]) -> Self {
        Self("--instrumentation_filter=\(filters.joined(separator: ","))")
    }

    /// `--instrument_test_targets`: also instrument test targets the instrumentation filter matches.
    public static let instrumentTestTargets = Self("--instrument_test_targets")

    /// `--combined_report=<type>`: the combined coverage report Bazel writes.
    public static func combinedReport(_ type: BazelCombinedReport) -> Self {
        Self("--combined_report=\(type.rawValue)")
    }

    // MARK: Caching and remote execution

    /// `--disk_cache=<path>`: a local directory used as an action cache.
    public static func diskCache(_ path: String) -> Self {
        Self("--disk_cache=\(path)")
    }

    /// `--repository_cache=<path>`: where downloaded external repository archives are cached; an
    /// empty path disables the cache.
    public static func repositoryCache(_ path: String) -> Self {
        Self("--repository_cache=\(path)")
    }

    /// `--remote_cache=<uri>`, such as `grpcs://cache.example.test`.
    public static func remoteCache(_ uri: String) -> Self {
        Self("--remote_cache=\(uri)")
    }

    /// `--remote_executor=<uri>`: the remote execution endpoint.
    public static func remoteExecutor(_ uri: String) -> Self {
        Self("--remote_executor=\(uri)")
    }

    /// `--remote_instance_name=<name>`.
    public static func remoteInstanceName(_ name: String) -> Self {
        Self("--remote_instance_name=\(name)")
    }

    /// `--remote_header=<name>=<value>`: a header sent with every remote request. The value is
    /// visible in `ps`.
    public static func remoteHeader(_ name: String, _ value: String) -> Self {
        Self("--remote_header=\(name)=\(value)")
    }

    /// `--remote_cache_header=<name>=<value>`: a header sent with remote cache requests. The value
    /// is visible in `ps`.
    public static func remoteCacheHeader(_ name: String, _ value: String) -> Self {
        Self("--remote_cache_header=\(name)=\(value)")
    }

    /// `--remote_exec_header=<name>=<value>`: a header sent with remote execution requests. The
    /// value is visible in `ps`.
    public static func remoteExecHeader(_ name: String, _ value: String) -> Self {
        Self("--remote_exec_header=\(name)=\(value)")
    }

    /// `--remote_downloader_header=<name>=<value>`: a header sent with remote downloader requests.
    /// The value is visible in `ps`.
    public static func remoteDownloaderHeader(_ name: String, _ value: String) -> Self {
        Self("--remote_downloader_header=\(name)=\(value)")
    }

    /// `--noremote_upload_local_results`: do not upload locally executed results to the remote
    /// cache.
    public static let noRemoteUploadLocalResults = Self("--noremote_upload_local_results")

    /// `--noremote_accept_cached`: ignore remotely cached action results.
    public static let noRemoteAcceptCached = Self("--noremote_accept_cached")

    /// `--remote_download_outputs=<mode>`: which remote outputs are downloaded.
    public static func remoteDownloadOutputs(_ mode: BazelRemoteDownloadOutputs) -> Self {
        Self("--remote_download_outputs=\(mode.rawValue)")
    }

    /// `--remote_timeout=<seconds>s`: the longest a remote execution or cache call may take.
    public static func remoteTimeout(seconds: Int) -> Self {
        Self("--remote_timeout=\(seconds)s")
    }

    /// `--remote_local_fallback`: run an action locally when remote execution fails.
    public static let remoteLocalFallback = Self("--remote_local_fallback")

    /// `--remote_max_connections=<count>`: the most concurrent connections to the remote backend.
    public static func remoteMaxConnections(_ count: Int) -> Self {
        Self("--remote_max_connections=\(count)")
    }

    /// `--remote_retries=<count>`: retries of a transient remote error; `0` disables them.
    public static func remoteRetries(_ count: Int) -> Self {
        Self("--remote_retries=\(count)")
    }

    /// `--remote_cache_compression`: compress cache blobs with zstd.
    public static let remoteCacheCompression = Self("--remote_cache_compression")

    /// `--credential_helper=[<scope>=]<path>`: a credential helper for remote caching, execution,
    /// and downloads; without a scope it applies to every URI.
    ///
    /// - Parameters:
    ///   - path: The helper executable: absolute, on `PATH`, or `%workspace%`-relative.
    ///   - scope: The domain it serves, such as `*.example.test`.
    public static func credentialHelper(_ path: String, scope: String? = nil) -> Self {
        Self("--credential_helper=\(scope.map { "\($0)=" } ?? "")\(path)")
    }

    /// `--google_default_credentials`: authenticate with Google Application Default Credentials.
    public static let googleDefaultCredentials = Self("--google_default_credentials")

    /// `--google_credentials=<path>`: a Google credentials file.
    public static func googleCredentials(_ path: String) -> Self {
        Self("--google_credentials=\(path)")
    }

    /// `--tls_certificate=<path>`: a certificate trusted to sign server certificates.
    public static func tlsCertificate(_ path: String) -> Self {
        Self("--tls_certificate=\(path)")
    }

    /// `--tls_client_certificate=<path>`: the TLS client certificate; needs ``tlsClientKey(_:)``.
    public static func tlsClientCertificate(_ path: String) -> Self {
        Self("--tls_client_certificate=\(path)")
    }

    /// `--tls_client_key=<path>`: the TLS client key; needs ``tlsClientCertificate(_:)``.
    public static func tlsClientKey(_ path: String) -> Self {
        Self("--tls_client_key=\(path)")
    }

    // MARK: Build Event Protocol

    /// `--build_event_json_file=<path>`: newline-delimited Build Event Protocol JSON.
    public static func buildEventJSONFile(_ path: String) -> Self {
        Self("--build_event_json_file=\(path)")
    }

    /// `--build_event_binary_file=<path>`: the Build Event Protocol as delimited binary protos.
    public static func buildEventBinaryFile(_ path: String) -> Self {
        Self("--build_event_binary_file=\(path)")
    }

    /// `--build_event_text_file=<path>`: the Build Event Protocol as text.
    public static func buildEventTextFile(_ path: String) -> Self {
        Self("--build_event_text_file=\(path)")
    }

    /// `--build_event_publish_all_actions`: publish every action, not only failed ones.
    public static let buildEventPublishAllActions = Self("--build_event_publish_all_actions")

    /// `--bes_backend=<uri>`: the Build Event Service endpoint, such as `grpcs://bes.example.test`.
    public static func besBackend(_ uri: String) -> Self {
        Self("--bes_backend=\(uri)")
    }

    /// `--bes_results_url=<url>`: the base URL Bazel prints, with the invocation id appended, to view
    /// the uploaded results.
    public static func besResultsURL(_ url: String) -> Self {
        Self("--bes_results_url=\(url)")
    }

    /// `--bes_header=<name>=<value>`: a header sent with Build Event Service requests. The value is
    /// visible in `ps`.
    public static func besHeader(_ name: String, _ value: String) -> Self {
        Self("--bes_header=\(name)=\(value)")
    }

    /// `--bes_instance_name=<name>`: the instance the Build Event Service stores the upload under.
    public static func besInstanceName(_ name: String) -> Self {
        Self("--bes_instance_name=\(name)")
    }

    /// `--bes_timeout=<seconds>s`: how long Bazel waits for the upload after the build.
    public static func besTimeout(seconds: Int) -> Self {
        Self("--bes_timeout=\(seconds)s")
    }

    /// `--bes_upload_mode=<mode>`: whether the upload blocks the end of the build.
    public static func besUploadMode(_ mode: BazelBESUploadMode) -> Self {
        Self("--bes_upload_mode=\(mode.rawValue)")
    }

    // MARK: Profiles and logs

    /// `--profile=<path>`: write a JSON trace profile to this file.
    public static func profile(_ path: String) -> Self {
        Self("--profile=\(path)")
    }

    /// `--execution_log_compact_file=<path>`: the executed spawns as a zstd-compressed compact log,
    /// the format Bazel recommends.
    public static func executionLogCompactFile(_ path: String) -> Self {
        Self("--execution_log_compact_file=\(path)")
    }

    /// `--execution_log_json_file=<path>`: the executed spawns as newline-delimited JSON.
    public static func executionLogJSONFile(_ path: String) -> Self {
        Self("--execution_log_json_file=\(path)")
    }

    /// `--execution_log_binary_file=<path>`: the executed spawns as delimited binary protos.
    public static func executionLogBinaryFile(_ path: String) -> Self {
        Self("--execution_log_binary_file=\(path)")
    }

    /// `--explain=<path>`: write why each executed step ran to this file.
    public static func explain(_ path: String) -> Self {
        Self("--explain=\(path)")
    }

    /// `--verbose_failures`: print the full command line of a failing command.
    public static let verboseFailures = Self("--verbose_failures")

    /// `--sandbox_debug`: keep sandbox contents after the build and print sandbox debug output.
    public static let sandboxDebug = Self("--sandbox_debug")

    // MARK: Terminal output

    /// `--color=<setting>`: colored output (the tool defaults to ``BazelAutoSetting/auto``).
    public static func color(_ setting: BazelAutoSetting) -> Self {
        Self("--color=\(setting.rawValue)")
    }

    /// `--curses=<setting>`: cursor control in the progress display (the tool defaults to
    /// ``BazelAutoSetting/auto``).
    public static func curses(_ setting: BazelAutoSetting) -> Self {
        Self("--curses=\(setting.rawValue)")
    }

    /// `--noshow_progress`: no progress messages.
    public static let noShowProgress = Self("--noshow_progress")

    /// `--show_progress_rate_limit=<seconds>`: the shortest interval between progress messages.
    public static func showProgressRateLimit(_ seconds: Double) -> Self {
        Self("--show_progress_rate_limit=\(fixedNotation(seconds))")
    }

    /// `--show_timestamps`: prefix messages with timestamps.
    public static let showTimestamps = Self("--show_timestamps")

    /// `--ui_event_filters=<kinds>`, comma-separated event kinds such as `-info` or `+debug`: which
    /// events the terminal shows.
    public static func uiEventFilters(_ kinds: [String]) -> Self {
        Self("--ui_event_filters=\(kinds.joined(separator: ","))")
    }

    // MARK: Execution strategies

    /// `--spawn_strategy=<strategies>`, comma-separated from highest priority, such as
    /// `["remote", "sandboxed", "local"]`.
    public static func spawnStrategy(_ strategies: [String]) -> Self {
        Self("--spawn_strategy=\(strategies.joined(separator: ","))")
    }

    /// `--strategy=<mnemonic>=<strategies>`: the strategies, comma-separated from highest priority,
    /// for actions with one mnemonic, such as `("SwiftCompile", ["worker", "local"])`.
    public static func strategy(_ mnemonic: String, _ strategies: [String]) -> Self {
        Self("--strategy=\(mnemonic)=\(strategies.joined(separator: ","))")
    }

    // MARK: External dependencies

    /// `--lockfile_mode=<mode>`: how `MODULE.bazel.lock` is used.
    public static func lockfileMode(_ mode: BazelLockfileMode) -> Self {
        Self("--lockfile_mode=\(mode.rawValue)")
    }

    /// `--registry=<url>`: a Bazel module registry; add it several times to search several, in
    /// order.
    public static func registry(_ url: String) -> Self {
        Self("--registry=\(url)")
    }

    /// `--override_module=<name>=<path>`: use a local directory for a Bazel module.
    public static func overrideModule(_ name: String, _ path: String) -> Self {
        Self("--override_module=\(name)=\(path)")
    }

    /// `--override_repository=<name>=<path>`: use a local directory for an external repository.
    public static func overrideRepository(_ name: String, _ path: String) -> Self {
        Self("--override_repository=\(name)=\(path)")
    }

    /// `--vendor_dir=<path>`: the directory `bazel vendor` fills and builds read external
    /// repositories from.
    public static func vendorDir(_ path: String) -> Self {
        Self("--vendor_dir=\(path)")
    }

    private static func environmentAssignment(_ name: String, _ value: String?) -> String {
        value.map { "\(name)=\($0)" } ?? name
    }
}

/// A value accepted by `--compilation_mode`.
public enum BazelCompilationMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `fastbuild` (the tool's default).
    case fastbuild
    /// `dbg`.
    case dbg
    /// `opt`.
    case opt
}

/// A value accepted by `--test_output`.
public enum BazelTestOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `summary` (the tool's default).
    case summary
    /// `errors`: the logs of failing tests.
    case errors
    /// `all`: the logs of every test.
    case all
    /// `streamed`: every test's output as it runs; tests run one at a time.
    case streamed
}

/// A `yes`, `no`, or `auto` value, as `--color`, `--curses`, and `--cache_test_results` take.
public enum BazelAutoSetting: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `yes`.
    case yes
    /// `no`.
    case no
    /// `auto`: decided from the terminal.
    case auto
}

/// A value accepted by `bazel query --output`.
public enum BazelQueryOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `label` (the tool's default).
    case label
    /// `label_kind`.
    case labelKind = "label_kind"
    /// `build`.
    case build
    /// `minrank`.
    case minrank
    /// `maxrank`.
    case maxrank
    /// `package`.
    case package
    /// `location`.
    case location
    /// `graph`.
    case graph
    /// `xml`.
    case xml
    /// `proto`.
    case proto
    /// `streamed_jsonproto`.
    case streamedJSONProto = "streamed_jsonproto"
    /// `streamed_proto`.
    case streamedProto = "streamed_proto"
}

/// A value accepted by `bazel cquery --output`.
public enum BazelCQueryOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `label` (the tool's default).
    case label
    /// `label_kind`.
    case labelKind = "label_kind"
    /// `transitions`; also needs `--transitions=lite` or `--transitions=full`.
    case transitions
    /// `proto`.
    case proto
    /// `streamed_proto`.
    case streamedProto = "streamed_proto"
    /// `textproto`.
    case textproto
    /// `jsonproto`.
    case jsonproto
    /// `build`.
    case build
    /// `graph`.
    case graph
    /// `starlark`; takes the expression from `--starlark:expr` or `--starlark:file`.
    case starlark
    /// `files`.
    case files
}

/// A value accepted by `bazel aquery --output`.
public enum BazelAQueryOutput: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text` (the tool's default).
    case text
    /// `summary`.
    case summary
    /// `commands`.
    case commands
    /// `proto`.
    case proto
    /// `streamed_proto`.
    case streamedProto = "streamed_proto"
    /// `textproto`.
    case textproto
    /// `jsonproto`.
    case jsonproto
}

/// A `bazel mod` subcommand.
///
/// The set grows with Bazel releases, so this is open: the static members are the subcommands
/// Bazel declares, and ``init(_:)`` takes any other.
public struct BazelModSubcommand: Sendable, Equatable, Hashable {
    /// The subcommand name passed after `mod`.
    public let rawValue: String

    /// Creates a subcommand from its name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `deps`.
    public static let deps = Self("deps")
    /// `graph`.
    public static let graph = Self("graph")
    /// `all_paths`.
    public static let allPaths = Self("all_paths")
    /// `path`.
    public static let path = Self("path")
    /// `explain`.
    public static let explain = Self("explain")
    /// `show_repo`.
    public static let showRepo = Self("show_repo")
    /// `show_extension`.
    public static let showExtension = Self("show_extension")
    /// `show_toolchains`. Bazel 9.4 and later; no Bazel 8 release has it.
    public static let showToolchains = Self("show_toolchains")
    /// `show_execution_platforms`. Bazel 9.4 and later; no Bazel 8 release has it.
    public static let showExecutionPlatforms = Self("show_execution_platforms")
    /// `dump_repo_mapping`.
    public static let dumpRepoMapping = Self("dump_repo_mapping")
    /// **Mutating**: `tidy`, which rewrites `MODULE.bazel`.
    public static let tidy = Self("tidy")
}
