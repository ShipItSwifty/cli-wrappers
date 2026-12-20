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
            ({ @Sendable in $0.runTarget("//tools:gen") }, ["run", "//tools:gen"]),
            (
                { @Sendable in $0.runTarget("//tools:gen", arguments: ["--out", "two words", "-dash"]) },
                ["run", "//tools:gen", "--", "--out", "two words", "-dash"]
            ),
            ({ @Sendable in $0.coverage(["//a"]) }, ["coverage", "//a"]),
            ({ @Sendable in $0.query("deps(//app)") }, ["query", "deps(//app)"]),
            ({ @Sendable in $0.query("deps(//app)", output: .labelKind) }, ["query", "--output=label_kind", "deps(//app)"]),
            ({ @Sendable in $0.cquery("deps(//a)") }, ["cquery", "deps(//a)"]),
            ({ @Sendable in $0.cquery("//a", output: .files) }, ["cquery", "--output=files", "//a"]),
            ({ @Sendable in $0.aquery("//a") }, ["aquery", "//a"]),
            ({ @Sendable in $0.aquery("//a", output: .jsonproto) }, ["aquery", "--output=jsonproto", "//a"]),
            ({ @Sendable in $0.info() }, ["info"]),
            ({ @Sendable in $0.info("bazel-bin") }, ["info", "bazel-bin"]),
            ({ @Sendable in $0.clean() }, ["clean"]),
            ({ @Sendable in $0.clean(expunge: true) }, ["clean", "--expunge"]),
            ({ @Sendable in $0.mod(.graph) }, ["mod", "graph"]),
            ({ @Sendable in $0.mod(.showRepo, arguments: ["rules_example"]) }, ["mod", "show_repo", "rules_example"]),
            ({ @Sendable in $0.mod(BazelModSubcommand("future_command")) }, ["mod", "future_command"]),
            ({ @Sendable in $0.fetch() }, ["fetch"]),
            ({ @Sendable in $0.fetch(["//..."]) }, ["fetch", "//..."]),
            ({ @Sendable in $0.shutdown() }, ["shutdown"]),
            ({ @Sendable in $0.version() }, ["version"]),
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
            .startupOption(.batch)
            .test(["//app:tests", "//lib:tests"])
            .option(.config("ci"))
            .options([.testOutput(.errors), .buildEventJSONFile("bep.json")])
            .options([])
            .command()
            .arguments
        #expect(
            arguments == [
                "--output_base=/tmp/ob", "--batch", "test", "--config=ci", "--test_output=errors", "--build_event_json_file=bep.json",
                "//app:tests", "//lib:tests",
            ])
    }

    @Test("Options persist across commands, in either call order")
    func optionsPersist() {
        let configured = Self.bazel().startupOption(.batch).option(.config("ci"))
        #expect(configured.build(["//a"]).command().arguments == ["--batch", "build", "--config=ci", "//a"])
        #expect(configured.build(["//a"]).test(["//b"]).command().arguments == ["--batch", "test", "--config=ci", "//b"])
        #expect(
            Self.bazel().build(["//a"]).option(.config("ci")).startupOption(.batch).command().arguments == [
                "--batch", "build", "--config=ci", "//a",
            ])
        #expect(
            configured.runTarget("//t", arguments: ["x"]).command().arguments == ["--batch", "run", "--config=ci", "//t", "--", "x"])
        #expect(configured.custom(["sync"]).command().arguments == ["--batch", "sync", "--config=ci"])
        #expect(configured.command().arguments == ["--batch"])
    }

    @Test("Command options never reach version or shutdown; startup options do")
    func versionAndShutdownTakeNoCommandOptions() {
        let configured = Self.bazel().startupOption(.outputBase("/ob")).option(.config("ci"))
        #expect(configured.version().command().arguments == ["--output_base=/ob", "version"])
        #expect(configured.shutdown().command().arguments == ["--output_base=/ob", "shutdown"])
        #expect(configured.version().info().command().arguments == ["--output_base=/ob", "info", "--config=ci"])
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
    }

    @Test("Trailing arguments follow the targets, precede run arguments, and a second call replaces the first")
    func trailingArguments() {
        let arguments = Self.bazel()
            .option(.keepGoing)
            .test(["//a"])
            .trailingArguments(["--first"])
            .trailingArguments(["--test_arg=two words", "-dash"])
            .command()
            .arguments
        #expect(arguments == ["test", "--keep_going", "//a", "--test_arg=two words", "-dash"])
        #expect(
            Self.bazel().runTarget("//t", arguments: ["x"]).trailingArguments(["--run_under=echo"]).command().arguments == [
                "run", "//t", "--run_under=echo", "--", "x",
            ])
        #expect(Self.bazel().version().trailingArguments([]).command().arguments == ["version"])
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
            (BazelOption("--remote_cache=grpc://cache.example.test"), ["--remote_cache=grpc://cache.example.test"]),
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
            (BazelStartupOption("--host_jvm_args=-Xmx4g"), ["--host_jvm_args=-Xmx4g"]),
        ] as [(BazelStartupOption, [String])]
    )
    func startupFactories(option: BazelStartupOption, expected: [String]) {
        #expect(option.arguments == expected)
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
        #expect(Set([BazelOption.keepGoing, .keepGoing, .verboseFailures]).count == 2)
        #expect(Set([BazelModSubcommand.deps, BazelModSubcommand("deps")]).count == 1)
    }
}
