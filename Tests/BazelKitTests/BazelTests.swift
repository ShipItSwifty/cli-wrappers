import SwiftyShell
import Testing

@testable import BazelKit

@Suite("Bazel")
struct BazelTests {
    private static func bazel() -> Bazel {
        Bazel(context: ShellContext(environment: [:]), executablePath: "bazel")
    }

    @Test("Defaults to the bazel executable with no arguments, and honours the executable path")
    func defaults() {
        let command = Bazel(context: ShellContext(environment: [:])).command()
        #expect(command.executableName == "bazel")
        #expect(command.arguments.isEmpty)
        let custom = Bazel(context: ShellContext(environment: [:]), executablePath: "bazelisk").version().command()
        #expect(custom.executableName == "bazelisk")
        #expect(custom.arguments == ["version"])
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.build(["//app:ExampleApp"]) }, ["build", "//app:ExampleApp"]),
            ({ @Sendable in $0.build([]) }, ["build"]),
            ({ @Sendable in $0.test(["//app:tests", "//lib:tests"]) }, ["test", "//app:tests", "//lib:tests"]),
            ({ @Sendable in $0.build(["//...", "-//app/legacy/..."]) }, ["build", "--", "//...", "-//app/legacy/..."]),
            ({ @Sendable in $0.test(["//...", "-//app:slow_tests"]) }, ["test", "--", "//...", "-//app:slow_tests"]),
            ({ @Sendable in $0.coverage(["-//app/legacy/...", "//app/..."]) }, ["coverage", "--", "-//app/legacy/...", "//app/..."]),
            ({ @Sendable in $0.fetch(["//...", "-//third_party/..."]) }, ["fetch", "--", "//...", "-//third_party/..."]),
            ({ @Sendable in $0.vendor(["//...", "-//app/legacy/..."]) }, ["vendor", "--", "//...", "-//app/legacy/..."]),
            ({ @Sendable in $0.runTarget("//tools:gen") }, ["run", "//tools:gen"]),
            (
                { @Sendable in $0.runTarget("//tools:gen", arguments: ["--out", "two words", "-dash"]) },
                ["run", "//tools:gen", "--", "--out", "two words", "-dash"]
            ),
            (
                { @Sendable in $0.runTarget("//tools:gen", arguments: ["x"], scriptPath: "run gen.sh", runInCWD: true) },
                ["run", "--script_path=run gen.sh", "--run_in_cwd", "//tools:gen", "--", "x"]
            ),
            ({ @Sendable in $0.coverage(["//a"]) }, ["coverage", "//a"]),
            ({ @Sendable in $0.query("deps(//app)") }, ["query", "deps(//app)"]),
            ({ @Sendable in $0.query("deps(//app)", output: .labelKind) }, ["query", "--output=label_kind", "deps(//app)"]),
            (
                { @Sendable in $0.query("deps(//app)", output: .graph, orderOutput: .no, options: [.noImplicitDeps, .outputFile("q.txt")])
                },
                ["query", "--output=graph", "--order_output=no", "--noimplicit_deps", "--output_file=q.txt", "deps(//app)"]
            ),
            ({ @Sendable in $0.cquery("deps(//a)") }, ["cquery", "deps(//a)"]),
            ({ @Sendable in $0.cquery("//a", output: .files) }, ["cquery", "--output=files", "//a"]),
            (
                { @Sendable in
                    $0.cquery(
                        "//a", output: .starlark, transitions: .lite, starlarkExpr: "target.label", starlarkFile: "format.cquery",
                        options: [.universeScope(["//a", "-//a/b"])])
                },
                [
                    "cquery", "--output=starlark", "--transitions=lite", "--starlark:expr=target.label", "--starlark:file=format.cquery",
                    "--universe_scope=//a,-//a/b", "//a",
                ]
            ),
            ({ @Sendable in $0.aquery("//a") }, ["aquery", "//a"]),
            ({ @Sendable in $0.aquery("//a", output: .jsonproto) }, ["aquery", "--output=jsonproto", "//a"]),
            (
                { @Sendable in
                    $0.aquery(
                        "//a", output: .summary, includeCommandline: false, includeArtifacts: true, includeParamFiles: true,
                        options: [.noToolDeps])
                },
                [
                    "aquery", "--output=summary", "--noinclude_commandline", "--include_artifacts", "--include_param_files",
                    "--notool_deps",
                    "//a",
                ]
            ),
            ({ @Sendable in $0.info() }, ["info"]),
            ({ @Sendable in $0.info(["bazel-bin"]) }, ["info", "bazel-bin"]),
            (
                { @Sendable in $0.info(["bazel-bin", "output_base"], showMakeEnv: true) },
                ["info", "--show_make_env", "bazel-bin", "output_base"]
            ),
            ({ @Sendable in $0.clean() }, ["clean"]),
            ({ @Sendable in $0.clean(expunge: true) }, ["clean", "--expunge"]),
            ({ @Sendable in $0.clean(expunge: true, async: true) }, ["clean", "--expunge", "--async"]),
            ({ @Sendable in $0.mod(.graph) }, ["mod", "graph"]),
            ({ @Sendable in $0.mod(.showRepo, arguments: ["rules_example"]) }, ["mod", "show_repo", "rules_example"]),
            (
                { @Sendable in $0.mod(.deps, arguments: ["example_module"], output: .json) },
                ["mod", "deps", "--output=json", "example_module"]
            ),
            ({ @Sendable in $0.mod(BazelModSubcommand("future_command")) }, ["mod", "future_command"]),
            ({ @Sendable in $0.fetch() }, ["fetch"]),
            ({ @Sendable in $0.fetch(["//..."]) }, ["fetch", "//..."]),
            (
                { @Sendable in $0.fetch(["//a"], all: true, configure: true, repos: ["@rules_example", "@@canonical"], force: true) },
                ["fetch", "--all", "--configure", "--repo=@rules_example", "--repo=@@canonical", "--force", "//a"]
            ),
            ({ @Sendable in $0.vendor() }, ["vendor"]),
            ({ @Sendable in $0.vendor(["//app/..."], repos: ["@rules_example"]) }, ["vendor", "--repo=@rules_example", "//app/..."]),
            ({ @Sendable in $0.config() }, ["config"]),
            (
                { @Sendable in $0.config(["abc123", "def456"], dumpAll: true, output: .json) },
                ["config", "--dump_all", "--output=json", "abc123", "def456"]
            ),
            ({ @Sendable in $0.canonicalizeFlags([]) }, ["canonicalize-flags"]),
            (
                { @Sendable in
                    $0.canonicalizeFlags(
                        ["--config=ci", "-c", "opt"], forCommand: "test", invocationPolicy: "policy.txt", canonicalizePolicy: true)
                },
                [
                    "canonicalize-flags", "--for_command=test", "--invocation_policy=policy.txt", "--canonicalize_policy", "--",
                    "--config=ci",
                    "-c", "opt",
                ]
            ),
            ({ @Sendable in $0.printAction(["app/main.cc"]) }, ["print_action", "app/main.cc"]),
            (
                { @Sendable in $0.printAction(["app/main.cc"], mnemonics: ["CppCompile", "SwiftCompile"]) },
                ["print_action", "--print_action_mnemonics=CppCompile", "--print_action_mnemonics=SwiftCompile", "app/main.cc"]
            ),
            ({ @Sendable in $0.mobileInstall("//app:example_app") }, ["mobile-install", "//app:example_app"]),
            (
                { @Sendable in
                    $0.mobileInstall(
                        "//app:example_app", device: "emulator-5554", adb: "/opt/sdk/adb", adbArgs: ["-H", "host one"], start: .warm,
                        splitAPKs: true, incremental: true)
                },
                [
                    "mobile-install", "--device=emulator-5554", "--adb=/opt/sdk/adb", "--adb_arg=-H", "--adb_arg=host one", "--start=warm",
                    "--split_apks", "--incremental", "//app:example_app",
                ]
            ),
            ({ @Sendable in $0.dump() }, ["dump"]),
            (
                { @Sendable in
                    $0.dump(
                        packages: true, actionCache: true, ruleClasses: true, rules: true, skylarkMemory: "mem.pprof",
                        skyframe: .functionGraph,
                        skykeyFilter: "FILE.*")
                },
                [
                    "dump", "--packages", "--action_cache", "--rule_classes", "--rules", "--skylark_memory=mem.pprof",
                    "--skyframe=function_graph", "--skykey_filter=FILE.*",
                ]
            ),
            ({ @Sendable in $0.shutdown() }, ["shutdown"]),
            ({ @Sendable in $0.shutdown(iffHeapSizeGreaterThan: 4096) }, ["shutdown", "--iff_heap_size_greater_than=4096"]),
            ({ @Sendable in $0.version() }, ["version"]),
            ({ @Sendable in $0.version(gnuFormat: true) }, ["version", "--gnu_format"]),
            ({ @Sendable in $0.help() }, ["help"]),
            ({ @Sendable in $0.help("build", verbosity: .long) }, ["help", "--help_verbosity=long", "build"]),
            ({ @Sendable in $0.license() }, ["license"]),
            ({ @Sendable in $0.custom(["sync", "--only=rules_example"]) }, ["sync", "--only=rules_example"]),
            ({ @Sendable in $0.custom([]) }, []),
        ] as [(@Sendable (Bazel) -> Bazel, [String])]
    )
    func operations(build: @Sendable (Bazel) -> Bazel, expected: [String]) {
        #expect(build(Self.bazel()).command().arguments == expected)
    }

    @Test("Startup options precede the command; command options precede the targets")
    func ordering() {
        let arguments = Self.bazel()
            .startupOption(.outputBase("/tmp/ob"))
            .startupOption(.noHomeRC)
            .test(["//app:tests", "//lib:tests"])
            .option(.config("ci"))
            .options([.testOutput(.errors), .buildEventJSONFile("bep.json")])
            .options([])
            .command()
            .arguments
        #expect(
            arguments == [
                "--output_base=/tmp/ob", "--nohome_rc", "test", "--config=ci", "--test_output=errors", "--build_event_json_file=bep.json",
                "//app:tests", "//lib:tests",
            ])
    }

    @Test("Options persist across commands, in either call order")
    func optionsPersist() {
        let configured = Self.bazel().startupOption(.quiet).option(.config("ci"))
        #expect(configured.build(["//a"]).command().arguments == ["--quiet", "build", "--config=ci", "//a"])
        #expect(configured.build(["//a"]).test(["//b"]).command().arguments == ["--quiet", "test", "--config=ci", "//b"])
        #expect(
            Self.bazel().build(["//a"]).option(.config("ci")).startupOption(.quiet).command().arguments == [
                "--quiet", "build", "--config=ci", "//a",
            ])
        #expect(
            configured.runTarget("//t", arguments: ["x"]).command().arguments == ["--quiet", "run", "--config=ci", "//t", "--", "x"])
        #expect(configured.custom(["sync"]).command().arguments == ["--quiet", "sync", "--config=ci"])
        #expect(configured.command().arguments == ["--quiet"])
    }

    @Test("Command options never reach version, shutdown, dump, help, or license; startup options do")
    func versionAndShutdownTakeNoCommandOptions() {
        let configured = Self.bazel().startupOption(.outputBase("/ob")).option(.config("ci"))
        #expect(configured.version().command().arguments == ["--output_base=/ob", "version"])
        #expect(configured.shutdown().command().arguments == ["--output_base=/ob", "shutdown"])
        #expect(configured.dump(rules: true).command().arguments == ["--output_base=/ob", "dump", "--rules"])
        #expect(configured.help("test").command().arguments == ["--output_base=/ob", "help", "test"])
        #expect(configured.license().command().arguments == ["--output_base=/ob", "license"])
        #expect(configured.version().info().command().arguments == ["--output_base=/ob", "info", "--config=ci"])
    }

    @Test("A command's own options precede the configured command options, which precede its targets")
    func ownOptionsPrecedeCommandOptions() {
        let configured = Self.bazel().option(.keepGoing)
        #expect(configured.clean(expunge: true).command().arguments == ["clean", "--expunge", "--keep_going"])
        #expect(configured.fetch(["//a"], force: true).command().arguments == ["fetch", "--force", "--keep_going", "//a"])
        #expect(
            configured.query("//a", output: .label, options: [.consistentLabels]).command().arguments == [
                "query", "--output=label", "--consistent_labels", "--keep_going", "//a",
            ])
        #expect(
            configured.mobileInstall("//app", device: "emulator-5554").command().arguments == [
                "mobile-install", "--device=emulator-5554", "--keep_going", "//app",
            ])
        #expect(
            configured.canonicalizeFlags(["--jobs=4"], forCommand: "build").command().arguments == [
                "canonicalize-flags", "--for_command=build", "--keep_going", "--", "--jobs=4",
            ])
    }

    @Test("Option lists append in order and may repeat")
    func optionsAppend() {
        let arguments = Self.bazel()
            .startupOption(.outputBase("/ob"))
            .startupOption(.outputBase("/ob2"))
            .option(.config("ci"))
            .option(.config("remote"))
            .build(["//a"])
            .command()
            .arguments
        #expect(arguments == ["--output_base=/ob", "--output_base=/ob2", "build", "--config=ci", "--config=remote", "//a"])
    }

    @Test("A new command drops the previous targets, run arguments, and trailing arguments")
    func operationsReplace() {
        #expect(Self.bazel().runTarget("//t", arguments: ["x"]).build(["//a"]).command().arguments == ["build", "//a"])
        #expect(Self.bazel().query("x", output: .label).build(["//a"]).command().arguments == ["build", "//a"])
        #expect(Self.bazel().test(["//a"]).trailingArguments(["--nocache_test_results"]).info().command().arguments == ["info"])
        #expect(Self.bazel().custom(["sync"]).version().command().arguments == ["version"])
        #expect(Self.bazel().canonicalizeFlags(["--jobs=4"]).license().command().arguments == ["license"])
        #expect(Self.bazel().clean(expunge: true).clean().command().arguments == ["clean"])
        #expect(Self.bazel().query("//a", options: [.noToolDeps]).query("//b").command().arguments == ["query", "//b"])
    }

    @Test("Trailing arguments follow the command options, precede the targets and run arguments, and a second call replaces the first")
    func trailingArguments() {
        let arguments = Self.bazel()
            .option(.keepGoing)
            .test(["//a"])
            .trailingArguments(["--first"])
            .trailingArguments(["--test_arg=two words", "-dash"])
            .command()
            .arguments
        #expect(arguments == ["test", "--keep_going", "--test_arg=two words", "-dash", "//a"])
        #expect(
            Self.bazel().option(.keepGoing).build(["//...", "-//app/legacy/..."]).trailingArguments(["--nobuild"]).command().arguments == [
                "build", "--keep_going", "--nobuild", "--", "//...", "-//app/legacy/...",
            ])
        #expect(
            Self.bazel().runTarget("//t", arguments: ["x"]).trailingArguments(["--run_under=echo"]).command().arguments == [
                "run", "--run_under=echo", "//t", "--", "x",
            ])
        #expect(
            Self.bazel().runTarget("//t", arguments: ["-x"]).command().arguments == [
                "run", "//t", "--", "-x",
            ])
        #expect(Self.bazel().version().trailingArguments([]).command().arguments == ["version"])
        #expect(
            Self.bazel().canonicalizeFlags(["--jobs=4"]).trailingArguments(["--for_command=test"]).command().arguments == [
                "canonicalize-flags", "--for_command=test", "--", "--jobs=4",
            ])
    }

    @Test(
        "Each command option factory renders its flag",
        arguments: [
            (BazelOption.config("ci"), ["--config=ci"]),
            (.compilationMode(.opt), ["--compilation_mode=opt"]),
            (.platforms("//platforms:ios_sim"), ["--platforms=//platforms:ios_sim"]),
            (.iosMultiCPUs(["sim_arm64", "x86_64"]), ["--ios_multi_cpus=sim_arm64,x86_64"]),
            (.buildEventJSONFile("bep.json"), ["--build_event_json_file=bep.json"]),
            (.buildEventBinaryFile("bep.bin"), ["--build_event_binary_file=bep.bin"]),
            (.testOutput(.streamed), ["--test_output=streamed"]),
            (.testFilter("ExampleTests/testLaunch"), ["--test_filter=ExampleTests/testLaunch"]),
            (.testTagFilters(["unit", "-flaky"]), ["--test_tag_filters=unit,-flaky"]),
            (.buildTagFilters(["ios"]), ["--build_tag_filters=ios"]),
            (.runsPerTest(3), ["--runs_per_test=3"]),
            (.flakyTestAttempts(2), ["--flaky_test_attempts=2"]),
            (.testEnv("CI"), ["--test_env=CI"]),
            (.testEnv("MODE", "two words"), ["--test_env=MODE=two words"]),
            (.actionEnv("A"), ["--action_env=A"]),
            (.actionEnv("A", "1"), ["--action_env=A=1"]),
            (.define("flavor", "beta"), ["--define=flavor=beta"]),
            (.keepGoing, ["--keep_going"]),
            (.jobs(8), ["--jobs=8"]),
            (.color(.no), ["--color=no"]),
            (.curses(.auto), ["--curses=auto"]),
            (.noShowProgress, ["--noshow_progress"]),
            (.verboseFailures, ["--verbose_failures"]),
            (.announceRC, ["--announce_rc"]),
            (.enablePlatformSpecificConfig, ["--enable_platform_specific_config"]),
            (.hostCompilationMode(.dbg), ["--host_compilation_mode=dbg"]),
            (.hostActionEnv("PATH"), ["--host_action_env=PATH"]),
            (.hostActionEnv("A", "1"), ["--host_action_env=A=1"]),
            (.repoEnv("CC"), ["--repo_env=CC"]),
            (.repoEnv("CC", "clang"), ["--repo_env=CC=clang"]),
            (.localResources("memory", "HOST_RAM*.5"), ["--local_resources=memory=HOST_RAM*.5"]),
            (.noBuild, ["--nobuild"]),
            (.checkUpToDate, ["--check_up_to_date"]),
            (.targetPatternFile("targets.txt"), ["--target_pattern_file=targets.txt"]),
            (.buildTestsOnly, ["--build_tests_only"]),
            (.outputGroups(["+lint", "-default"]), ["--output_groups=+lint,-default"]),
            (.aspects(["//tools:lint.bzl%lint_aspect"]), ["--aspects=//tools:lint.bzl%lint_aspect"]),
            (.compileOneDependency, ["--compile_one_dependency"]),
            (.showResult(0), ["--show_result=0"]),
            (.symlinkPrefix("/"), ["--symlink_prefix=/"]),
            (.noBuildRunfileLinks, ["--nobuild_runfile_links"]),
            (.stamp, ["--stamp"]),
            (.embedLabel("1.2.3"), ["--embed_label=1.2.3"]),
            (.workspaceStatusCommand("tools/status.sh"), ["--workspace_status_command=tools/status.sh"]),
            (.hostPlatform("//platforms:host"), ["--host_platform=//platforms:host"]),
            (.extraToolchains(["//tc:a", "//tc:b"]), ["--extra_toolchains=//tc:a,//tc:b"]),
            (.extraExecutionPlatforms(["//platforms:rbe"]), ["--extra_execution_platforms=//platforms:rbe"]),
            (.androidPlatforms(["//platforms:arm64", "//platforms:x86_64"]), ["--android_platforms=//platforms:arm64,//platforms:x86_64"]),
            (.features("-layering_check"), ["--features=-layering_check"]),
            (.strip(.never), ["--strip=never"]),
            (.copt("-O2"), ["--copt=-O2"]),
            (.conlyopt("-std=c11"), ["--conlyopt=-std=c11"]),
            (.cxxopt("-std=c++20"), ["--cxxopt=-std=c++20"]),
            (.objccopt("-fobjc-arc"), ["--objccopt=-fobjc-arc"]),
            (.linkopt("-lz"), ["--linkopt=-lz"]),
            (.hostCopt("-O1"), ["--host_copt=-O1"]),
            (.appleGenerateDSYM, ["--apple_generate_dsym"]),
            (.macosCPUs(["arm64", "x86_64"]), ["--macos_cpus=arm64,x86_64"]),
            (.tvosCPUs(["sim_arm64"]), ["--tvos_cpus=sim_arm64"]),
            (.watchosCPUs(["arm64_32"]), ["--watchos_cpus=arm64_32"]),
            (.visionosCPUs(["sim_arm64"]), ["--visionos_cpus=sim_arm64"]),
            (.iosMinimumOS("17.0"), ["--ios_minimum_os=17.0"]),
            (.macosMinimumOS("14.0"), ["--macos_minimum_os=14.0"]),
            (.iosSDKVersion("18.0"), ["--ios_sdk_version=18.0"]),
            (.xcodeVersion("16.0"), ["--xcode_version=16.0"]),
            (.testSummary(.detailedUncached), ["--test_summary=detailed_uncached"]),
            (.testSizeFilters(include: [.small, .medium]), ["--test_size_filters=small,medium"]),
            (.testSizeFilters(include: [], exclude: [.enormous]), ["--test_size_filters=-enormous"]),
            (.testTimeoutFilters(include: [.short], exclude: [.long, .eternal]), ["--test_timeout_filters=short,-long,-eternal"]),
            (.testLangFilters(["cc", "-java"]), ["--test_lang_filters=cc,-java"]),
            (.testTimeout(120), ["--test_timeout=120"]),
            (.testArg("--gtest_repeat=2"), ["--test_arg=--gtest_repeat=2"]),
            (.testShardingStrategy(.forced(shards: 4)), ["--test_sharding_strategy=forced=4"]),
            (.testShardingStrategy(.disabled), ["--test_sharding_strategy=disabled"]),
            (.cacheTestResults(.no), ["--cache_test_results=no"]),
            (.noTestKeepGoing, ["--notest_keep_going"]),
            (.checkTestsUpToDate, ["--check_tests_up_to_date"]),
            (.testRunnerFailFast, ["--test_runner_fail_fast"]),
            (.testTmpdir("/tmp/test tmp"), ["--test_tmpdir=/tmp/test tmp"]),
            (.runUnder("valgrind --quiet"), ["--run_under=valgrind --quiet"]),
            (.collectCodeCoverage, ["--collect_code_coverage"]),
            (.instrumentationFilter(["//app[/:]", "-//app/tests"]), ["--instrumentation_filter=//app[/:],-//app/tests"]),
            (.instrumentTestTargets, ["--instrument_test_targets"]),
            (.combinedReport(.lcov), ["--combined_report=lcov"]),
            (.diskCache("~/.cache/bazel-disk"), ["--disk_cache=~/.cache/bazel-disk"]),
            (.repositoryCache(""), ["--repository_cache="]),
            (.remoteCache("grpcs://cache.example.test"), ["--remote_cache=grpcs://cache.example.test"]),
            (.remoteExecutor("grpcs://rbe.example.test"), ["--remote_executor=grpcs://rbe.example.test"]),
            (.remoteInstanceName("default"), ["--remote_instance_name=default"]),
            (.remoteHeader("x-example", "a=b"), ["--remote_header=x-example=a=b"]),
            (.remoteCacheHeader("x-cache", "1"), ["--remote_cache_header=x-cache=1"]),
            (.remoteExecHeader("x-exec", "1"), ["--remote_exec_header=x-exec=1"]),
            (.remoteDownloaderHeader("x-dl", "1"), ["--remote_downloader_header=x-dl=1"]),
            (.noRemoteUploadLocalResults, ["--noremote_upload_local_results"]),
            (.noRemoteAcceptCached, ["--noremote_accept_cached"]),
            (.remoteDownloadOutputs(.minimal), ["--remote_download_outputs=minimal"]),
            (.remoteTimeout(seconds: 120), ["--remote_timeout=120s"]),
            (.remoteLocalFallback, ["--remote_local_fallback"]),
            (.remoteMaxConnections(50), ["--remote_max_connections=50"]),
            (.remoteRetries(0), ["--remote_retries=0"]),
            (.remoteCacheCompression, ["--remote_cache_compression"]),
            (.credentialHelper("tools/credential-helper"), ["--credential_helper=tools/credential-helper"]),
            (.credentialHelper("%workspace%/helper", scope: "*.example.test"), ["--credential_helper=*.example.test=%workspace%/helper"]),
            (.googleDefaultCredentials, ["--google_default_credentials"]),
            (.googleCredentials("creds.json"), ["--google_credentials=creds.json"]),
            (.tlsCertificate("ca.pem"), ["--tls_certificate=ca.pem"]),
            (.tlsClientCertificate("client.pem"), ["--tls_client_certificate=client.pem"]),
            (.tlsClientKey("client.key"), ["--tls_client_key=client.key"]),
            (.buildEventTextFile("bep.txt"), ["--build_event_text_file=bep.txt"]),
            (.buildEventPublishAllActions, ["--build_event_publish_all_actions"]),
            (.besBackend("grpcs://bes.example.test"), ["--bes_backend=grpcs://bes.example.test"]),
            (.besResultsURL("https://results.example.test/invocation/"), ["--bes_results_url=https://results.example.test/invocation/"]),
            (.besHeader("x-bes", "1"), ["--bes_header=x-bes=1"]),
            (.besInstanceName("example"), ["--bes_instance_name=example"]),
            (.besTimeout(seconds: 30), ["--bes_timeout=30s"]),
            (.besUploadMode(.fullyAsync), ["--bes_upload_mode=fully_async"]),
            (.profile("profile.json.gz"), ["--profile=profile.json.gz"]),
            (.executionLogCompactFile("exec.log"), ["--execution_log_compact_file=exec.log"]),
            (.executionLogJSONFile("exec.json"), ["--execution_log_json_file=exec.json"]),
            (.executionLogBinaryFile("exec.bin"), ["--execution_log_binary_file=exec.bin"]),
            (.explain("explain.log"), ["--explain=explain.log"]),
            (.sandboxDebug, ["--sandbox_debug"]),
            (.showProgressRateLimit(0.00001), ["--show_progress_rate_limit=0.00001"]),
            (.showProgressRateLimit(5), ["--show_progress_rate_limit=5.0"]),
            (.showTimestamps, ["--show_timestamps"]),
            (.uiEventFilters(["-info", "-debug"]), ["--ui_event_filters=-info,-debug"]),
            (.spawnStrategy(["remote", "sandboxed", "local"]), ["--spawn_strategy=remote,sandboxed,local"]),
            (.strategy("SwiftCompile", ["worker", "local"]), ["--strategy=SwiftCompile=worker,local"]),
            (.lockfileMode(.error), ["--lockfile_mode=error"]),
            (.registry("https://registry.example.test"), ["--registry=https://registry.example.test"]),
            (.overrideModule("rules_example", "../rules_example"), ["--override_module=rules_example=../rules_example"]),
            (.overrideRepository("example_repo", "/src/example repo"), ["--override_repository=example_repo=/src/example repo"]),
            (.vendorDir("third_party/vendor"), ["--vendor_dir=third_party/vendor"]),
            (BazelOption("--remote_proxy=unix:/tmp/proxy"), ["--remote_proxy=unix:/tmp/proxy"]),
            (BazelOption("--copt", "-O2"), ["--copt", "-O2"]),
        ] as [(BazelOption, [String])]
    )
    func optionFactories(option: BazelOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test(
        "Each startup option factory renders its flag",
        arguments: [
            (BazelStartupOption.outputBase("/tmp/Example Base"), ["--output_base=/tmp/Example Base"]),
            (.outputUserRoot("/tmp/root"), ["--output_user_root=/tmp/root"]),
            (.bazelrc("ci.bazelrc"), ["--bazelrc=ci.bazelrc"]),
            (.ignoreAllRCFiles, ["--ignore_all_rc_files"]),
            (.batch, ["--batch"]),
            (.noHomeRC, ["--nohome_rc"]),
            (.noSystemRC, ["--nosystem_rc"]),
            (.noWorkspaceRC, ["--noworkspace_rc"]),
            (.hostJVMArgs("-Xmx4g"), ["--host_jvm_args=-Xmx4g"]),
            (.serverJavabase("/opt/jdk"), ["--server_javabase=/opt/jdk"]),
            (.maxIdleSecs(0), ["--max_idle_secs=0"]),
            (.shutdownOnLowSysMem, ["--shutdown_on_low_sys_mem"]),
            (.noBlockForLock, ["--noblock_for_lock"]),
            (.localStartupTimeoutSecs(300), ["--local_startup_timeout_secs=300"]),
            (.quiet, ["--quiet"]),
            (.clientDebug, ["--client_debug"]),
            (.unlimitCoredumps, ["--unlimit_coredumps"]),
            (.macosQoSClass(.userInitiated), ["--macos_qos_class=user-initiated"]),
            (.digestFunction(.blake3), ["--digest_function=BLAKE3"]),
            (.digestFunction(BazelDigestFunction("SHA-256")), ["--digest_function=SHA-256"]),
            (.failureDetailOut("failure.pb"), ["--failure_detail_out=failure.pb"]),
            (.serverJVMOut("jvm.out"), ["--server_jvm_out=jvm.out"]),
            (BazelStartupOption("--io_nice_level=7"), ["--io_nice_level=7"]),
        ] as [(BazelStartupOption, [String])]
    )
    func startupFactories(option: BazelStartupOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test(
        "Each query option factory renders its flag",
        arguments: [
            (BazelQueryOption.universeScope(["//app/...", "-//app/tests/..."]), ["--universe_scope=//app/...,-//app/tests/..."]),
            (.inferUniverseScope, ["--infer_universe_scope"]),
            (.noToolDeps, ["--notool_deps"]),
            (.noImplicitDeps, ["--noimplicit_deps"]),
            (.noNodepDeps, ["--nonodep_deps"]),
            (.noIncludeAspects, ["--noinclude_aspects"]),
            (.consistentLabels, ["--consistent_labels"]),
            (.outputFile("query out.txt"), ["--output_file=query out.txt"]),
            (.lineTerminatorNull, ["--line_terminator_null"]),
            (.relativeLocations, ["--relative_locations"]),
            (.graphNodeLimit(-1), ["--graph:node_limit=-1"]),
            (.noGraphFactored, ["--nograph:factored"]),
            (BazelQueryOption("--proto:default_values=false"), ["--proto:default_values=false"]),
        ] as [(BazelQueryOption, [String])]
    )
    func queryOptionFactories(option: BazelQueryOption, expected: [String]) {
        #expect(option.arguments == expected)
        #expect(Self.bazel().cquery("//a", options: [option]).command().arguments == ["cquery"] + expected + ["//a"])
    }

    @Test("Value sets match the values bazel accepts")
    func rawValues() {
        #expect(BazelCompilationMode.allCases.map(\.rawValue) == ["fastbuild", "dbg", "opt"])
        #expect(BazelTestOutput.allCases.map(\.rawValue) == ["summary", "errors", "all", "streamed"])
        #expect(BazelAutoSetting.allCases.map(\.rawValue) == ["yes", "no", "auto"])
        #expect(
            BazelQueryOutput.allCases.map(\.rawValue) == [
                "label", "label_kind", "build", "minrank", "maxrank", "package", "location", "graph", "xml", "proto", "streamed_jsonproto",
                "streamed_proto",
            ])
        #expect(
            BazelCQueryOutput.allCases.map(\.rawValue) == [
                "label", "label_kind", "transitions", "proto", "streamed_proto", "textproto", "jsonproto", "build", "graph", "starlark",
                "files",
            ])
        #expect(
            BazelAQueryOutput.allCases.map(\.rawValue) == [
                "text", "summary", "commands", "proto", "streamed_proto", "textproto", "jsonproto",
            ])
        let subcommands: [BazelModSubcommand] = [
            .deps, .graph, .allPaths, .path, .explain, .showRepo, .showExtension, .showToolchains, .showExecutionPlatforms,
            .dumpRepoMapping, .tidy,
        ]
        #expect(
            subcommands.map(\.rawValue) == [
                "deps", "graph", "all_paths", "path", "explain", "show_repo", "show_extension", "show_toolchains",
                "show_execution_platforms", "dump_repo_mapping", "tidy",
            ])
        #expect(BazelTestSize.allCases.map(\.rawValue) == ["small", "medium", "large", "enormous"])
        #expect(BazelTestTimeout.allCases.map(\.rawValue) == ["short", "moderate", "long", "eternal"])
        #expect(
            BazelTestSummary.allCases.map(\.rawValue) == [
                "short", "short_uncached", "terse", "detailed", "detailed_uncached", "testcase", "none",
            ])
        #expect(
            [BazelTestShardingStrategy.explicit, .disabled, .forced(shards: 0)].map(\.rawValue) == ["explicit", "disabled", "forced=0"])
        #expect(BazelCombinedReport.allCases.map(\.rawValue) == ["none", "lcov"])
        #expect(BazelRemoteDownloadOutputs.allCases.map(\.rawValue) == ["all", "minimal", "toplevel"])
        #expect(
            BazelBESUploadMode.allCases.map(\.rawValue) == ["wait_for_upload_complete", "nowait_for_upload_complete", "fully_async"])
        #expect(BazelLockfileMode.allCases.map(\.rawValue) == ["update", "refresh", "error", "off"])
        #expect(BazelStripMode.allCases.map(\.rawValue) == ["always", "sometimes", "never"])
        #expect(
            BazelMacOSQoSClass.allCases.map(\.rawValue) == ["user-interactive", "user-initiated", "default", "utility", "background"])
        #expect([BazelDigestFunction.sha256, .sha1, .blake3].map(\.rawValue) == ["SHA256", "SHA1", "BLAKE3"])
        #expect(BazelQueryOrderOutput.allCases.map(\.rawValue) == ["no", "deps", "auto", "full"])
        #expect(BazelCQueryTransitions.allCases.map(\.rawValue) == ["none", "lite", "full"])
        #expect(BazelModOutput.allCases.map(\.rawValue) == ["text", "json", "graph", "streamed_proto", "streamed_jsonproto"])
        #expect(BazelConfigOutput.allCases.map(\.rawValue) == ["text", "json"])
        #expect(BazelMobileInstallStart.allCases.map(\.rawValue) == ["no", "cold", "warm", "debug"])
        #expect(
            BazelSkyframeDump.allCases.map(\.rawValue) == [
                "off", "summary", "count", "value", "deps", "rdeps", "changed", "function_graph", "active_directories",
                "active_directories_frontier_deps",
            ])
        #expect(BazelHelpVerbosity.allCases.map(\.rawValue) == ["long", "medium", "short"])
        #expect(Set([BazelOption.keepGoing, .keepGoing, .verboseFailures]).count == 2)
        #expect(Set([BazelQueryOption.noToolDeps, .noToolDeps, .noImplicitDeps]).count == 2)
        #expect(Set([BazelTestShardingStrategy.forced(shards: 2), .forced(shards: 2), .explicit]).count == 2)
        #expect(Set([BazelModSubcommand.deps, BazelModSubcommand("deps")]).count == 1)
    }
}
