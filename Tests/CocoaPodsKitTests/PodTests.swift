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
            (
                {
                    @Sendable in
                    $0.update(
                        sources: ["https://cdn.example.test/", "example-specs"],
                        excludePods: ["SlowKit", "OldKit"],
                        cleanInstall: true
                    )
                },
                ["update", "--sources=https://cdn.example.test/,example-specs", "--exclude-pods=SlowKit,OldKit", "--clean-install"]
            ),
            ({ @Sendable in $0.outdated() }, ["outdated"]),
            (
                { @Sendable in $0.outdated(repoUpdate: false, ignorePrerelease: true) },
                ["outdated", "--no-repo-update", "--ignore-prerelease"]
            ),
            ({ @Sendable in $0.deintegrate() }, ["deintegrate"]),
            ({ @Sendable in $0.deintegrate(path: "Example App.xcodeproj") }, ["deintegrate", "Example App.xcodeproj"]),
            ({ @Sendable in $0.initialize() }, ["init"]),
            ({ @Sendable in $0.initialize(path: "Example.xcodeproj") }, ["init", "Example.xcodeproj"]),
            ({ @Sendable in $0.environmentReport() }, ["env"]),
            ({ @Sendable in $0.list() }, ["list"]),
            ({ @Sendable in $0.list(update: true, stats: true) }, ["list", "--update", "--stats"]),
            ({ @Sendable in $0.search("network") }, ["search", "network"]),
            (
                {
                    @Sendable in
                    $0.search("^Example.*", regex: true, simple: true, stats: true, platforms: [.iOS, .macOS, .visionOS], pager: false)
                },
                ["search", "^Example.*", "--regex", "--simple", "--stats", "--ios", "--osx", "--visionos", "--no-pager"]
            ),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.custom(["try", "ExampleKit"]) }, ["try", "ExampleKit"]),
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
        #expect(
            configured.ipcPodfile("Podfile").command().arguments == ["ipc", "podfile", "Podfile", "--project-directory=Example App/ios"])
        #expect(
            configured.ipcPodfileJSON("Podfile").command().arguments == [
                "ipc", "podfile-json", "Podfile", "--project-directory=Example App/ios",
            ])
        #expect(configured.repoUpdate().command().arguments == ["repo", "update"])
        #expect(configured.initialize().command().arguments == ["init"])
        #expect(configured.specLint().command().arguments == ["spec", "lint"])
        #expect(configured.version().command().arguments == ["--version"])
        #expect(configured.custom(["spec", "lint"]).command().arguments == ["spec", "lint"])
        #expect(configured.command().arguments.isEmpty)
    }

    @Test("Global options reach every subcommand, in either call order")
    func globalOptions() {
        #expect(
            Self.pod().verbose().noANSI().silent().allowRoot().repoUpdate().command().arguments == [
                "repo", "update", "--verbose", "--no-ansi", "--silent", "--allow-root",
            ])
        #expect(Self.pod().outdated().verbose().noANSI().command().arguments == ["outdated", "--verbose", "--no-ansi"])
        #expect(Self.pod().verbose().custom(["spec", "lint"]).command().arguments == ["spec", "lint", "--verbose"])
        #expect(Self.pod().noANSI().command().arguments == ["--no-ansi"])
        #expect(Self.pod().allowRoot().silent().command().arguments == ["--silent", "--allow-root"])
    }

    @Test("Silent does not reach the subcommands that always print")
    func silentPerOperation() {
        let configured = Self.pod().silent().allowRoot()
        #expect(configured.environmentReport().command().arguments == ["env", "--allow-root"])
        #expect(configured.search("network").command().arguments == ["search", "network", "--allow-root"])
        #expect(configured.pluginsList().command().arguments == ["plugins", "list", "--allow-root"])
        #expect(configured.pluginsInstalled().command().arguments == ["plugins", "installed", "--allow-root"])
        #expect(configured.pluginsSearch("lint").command().arguments == ["plugins", "search", "lint", "--allow-root"])
        #expect(configured.install().command().arguments == ["install", "--silent", "--allow-root"])
        #expect(configured.trunkInfo("ExampleKit").command().arguments == ["trunk", "info", "ExampleKit", "--silent", "--allow-root"])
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
            .silent()
            .silent()
            .allowRoot()
            .allowRoot()
            .install()
            .command()
            .arguments
        #expect(arguments == ["install", "--project-directory=two", "--verbose", "--no-ansi", "--silent", "--allow-root"])
        let cleared = Self.pod()
            .projectDirectory("a").projectDirectory(nil)
            .verbose().verbose(false)
            .noANSI().noANSI(false)
            .silent().silent(false)
            .allowRoot().allowRoot(false)
        #expect(cleared.install().command().arguments == ["install"])
    }

    @Test("A new subcommand drops the previous positionals and trailing arguments")
    func operationsReplace() {
        #expect(Self.pod().update(["ExampleKit"]).outdated().command().arguments == ["outdated"])
        #expect(Self.pod().install(deployment: true).trailingArguments(["--silent"]).deintegrate().command().arguments == ["deintegrate"])
        #expect(Self.pod().custom(["spec", "lint"]).version().command().arguments == ["--version"])
        #expect(Self.pod().specLint(["Example.podspec"]).repoList().command().arguments == ["repo", "list"])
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

    @Test("Empty lists add nothing")
    func emptyArrays() {
        #expect(Self.pod().update([], sources: [], excludePods: []).command().arguments == ["update"])
        #expect(Self.pod().search("network", platforms: []).command().arguments == ["search", "network"])
        #expect(Self.pod().specLint([]).command().arguments == ["spec", "lint"])
    }

    @Test("Platforms match the names CocoaPods accepts")
    func platforms() {
        #expect(PodPlatform.allCases.map(\.rawValue) == ["ios", "macos", "tvos", "watchos", "visionos"])
        #expect(PodPlatform.allCases.map(\.searchFlag) == ["--ios", "--osx", "--tvos", "--watchos", "--visionos"])
    }
}

@Suite("Pod specs, repos, and trunk")
struct PodSpecTests {
    private static func pod() -> Pod {
        Pod(context: ShellContext(environment: [:]), executablePath: "pod")
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.repoList() }, ["repo", "list"]),
            ({ @Sendable in $0.repoList(countOnly: true) }, ["repo", "list", "--count-only"]),
            (
                { @Sendable in $0.repoAdd(name: "example-specs", url: "https://git.example.test/specs.git") },
                ["repo", "add", "example-specs", "https://git.example.test/specs.git"]
            ),
            (
                { @Sendable in $0.repoAdd(name: "example-specs", url: "https://git.example.test/specs.git", branch: "main", progress: true)
                },
                ["repo", "add", "example-specs", "https://git.example.test/specs.git", "main", "--progress"]
            ),
            (
                { @Sendable in $0.repoAddCDN(name: "example-cdn", url: "https://cdn.example.test/") },
                ["repo", "add-cdn", "example-cdn", "https://cdn.example.test/"]
            ),
            ({ @Sendable in $0.repoUpdate() }, ["repo", "update"]),
            ({ @Sendable in $0.repoUpdate("example-specs") }, ["repo", "update", "example-specs"]),
            ({ @Sendable in $0.repoRemove("example-specs") }, ["repo", "remove", "example-specs"]),
            ({ @Sendable in $0.repoLint() }, ["repo", "lint"]),
            ({ @Sendable in $0.repoLint("example-specs", onlyErrors: true) }, ["repo", "lint", "example-specs", "--only-errors"]),
            ({ @Sendable in $0.repoPush("example-specs") }, ["repo", "push", "example-specs"]),
            (
                { @Sendable in $0.repoPush("example-specs", path: "ExampleKit.podspec") },
                ["repo", "push", "example-specs", "ExampleKit.podspec"]
            ),
            ({ @Sendable in $0.specLint() }, ["spec", "lint"]),
            (
                { @Sendable in $0.specLint(["ExampleKit.podspec", "Specs"], options: PodLintOptions(quick: true)) },
                ["spec", "lint", "ExampleKit.podspec", "Specs", "--quick"]
            ),
            ({ @Sendable in $0.libLint() }, ["lib", "lint"]),
            (
                {
                    @Sendable in
                    $0.libLint(
                        ["ExampleKit.podspec"],
                        options: PodLintOptions(allowWarnings: true),
                        includePodspecs: "Vendor/**/*.podspec",
                        externalPodspecs: "External/*.podspec"
                    )
                },
                [
                    "lib", "lint", "ExampleKit.podspec", "--allow-warnings", "--include-podspecs=Vendor/**/*.podspec",
                    "--external-podspecs=External/*.podspec",
                ]
            ),
            ({ @Sendable in $0.specCat("ExampleKit") }, ["spec", "cat", "ExampleKit"]),
            (
                { @Sendable in $0.specCat("^Example", regex: true, version: "1.2.0") },
                ["spec", "cat", "^Example", "--regex", "--version=1.2.0"]
            ),
            ({ @Sendable in $0.specWhich("ExampleKit") }, ["spec", "which", "ExampleKit"]),
            (
                { @Sendable in $0.specWhich("^Example", regex: true, showAll: true, version: "2.0.0") },
                ["spec", "which", "^Example", "--regex", "--show-all", "--version=2.0.0"]
            ),
            ({ @Sendable in $0.specCreate("ExampleKit") }, ["spec", "create", "ExampleKit"]),
            (
                { @Sendable in $0.specCreate("ExampleKit", url: "https://github.com/example/ExampleKit") },
                ["spec", "create", "ExampleKit", "https://github.com/example/ExampleKit"]
            ),
            ({ @Sendable in $0.trunkPush() }, ["trunk", "push"]),
            (
                {
                    @Sendable in
                    $0.trunkPush(
                        "ExampleKit.podspec",
                        allowWarnings: true,
                        useLibraries: true,
                        useModularHeaders: true,
                        swiftVersion: "6.0",
                        skipImportValidation: true,
                        skipTests: true,
                        synchronous: true
                    )
                },
                [
                    "trunk", "push", "ExampleKit.podspec", "--allow-warnings", "--use-libraries", "--use-modular-headers",
                    "--swift-version=6.0",
                    "--skip-import-validation", "--skip-tests", "--synchronous",
                ]
            ),
            ({ @Sendable in $0.trunkInfo("ExampleKit") }, ["trunk", "info", "ExampleKit"]),
            ({ @Sendable in $0.trunkDeprecate("ExampleKit") }, ["trunk", "deprecate", "ExampleKit"]),
            (
                { @Sendable in $0.trunkDeprecate("ExampleKit", inFavorOf: "NewKit") },
                ["trunk", "deprecate", "ExampleKit", "--in-favor-of=NewKit"]
            ),
            ({ @Sendable in $0.cacheList() }, ["cache", "list"]),
            ({ @Sendable in $0.cacheList("ExampleKit", short: true) }, ["cache", "list", "ExampleKit", "--short"]),
            ({ @Sendable in $0.cacheClean(all: true) }, ["cache", "clean", "--all"]),
            ({ @Sendable in $0.cacheClean("ExampleKit") }, ["cache", "clean", "ExampleKit"]),
            ({ @Sendable in $0.ipcSpec("ExampleKit.podspec") }, ["ipc", "spec", "ExampleKit.podspec"]),
            ({ @Sendable in $0.ipcPodfile("Podfile") }, ["ipc", "podfile", "Podfile"]),
            ({ @Sendable in $0.ipcPodfileJSON("Podfile") }, ["ipc", "podfile-json", "Podfile"]),
            ({ @Sendable in $0.ipcList() }, ["ipc", "list"]),
            ({ @Sendable in $0.ipcUpdateSearchIndex() }, ["ipc", "update-search-index"]),
            ({ @Sendable in $0.pluginsList() }, ["plugins", "list"]),
            ({ @Sendable in $0.pluginsInstalled() }, ["plugins", "installed"]),
            ({ @Sendable in $0.pluginsSearch("lint") }, ["plugins", "search", "lint"]),
            ({ @Sendable in $0.pluginsSearch("lint", full: true) }, ["plugins", "search", "lint", "--full"]),
        ] as [(@Sendable (Pod) -> Pod, [String])]
    )
    func operations(build: @Sendable (Pod) -> Pod, expected: [String]) {
        #expect(build(Self.pod()).command().arguments == expected)
    }

    @Test("Every lint option renders its flag; list options are comma-separated")
    func lintOptions() {
        #expect(PodLintOptions().arguments.isEmpty)
        let options = PodLintOptions(
            quick: true,
            allowWarnings: true,
            subspec: "Core",
            subspecs: false,
            clean: false,
            failFast: true,
            useLibraries: true,
            useModularHeaders: true,
            useStaticFrameworks: true,
            sources: ["https://cdn.example.test/", "example-specs"],
            platforms: [.iOS, .macOS],
            private: true,
            swiftVersion: "6.0",
            skipImportValidation: true,
            skipTests: true,
            testSpecs: ["UnitTests", "UITests"],
            analyze: true,
            configuration: "Debug",
            validationDir: "build/validation dir"
        )
        #expect(
            options.arguments == [
                "--quick", "--allow-warnings", "--subspec=Core", "--no-subspecs", "--no-clean", "--fail-fast", "--use-libraries",
                "--use-modular-headers", "--use-static-frameworks", "--sources=https://cdn.example.test/,example-specs",
                "--platforms=ios,macos", "--private", "--swift-version=6.0", "--skip-import-validation", "--skip-tests",
                "--test-specs=UnitTests,UITests", "--analyze", "--configuration=Debug", "--validation-dir=build/validation dir",
            ])
    }

    @Test("Every repo push option renders its flag")
    func repoPushOptions() {
        #expect(PodRepoPushOptions().arguments.isEmpty)
        let options = PodRepoPushOptions(
            allowWarnings: true,
            useLibraries: true,
            useModularHeaders: true,
            sources: ["example-specs", "trunk"],
            localOnly: true,
            lint: false,
            private: false,
            skipImportValidation: true,
            skipTests: true,
            commitMessage: "Add ExampleKit 1.0.0",
            useJSON: true,
            swiftVersion: "5.10",
            overwrite: false,
            updateSources: true,
            validationDir: "build/validation"
        )
        #expect(
            options.arguments == [
                "--allow-warnings", "--use-libraries", "--use-modular-headers", "--sources=example-specs,trunk", "--local-only",
                "--no-lint",
                "--no-private", "--skip-import-validation", "--skip-tests", "--commit-message=Add ExampleKit 1.0.0", "--use-json",
                "--swift-version=5.10", "--no-overwrite", "--update-sources", "--validation-dir=build/validation",
            ])
        #expect(
            Self.pod().repoPush("example-specs", options: PodRepoPushOptions(localOnly: true)).verbose().command().arguments == [
                "repo", "push", "example-specs", "--local-only", "--verbose",
            ])
    }
}
