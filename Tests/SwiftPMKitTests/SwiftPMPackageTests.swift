import SwiftyShell
import Testing

@testable import SwiftPMKit

@Suite("SwiftPM package subcommands")
struct SwiftPMPackageTests {
    @Test(
        "Inspection subcommands emit their full argv",
        arguments: [
            ({ @Sendable in $0.describePackage() }, ["package", "describe"]),
            ({ @Sendable in $0.describePackage(type: .json) }, ["package", "describe", "--type", "json"]),
            ({ @Sendable in $0.dumpPackage() }, ["package", "dump-package"]),
            ({ @Sendable in $0.showDependencies() }, ["package", "show-dependencies"]),
            (
                { @Sendable in $0.showDependencies(format: .flatList, outputPath: "deps graph.txt") },
                [
                    "package", "show-dependencies", "--format", "flatlist", "--output-path", "deps graph.txt",
                ]
            ),
            ({ @Sendable in $0.showExecutables() }, ["package", "show-executables"]),
            ({ @Sendable in $0.showExecutables(format: .json) }, ["package", "show-executables", "--format", "json"]),
            ({ @Sendable in $0.showTraits() }, ["package", "show-traits"]),
            (
                { @Sendable in $0.showTraits(packageID: "example-package", format: .json) },
                [
                    "package", "show-traits", "--package-id", "example-package", "--format", "json",
                ]
            ),
            ({ @Sendable in $0.dumpSymbolGraph() }, ["package", "dump-symbol-graph"]),
            (
                { @Sendable in
                    $0.dumpSymbolGraph(
                        prettyPrint: true, skipSynthesizedMembers: true, minimumAccessLevel: .package, skipInheritedDocs: true,
                        includeSPISymbols: true, emitExtensionBlockSymbols: true)
                },
                [
                    "package", "dump-symbol-graph", "--pretty-print", "--skip-synthesized-members", "--minimum-access-level", "package",
                    "--skip-inherited-docs", "--include-spi-symbols", "--emit-extension-block-symbols",
                ]
            ),
            (
                { @Sendable in $0.dumpSymbolGraph(emitExtensionBlockSymbols: false) },
                [
                    "package", "dump-symbol-graph", "--omit-extension-block-symbols",
                ]
            ),
            ({ @Sendable in $0.diagnoseAPIBreakingChanges("1.0.0") }, ["package", "diagnose-api-breaking-changes", "1.0.0"]),
            (
                { @Sendable in
                    $0.diagnoseAPIBreakingChanges(
                        "origin/main", breakageAllowlistPath: "allow list.txt", products: ["ExampleKit", "ExampleCLI"],
                        targets: ["ExampleCore"], baselineDir: "baselines", regenerateBaseline: true)
                },
                [
                    "package", "diagnose-api-breaking-changes", "--breakage-allowlist-path", "allow list.txt", "origin/main",
                    "--products", "ExampleKit", "--products", "ExampleCLI", "--targets", "ExampleCore", "--baseline-dir", "baselines",
                    "--regenerate-baseline",
                ]
            ),
            (
                { @Sendable in $0.diagnoseAPIBreakingChanges("main", targets: ["ExampleCore"]) },
                ["package", "diagnose-api-breaking-changes", "main", "--targets", "ExampleCore"]
            ),
            ({ @Sendable in $0.generateSBOM(SwiftPMSBOM(specs: [.spdx])) }, ["package", "generate-sbom", "--sbom-spec", "spdx"]),
            (
                { @Sendable in $0.generateSBOM(SwiftPMSBOM(specs: [.cyclonedx], filter: .all), product: "ExampleCLI") },
                [
                    "package", "generate-sbom", "--product", "ExampleCLI", "--sbom-spec", "cyclonedx", "--sbom-filter", "all",
                ]
            ),
            ({ @Sendable in $0.computeChecksum("Example.xcframework.zip") }, ["package", "compute-checksum", "Example.xcframework.zip"]),
            ({ @Sendable in $0.archiveSource() }, ["package", "archive-source"]),
            (
                { @Sendable in $0.archiveSource(output: "out dir/source.zip") },
                ["package", "archive-source", "--output", "out dir/source.zip"]
            ),
            ({ @Sendable in $0.completionTool(.generateZshScript) }, ["package", "completion-tool", "generate-zsh-script"]),
            ({ @Sendable in $0.listPlugins() }, ["package", "plugin", "--list"]),
            ({ @Sendable in $0.listPlugins(package: "example-plugins") }, ["package", "plugin", "--list", "--package", "example-plugins"]),
            ({ @Sendable in $0.plugin("generate-documentation") }, ["package", "plugin", "generate-documentation"]),
            (
                { @Sendable in
                    $0.plugin(
                        "generate-documentation", arguments: ["--target", "ExampleKit", "--output-path", "docs dir"],
                        allowWritingToPackageDirectory: true, allowWritingToDirectory: ["docs dir", "-dash"],
                        allowNetworkConnections: .local(ports: [8080, 8081]), package: "swift-docc-plugin")
                },
                [
                    "package", "plugin", "--allow-writing-to-package-directory", "--allow-writing-to-directory", "docs dir",
                    "--allow-writing-to-directory", "-dash", "--allow-network-connections", "local:8080,8081", "--package",
                    "swift-docc-plugin", "generate-documentation", "--target", "ExampleKit", "--output-path", "docs dir",
                ]
            ),
        ] as [(@Sendable (SwiftPM) -> SwiftPM, [String])]
    )
    func inspection(build: @Sendable (SwiftPM) -> SwiftPM, expected: [String]) {
        #expect(build(SwiftPMTests.swift()).command().arguments == expected)
    }

    @Test(
        "Dependency, cache, and manifest subcommands emit their full argv",
        arguments: [
            ({ @Sendable in $0.resolve() }, ["package", "resolve"]),
            (
                { @Sendable in $0.resolve("example-package", pin: .version("1.2.3")) },
                [
                    "package", "resolve", "--version", "1.2.3", "example-package",
                ]
            ),
            (
                { @Sendable in $0.resolve("example-package", pin: .branch("main")) },
                ["package", "resolve", "--branch", "main", "example-package"]
            ),
            (
                { @Sendable in $0.resolve("example-package", pin: .revision("abc123")) },
                ["package", "resolve", "--revision", "abc123", "example-package"]
            ),
            ({ @Sendable in $0.resolve("example-package") }, ["package", "resolve", "example-package"]),
            ({ @Sendable in $0.update() }, ["package", "update"]),
            (
                { @Sendable in $0.update(["example-package", "other-package"], dryRun: true) },
                [
                    "package", "update", "--dry-run", "example-package", "other-package",
                ]
            ),
            ({ @Sendable in $0.edit("example-package") }, ["package", "edit", "example-package"]),
            (
                { @Sendable in $0.edit("example-package", revision: "abc123", branch: "fix", path: "../example package") },
                [
                    "package", "edit", "--revision", "abc123", "--branch", "fix", "--path", "../example package", "example-package",
                ]
            ),
            ({ @Sendable in $0.unedit("example-package") }, ["package", "unedit", "example-package"]),
            ({ @Sendable in $0.unedit("example-package", force: true) }, ["package", "unedit", "--force", "example-package"]),
            (
                { @Sendable in $0.setMirror(original: "https://example.test/a.git", mirror: "https://mirror.example.test/a.git") },
                [
                    "package", "config", "set-mirror", "--original", "https://example.test/a.git", "--mirror",
                    "https://mirror.example.test/a.git",
                ]
            ),
            (
                { @Sendable in $0.unsetMirror(original: "https://example.test/a.git") },
                [
                    "package", "config", "unset-mirror", "--original", "https://example.test/a.git",
                ]
            ),
            (
                { @Sendable in $0.unsetMirror(mirror: "https://mirror.example.test/a.git") },
                [
                    "package", "config", "unset-mirror", "--mirror", "https://mirror.example.test/a.git",
                ]
            ),
            (
                { @Sendable in $0.getMirror(original: "https://example.test/a.git") },
                [
                    "package", "config", "get-mirror", "--original", "https://example.test/a.git",
                ]
            ),
            ({ @Sendable in $0.clean() }, ["package", "clean"]),
            ({ @Sendable in $0.reset() }, ["package", "reset"]),
            ({ @Sendable in $0.purgeCache() }, ["package", "purge-cache"]),
            ({ @Sendable in $0.initPackage() }, ["package", "init"]),
            (
                { @Sendable in $0.initPackage(type: .buildToolPlugin, name: "Example Plugin", xctest: false, swiftTesting: true) },
                [
                    "package", "init", "--type", "build-tool-plugin", "--disable-xctest", "--enable-swift-testing", "--name",
                    "Example Plugin",
                ]
            ),
            (
                { @Sendable in $0.addDependency("../ExampleKit", type: .path) },
                ["package", "add-dependency", "../ExampleKit", "--type", "path"]
            ),
            (
                { @Sendable in $0.addDependency("https://example.test/kit.git", requirement: .exact("1.0.0")) },
                [
                    "package", "add-dependency", "https://example.test/kit.git", "--exact", "1.0.0",
                ]
            ),
            (
                { @Sendable in $0.addDependency("https://example.test/kit.git", requirement: .revision("abc123")) },
                [
                    "package", "add-dependency", "https://example.test/kit.git", "--revision", "abc123",
                ]
            ),
            (
                { @Sendable in $0.addDependency("https://example.test/kit.git", requirement: .branch("main"), type: .url) },
                [
                    "package", "add-dependency", "https://example.test/kit.git", "--branch", "main", "--type", "url",
                ]
            ),
            (
                { @Sendable in $0.addDependency("https://example.test/kit.git", requirement: .from("1.0.0")) },
                [
                    "package", "add-dependency", "https://example.test/kit.git", "--from", "1.0.0",
                ]
            ),
            (
                { @Sendable in $0.addDependency("https://example.test/kit.git", requirement: .from("1.0.0", to: "1.5.0")) },
                [
                    "package", "add-dependency", "https://example.test/kit.git", "--from", "1.0.0", "--to", "1.5.0",
                ]
            ),
            (
                { @Sendable in $0.addDependency("example.kit", requirement: .upToNextMinorFrom("0.3.0"), type: .registry) },
                [
                    "package", "add-dependency", "example.kit", "--up-to-next-minor-from", "0.3.0", "--type", "registry",
                ]
            ),
            (
                { @Sendable in $0.addDependency("example.kit", requirement: .upToNextMinorFrom("0.3.0", to: "0.3.5")) },
                [
                    "package", "add-dependency", "example.kit", "--up-to-next-minor-from", "0.3.0", "--to", "0.3.5",
                ]
            ),
            ({ @Sendable in $0.addProduct("ExampleKit") }, ["package", "add-product", "ExampleKit"]),
            (
                { @Sendable in $0.addProduct("ExampleKit", type: .staticLibrary, targets: ["ExampleCore", "ExampleUI"]) },
                [
                    "package", "add-product", "ExampleKit", "--type", "static-library", "--targets", "ExampleCore", "--targets",
                    "ExampleUI",
                ]
            ),
            ({ @Sendable in $0.addTarget("ExampleCore") }, ["package", "add-target", "ExampleCore"]),
            (
                { @Sendable in
                    $0.addTarget("ExampleCoreTests", type: .test, dependencies: ["ExampleCore"], testingLibrary: .noTestingLibrary)
                },
                [
                    "package", "add-target", "ExampleCoreTests", "--type", "test", "--dependencies", "ExampleCore", "--testing-library",
                    "none",
                ]
            ),
            (
                { @Sendable in
                    $0.addTarget(
                        "ExampleBinary", url: "https://example.test/binary.zip", path: "Binaries/Example.xcframework", checksum: "abc123")
                },
                [
                    "package", "add-target", "ExampleBinary", "--url", "https://example.test/binary.zip", "--path",
                    "Binaries/Example.xcframework", "--checksum", "abc123",
                ]
            ),
            (
                { @Sendable in $0.addTargetDependency("ExampleCore", targetName: "ExampleCLI") },
                [
                    "package", "add-target-dependency", "ExampleCore", "ExampleCLI",
                ]
            ),
            (
                { @Sendable in $0.addTargetDependency("ArgumentParser", targetName: "ExampleCLI", package: "swift-argument-parser") },
                [
                    "package", "add-target-dependency", "ArgumentParser", "ExampleCLI", "--package", "swift-argument-parser",
                ]
            ),
            (
                { @Sendable in $0.addTargetPlugin("ExampleLint", targetName: "ExampleCore", package: "example-plugins") },
                [
                    "package", "add-target-plugin", "ExampleLint", "ExampleCore", "--package", "example-plugins",
                ]
            ),
            (
                { @Sendable in
                    $0.addSetting(
                        target: "ExampleCore",
                        swift: [
                            .languageMode("6"), .upcomingFeature("ExistentialAny"), .experimentalFeature("Lifetimes"), .strictMemorySafety,
                            SwiftPMSwiftSetting("upcomingFeature=InferIsolatedConformances"),
                        ])
                },
                [
                    "package", "add-setting", "--target", "ExampleCore", "--swift", "languageMode=6", "--swift",
                    "upcomingFeature=ExistentialAny", "--swift", "experimentalFeature=Lifetimes", "--swift", "StrictMemorySafety",
                    "--swift", "upcomingFeature=InferIsolatedConformances",
                ]
            ),
            ({ @Sendable in $0.migrate(toFeature: ["ExistentialAny"]) }, ["package", "migrate", "--to-feature", "ExistentialAny"]),
            (
                { @Sendable in
                    $0.migrate(toFeature: ["ExistentialAny", "InferIsolatedConformances"], target: ["ExampleCore", "ExampleUI"])
                },
                [
                    "package", "migrate", "--target", "ExampleCore,ExampleUI", "--to-feature", "ExistentialAny,InferIsolatedConformances",
                ]
            ),
            ({ @Sendable in $0.toolsVersion() }, ["package", "tools-version"]),
            ({ @Sendable in $0.toolsVersion(set: .current) }, ["package", "tools-version", "--set-current"]),
            ({ @Sendable in $0.toolsVersion(set: .version("6.2")) }, ["package", "tools-version", "--set", "6.2"]),
        ] as [(@Sendable (SwiftPM) -> SwiftPM, [String])]
    )
    func mutating(build: @Sendable (SwiftPM) -> SwiftPM, expected: [String]) {
        #expect(build(SwiftPMTests.swift()).command().arguments == expected)
    }

    @Test("Plugin network permissions render the forms swift package plugin parses")
    func networkPermissions() {
        #expect(SwiftPMNetworkPermission.local().rawValue == "local")
        #expect(SwiftPMNetworkPermission.local(ports: [8080]).rawValue == "local:8080")
        #expect(SwiftPMNetworkPermission.all().rawValue == "all")
        #expect(SwiftPMNetworkPermission.all(ports: [80, 443]).rawValue == "all:80,443")
        #expect(SwiftPMNetworkPermission.docker.rawValue == "docker")
        #expect(SwiftPMNetworkPermission.unixDomainSocket.rawValue == "unixDomainSocket")
        #expect(SwiftPMNetworkPermission("none").rawValue == "none")
    }
}

@Suite("SwiftPMOption")
struct SwiftPMOptionTests {
    @Test(
        "Every factory renders its full arguments",
        arguments: [
            (SwiftPMOption.cachePath("cache dir"), ["--cache-path", "cache dir"]),
            (.configPath("config"), ["--config-path", "config"]),
            (.securityPath("security"), ["--security-path", "security"]),
            (.swiftSDKsPath("sdks"), ["--swift-sdks-path", "sdks"]),
            (.toolset("toolset.json"), ["--toolset", "toolset.json"]),
            (.pkgConfigPath("pc"), ["--pkg-config-path", "pc"]),
            (.dependencyCache(true), ["--enable-dependency-cache"]),
            (.dependencyCache(false), ["--disable-dependency-cache"]),
            (.buildManifestCaching(false), ["--disable-build-manifest-caching"]),
            (.manifestCache(.local), ["--manifest-cache", "local"]),
            (.verbose, ["--verbose"]),
            (.veryVerbose, ["--very-verbose"]),
            (.quiet, ["--quiet"]),
            (.colorDiagnostics(true), ["--color-diagnostics"]),
            (.colorDiagnostics(false), ["--no-color-diagnostics"]),
            (.disableSandbox, ["--disable-sandbox"]),
            (.forceNetrc, ["--netrc"]),
            (.netrc(false), ["--disable-netrc"]),
            (.netrcFile(".netrc"), ["--netrc-file", ".netrc"]),
            (.keychain(false), ["--disable-keychain"]),
            (.resolverFingerprintChecking(.warn), ["--resolver-fingerprint-checking", "warn"]),
            (.resolverSigningEntityChecking(.strict), ["--resolver-signing-entity-checking", "strict"]),
            (.signatureValidation(true), ["--enable-signature-validation"]),
            (.prefetching(false), ["--disable-prefetching"]),
            (.forceResolvedVersions, ["--force-resolved-versions"]),
            (.skipUpdate, ["--skip-update"]),
            (.disableSCMToRegistryTransformation, ["--disable-scm-to-registry-transformation"]),
            (.useRegistryIdentityForSCM, ["--use-registry-identity-for-scm"]),
            (.replaceSCMWithRegistry, ["--replace-scm-with-registry"]),
            (.defaultRegistryURL("https://registry.example.test"), ["--default-registry-url", "https://registry.example.test"]),
            (.xcc("-DEXAMPLE"), ["-Xcc", "-DEXAMPLE"]),
            (.xswiftc("-warnings-as-errors"), ["-Xswiftc", "-warnings-as-errors"]),
            (.xlinker("-dead_strip"), ["-Xlinker", "-dead_strip"]),
            (.xcxx("-std=c++20"), ["-Xcxx", "-std=c++20"]),
            (.triple("arm64-apple-macosx"), ["--triple", "arm64-apple-macosx"]),
            (.sdk("/sdk path"), ["--sdk", "/sdk path"]),
            (.toolchain("/toolchain"), ["--toolchain", "/toolchain"]),
            (.swiftSDK("x86_64-swift-linux-musl"), ["--swift-sdk", "x86_64-swift-linux-musl"]),
            (.sanitize(.thread), ["--sanitize", "thread"]),
            (.autoIndexStore, ["--auto-index-store"]),
            (.enableIndexStore, ["--enable-index-store"]),
            (.disableIndexStore, ["--disable-index-store"]),
            (.enableParseableModuleInterfaces, ["--enable-parseable-module-interfaces"]),
            (.jobs(4), ["--jobs", "4"]),
            (.explicitTargetDependencyImportCheck(.error), ["--explicit-target-dependency-import-check", "error"]),
            (.buildSystem(.swiftbuild), ["--build-system", "swiftbuild"]),
            (.buildSystem(SwiftPMBuildSystem("native")), ["--build-system", "native"]),
            (.debugInfoFormat(.codeview), ["-debug-info-format", "codeview"]),
            (.deadStrip(false), ["--disable-dead-strip"]),
            (.disableLocalRpath, ["--disable-local-rpath"]),
            (.traits(["defaults", "Logging"]), ["--traits", "defaults,Logging"]),
            (.enableAllTraits, ["--enable-all-traits"]),
            (.disableDefaultTraits, ["--disable-default-traits"]),
            (SwiftPMOption("--experimental-prune-unused-dependencies"), ["--experimental-prune-unused-dependencies"]),
            (SwiftPMOption("--arch", "arm64"), ["--arch", "arm64"]),
        ] as [(SwiftPMOption, [String])]
    )
    func factories(option: SwiftPMOption, expected: [String]) {
        #expect(option.arguments == expected)
        #expect(SwiftPMTests.swift().option(option).build().command().arguments == ["build"] + expected)
    }
}
