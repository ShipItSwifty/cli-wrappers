import SwiftyShell
import Testing

@testable import CocoaPodsKit

@Suite("Pod")
struct PodTests {
    private static func pod() -> Pod {
        Pod(context: ShellContext(environment: [:]), executablePath: "pod")
    }

    @Test("Defaults to the pod executable with no arguments")
    func defaults() {
        let command = Pod(context: ShellContext(environment: [:])).command()
        #expect(command.executableName == "pod")
        #expect(command.arguments.isEmpty)
        let custom = Pod(context: ShellContext(environment: [:]), executablePath: "/opt/bin/pod").version().command()
        #expect(custom.executableName == "/opt/bin/pod")
        #expect(custom.arguments == ["--version"])
    }

    @Test("A bundler path runs pod through bundle exec")
    func bundler() {
        let command = Pod(context: ShellContext(environment: [:]), bundlerPath: "bundle").install().command()
        #expect(command.executableName == "bundle")
        #expect(command.arguments == ["exec", "pod", "install"])
        let custom = Pod(context: ShellContext(environment: [:]), executablePath: "vendor/pod", bundlerPath: "/opt/bin/bundle")
            .projectDirectory("ios")
            .outdated()
            .command()
        #expect(custom.executableName == "/opt/bin/bundle")
        #expect(custom.arguments == ["exec", "vendor/pod", "outdated", "--project-directory=ios"])
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.install() }, ["install"]),
            (
                { @Sendable in $0.install(repoUpdate: true, deployment: true, cleanInstall: true) },
                ["install", "--repo-update", "--deployment", "--clean-install"]
            ),
            ({ @Sendable in $0.update() }, ["update"]),
            (
                { @Sendable in $0.update(["ExampleKit", "OtherKit"], repoUpdate: false) },
                ["update", "ExampleKit", "OtherKit", "--no-repo-update"]
            ),
            ({ @Sendable in $0.repoUpdate() }, ["repo", "update"]),
            ({ @Sendable in $0.deintegrate() }, ["deintegrate"]),
            ({ @Sendable in $0.outdated() }, ["outdated"]),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.custom(["spec", "lint"]) }, ["spec", "lint"]),
            ({ @Sendable in $0.custom([]) }, []),
        ] as [(@Sendable (Pod) -> Pod, [String])]
    )
    func operations(build: @Sendable (Pod) -> Pod, expected: [String]) {
        #expect(build(Self.pod()).command().arguments == expected)
    }

    @Test("The project directory reaches only the subcommands that take it")
    func projectDirectoryPerOperation() {
        let configured = Self.pod().projectDirectory("Example App/ios")
        #expect(configured.install().command().arguments == ["install", "--project-directory=Example App/ios"])
        #expect(configured.update(["ExampleKit"]).command().arguments == ["update", "ExampleKit", "--project-directory=Example App/ios"])
        #expect(configured.outdated().command().arguments == ["outdated", "--project-directory=Example App/ios"])
        #expect(configured.deintegrate().command().arguments == ["deintegrate", "--project-directory=Example App/ios"])
        #expect(configured.repoUpdate().command().arguments == ["repo", "update"])
        #expect(configured.version().command().arguments == ["--version"])
        #expect(configured.custom(["spec", "lint"]).command().arguments == ["spec", "lint"])
        #expect(configured.command().arguments.isEmpty)
    }

    @Test("Global options reach every subcommand, in either call order")
    func globalOptions() {
        #expect(Self.pod().verbose().noANSI().repoUpdate().command().arguments == ["repo", "update", "--verbose", "--no-ansi"])
        #expect(Self.pod().outdated().verbose().noANSI().command().arguments == ["outdated", "--verbose", "--no-ansi"])
        #expect(Self.pod().verbose().custom(["spec", "lint"]).command().arguments == ["spec", "lint", "--verbose"])
        #expect(Self.pod().noANSI().command().arguments == ["--no-ansi"])
    }

    @Test("Setters are idempotent: a second call replaces the first")
    func settersTwice() {
        let arguments = Self.pod()
            .projectDirectory("one")
            .projectDirectory("two")
            .verbose()
            .verbose()
            .noANSI()
            .noANSI()
            .install()
            .command()
            .arguments
        #expect(arguments == ["install", "--project-directory=two", "--verbose", "--no-ansi"])
        let cleared = Self.pod().projectDirectory("a").projectDirectory(nil).verbose().verbose(false).noANSI().noANSI(false)
        #expect(cleared.install().command().arguments == ["install"])
    }

    @Test("A new subcommand drops the previous positionals and trailing arguments")
    func operationsReplace() {
        #expect(Self.pod().update(["ExampleKit"]).outdated().command().arguments == ["outdated"])
        #expect(Self.pod().install(deployment: true).trailingArguments(["--silent"]).deintegrate().command().arguments == ["deintegrate"])
        #expect(Self.pod().custom(["spec", "lint"]).version().command().arguments == ["--version"])
    }

    @Test("Trailing arguments come last and a second call replaces the first")
    func trailingArguments() {
        let arguments = Self.pod()
            .projectDirectory("ios")
            .install()
            .trailingArguments(["--first"])
            .trailingArguments(["--silent", "two words", "-dash"])
            .command()
            .arguments
        #expect(arguments == ["install", "--project-directory=ios", "--silent", "two words", "-dash"])
        #expect(Self.pod().install().trailingArguments([]).command().arguments == ["install"])
    }
}
