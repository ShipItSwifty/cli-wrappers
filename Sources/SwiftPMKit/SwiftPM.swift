import Foundation
import SwiftyShell
internal import WrapperSupport

/// Typed `swift` package workflows: `swift build`, `swift test`, `swift run`, the
/// `swift package` subcommands, and `swift format`.
///
/// A standalone family rather than an extension of SwiftyShell's `Swift` type: enabling that
/// trait adds a public type named `Swift` to every module that imports SwiftyShell, shadowing the
/// standard library's module name (`Swift.Duration` stops resolving).
///
/// The global options (``packagePath(_:)``, ``scratchPath(_:)``, ``configuration(_:)``, and the
/// ``SwiftPMOption`` list from ``option(_:)``) stay configured when another operation is
/// selected, in either call order. They render for `swift build`, `swift test`, `swift run`, and
/// every `swift package` subcommand (between `package` and the subcommand), and not for
/// `swift format`, ``version()``, or ``custom(_:)``.
///
/// Every option value is attached to its option as one `--name=value` argument
/// (`--product=<product>`, `--filter=<pattern>`, `--package-path=<path>`): `swift` reads a
/// separate value that starts with a dash as the next option and rejects the command. The one
/// exception is ``test(parallel:maximumRepetitions:repeatUntil:eventStreamOutputPath:eventStreamVersion:xunitOutput:attachmentsPath:codeCoverage:testableImports:xctest:swiftTesting:skipBuild:filter:skip:)``'s
/// `xunitOutput`, which renders as `--xunit-output <path>` because `swift test` only recognizes
/// that form when it forwards its command line to Swift Testing. The `-X…`
/// options (``SwiftPMOption/xswiftc(_:)`` and its siblings) keep their value as the next argument,
/// which the tool always reads as a value. The paths of ``computeChecksum(_:)``,
/// ``formatLint(paths:configuration:recursive:parallel:ignoreUnparsableFiles:followSymlinks:colorDiagnostics:strict:)``,
/// and ``format(paths:inPlace:configuration:recursive:parallel:ignoreUnparsableFiles:followSymlinks:colorDiagnostics:)``
/// render last, after a `--`, so a path that starts with a dash stays a path.
///
/// ```swift
/// let output = try await SwiftPM(context: shell)
///     .packagePath(".")
///     .options([.forceResolvedVersions, .xswiftc("-warnings-as-errors")])
///     .test(parallel: .enabled(), eventStreamOutputPath: "events.jsonl", xunitOutput: "xunit.xml")
///     .run()
/// ```
public struct SwiftPM: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?
    private var packagePathValue: String?
    private var scratchPathValue: String?
    private var configurationValue: SwiftPMConfiguration?
    private var globalOptions: [SwiftPMOption] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `swift` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "swift") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `swift` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `swift` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Global options

    /// `--package-path <path>`: the package directory (the tool defaults to the working directory);
    /// `nil` removes it. A global option: see ``SwiftPM`` for the operations it reaches.
    public func packagePath(_ path: String?) -> Self {
        modified(self) { $0.packagePathValue = path }
    }

    /// `--scratch-path <path>`: the build directory (the tool defaults to `.build`); `nil` removes
    /// it. A global option: see ``SwiftPM`` for the operations it reaches.
    public func scratchPath(_ path: String?) -> Self {
        modified(self) { $0.scratchPathValue = path }
    }

    /// `--configuration <configuration>`: the build configuration (the tool defaults to
    /// ``SwiftPMConfiguration/debug``); `nil` removes it. A global option: see ``SwiftPM`` for the
    /// operations it reaches.
    public func configuration(_ configuration: SwiftPMConfiguration?) -> Self {
        modified(self) { $0.configurationValue = configuration }
    }

    /// Appends a global option, rendered after ``packagePath(_:)``, ``scratchPath(_:)``, and
    /// ``configuration(_:)``. Options render in the order they were added; one added twice renders
    /// twice, as the repeatable `-Xswiftc`, `--toolset`, and `--sanitize` need.
    public func option(_ value: SwiftPMOption) -> Self {
        modified(self) { $0.globalOptions.append(value) }
    }

    /// Appends several global options, in order.
    public func options(_ values: [SwiftPMOption]) -> Self {
        modified(self) { $0.globalOptions += values }
    }

    // MARK: - swift build

    /// `swift build …`: builds the package.
    ///
    /// - Parameters:
    ///   - subset: What to build: one product, one target, or every target including the tests;
    ///     `nil` keeps the tool's default, every target but the tests.
    ///   - codeCoverage: Build with code coverage instrumentation (`--enable-code-coverage`) or
    ///     without (`--disable-code-coverage`); `nil` keeps the tool's default, disabled.
    ///   - staticSwiftStdlib: Link the Swift standard library statically (`--static-swift-stdlib`)
    ///     or not (`--no-static-swift-stdlib`); `nil` keeps the tool's default, dynamic.
    ///   - printManifestJobGraph: Write the build manifest's command graph as a Graphviz file
    ///     (`--print-manifest-job-graph`).
    ///   - printPIFManifestGraph: Write the PIF sent to Swift Build as a Graphviz file
    ///     (`--print-pif-manifest-graph`).
    ///   - sbom: Also generate a Software Bill of Materials (`--sbom-spec` and related options).
    public func build(
        subset: SwiftPMBuildSubset? = nil,
        codeCoverage: Bool? = nil,
        staticSwiftStdlib: Bool? = nil,
        printManifestJobGraph: Bool = false,
        printPIFManifestGraph: Bool = false,
        sbom: SwiftPMSBOM? = nil
    ) -> Self {
        var args = ArgumentList()
        args.append(contentsOf: subset?.arguments ?? [])
        args.enableDisable("code-coverage", codeCoverage)
        args.toggle("static-swift-stdlib", staticSwiftStdlib)
        args.flag("--print-manifest-job-graph", printManifestJobGraph)
        args.flag("--print-pif-manifest-graph", printPIFManifestGraph)
        args.append(contentsOf: sbom?.arguments ?? [])
        return select(.build(args.arguments))
    }

    /// `swift build --show-bin-path`: prints the directory built products go to, without building.
    public func binPath() -> Self {
        select(.build(["--show-bin-path"]))
    }

    // MARK: - swift test

    /// **Mutating**: `swift test …`: builds and runs the package tests.
    ///
    /// SwiftPM writes XCTest results to `--xunit-output` only when tests run with `--parallel`, so
    /// pass `parallel: .enabled()` together with `xunitOutput`.
    ///
    /// - Parameters:
    ///   - parallel: Run XCTest cases in parallel worker processes (`--parallel`, with
    ///     `--num-workers` when it names a count) or not (`--no-parallel`); `nil` keeps the tool's
    ///     default, which is not parallel. Swift Testing schedules its own tests.
    ///   - maximumRepetitions: Repeat each Swift Testing test up to this many times
    ///     (`--maximum-repetitions`).
    ///   - repeatUntil: Stop repeating a Swift Testing test once it passes or fails
    ///     (`--repeat-until`).
    ///   - eventStreamOutputPath: Write the newline-delimited JSON event stream here
    ///     (`--event-stream-output-path`).
    ///   - eventStreamVersion: The schema version of the event stream, such as `"0"` or `"6.3"`
    ///     (`--event-stream-version`, which `swift test --help` hides and lists only under
    ///     `--help-hidden`); `nil` keeps the tool's default.
    ///   - xunitOutput: Write the XCTest JUnit report here. Unlike every other option value, it
    ///     renders as two arguments, `--xunit-output` and the path: `swift test` forwards its own
    ///     command line to Swift Testing and removes only that two-argument form, then points Swift
    ///     Testing at a sibling `<name>-swift-testing.<ext>` file. A joined `--xunit-output=<path>`
    ///     would stay in the forwarded line, so Swift Testing would write to the same path and
    ///     overwrite the XCTest report. With both libraries enabled, Swift Testing's report is the
    ///     sibling file. A path that starts with a dash gets a `./` prefix, because `swift` reads a
    ///     separate value that starts with a dash as the next option.
    ///   - attachmentsPath: Write Swift Testing attachments here (`--attachments-path`); the
    ///     directory must exist.
    ///   - codeCoverage: Collect code coverage (`--enable-code-coverage`) or not
    ///     (`--disable-code-coverage`); `nil` keeps the tool's default, disabled.
    ///   - testableImports: Build test modules with `@testable` imports
    ///     (`--enable-testable-imports`) or without (`--disable-testable-imports`); `nil` keeps the
    ///     tool's default, enabled.
    ///   - xctest: Include XCTest support (`--enable-xctest`) or not (`--disable-xctest`); `nil`
    ///     keeps the tool's default.
    ///   - swiftTesting: Include Swift Testing support (`--enable-swift-testing`) or not
    ///     (`--disable-swift-testing`); `nil` keeps the tool's default.
    ///   - skipBuild: Run the tests without building them first (`--skip-build`).
    ///   - filter: Run only the tests matching these regular expressions, one `--filter` each.
    ///   - skip: Skip the tests matching these regular expressions, one `--skip` each.
    public func test(
        parallel: SwiftPMParallelism? = nil,
        maximumRepetitions: Int? = nil,
        repeatUntil: SwiftPMRepeatCondition? = nil,
        eventStreamOutputPath: String? = nil,
        eventStreamVersion: String? = nil,
        xunitOutput: String? = nil,
        attachmentsPath: String? = nil,
        codeCoverage: Bool? = nil,
        testableImports: Bool? = nil,
        xctest: Bool? = nil,
        swiftTesting: Bool? = nil,
        skipBuild: Bool = false,
        filter: [String] = [],
        skip: [String] = []
    ) -> Self {
        var args = ArgumentList()
        args.append(contentsOf: parallel?.arguments ?? [])
        args.attach("--maximum-repetitions", maximumRepetitions)
        args.attach("--repeat-until", repeatUntil?.rawValue)
        args.attach("--event-stream-output-path", eventStreamOutputPath)
        args.attach("--event-stream-version", eventStreamVersion)
        args.separate("--xunit-output", xunitOutput)
        args.attach("--attachments-path", attachmentsPath)
        args.enableDisable("code-coverage", codeCoverage)
        args.enableDisable("testable-imports", testableImports)
        args.enableDisable("xctest", xctest)
        args.enableDisable("swift-testing", swiftTesting)
        args.flag("--skip-build", skipBuild)
        args.attachEach("--filter", filter)
        args.attachEach("--skip", skip)
        return select(.test(args.arguments))
    }

    /// `swift test --show-codecov-path`: prints where coverage data is written, without running tests.
    public func codeCoveragePath() -> Self {
        select(.test(["--show-codecov-path"]))
    }

    /// `swift test list …`: builds the tests and lists them in specifier format, without running
    /// them.
    ///
    /// - Parameters:
    ///   - skipBuild: List the tests already built, without building (`--skip-build`).
    ///   - xctest: Include XCTest support (`--enable-xctest`) or not (`--disable-xctest`); `nil`
    ///     keeps the tool's default.
    ///   - swiftTesting: Include Swift Testing support (`--enable-swift-testing`) or not
    ///     (`--disable-swift-testing`); `nil` keeps the tool's default.
    public func listTests(skipBuild: Bool = false, xctest: Bool? = nil, swiftTesting: Bool? = nil) -> Self {
        var args = ArgumentList()
        args.flag("--skip-build", skipBuild)
        args.enableDisable("xctest", xctest)
        args.enableDisable("swift-testing", swiftTesting)
        return select(Operation(command: ["test", "list"], arguments: args.arguments))
    }

    // MARK: - swift run

    /// `swift run [--skip-build] [--build-tests] <executable> [<arguments>…]`: builds and runs an
    /// executable product, passing `arguments` to it. Runs package code. Named `runExecutable`
    /// because `run()` executes the command.
    ///
    /// ``trailingArguments(_:)`` render before `executable`, so they reach `swift run` rather than
    /// the executable.
    ///
    /// - Parameters:
    ///   - executable: The executable product to run.
    ///   - arguments: The arguments passed to the executable, verbatim.
    ///   - skipBuild: Run without building first (`--skip-build`).
    ///   - buildTests: Build the test targets too (`--build-tests`).
    public func runExecutable(
        _ executable: String,
        arguments: [String] = [],
        skipBuild: Bool = false,
        buildTests: Bool = false
    ) -> Self {
        var args = ArgumentList()
        args.flag("--skip-build", skipBuild)
        args.flag("--build-tests", buildTests)
        return select(Operation(command: ["run"], arguments: args.arguments, positionals: [executable] + arguments))
    }

    // MARK: - swift package: inspection

    /// `swift package describe [--type <type>]`: describes the package. Evaluates `Package.swift`,
    /// which runs repository code.
    ///
    /// - Parameter type: The output format (`--type`); `nil` keeps the tool's default, text.
    public func describePackage(type: SwiftPMDescribeType? = nil) -> Self {
        var args = ArgumentList(["describe"])
        args.attach("--type", type?.rawValue)
        return select(.package(args.arguments))
    }

    /// `swift package dump-package`: prints the evaluated manifest as JSON. Evaluates
    /// `Package.swift`, which runs repository code.
    public func dumpPackage() -> Self {
        select(.package(["dump-package"]))
    }

    /// `swift package show-dependencies [--format <format>] [--output-path <path>]`: prints the
    /// resolved dependency graph.
    ///
    /// - Parameters:
    ///   - format: The output format (`--format`); `nil` keeps the tool's default, text.
    ///   - outputPath: Write the graph to this file instead of standard output (`--output-path`).
    public func showDependencies(format: SwiftPMDependencyFormat? = nil, outputPath: String? = nil) -> Self {
        var args = ArgumentList(["show-dependencies"])
        args.attach("--format", format?.rawValue)
        args.attach("--output-path", outputPath)
        return select(.package(args.arguments))
    }

    /// `swift package show-executables [--format <format>]`: lists the package's executables.
    ///
    /// - Parameter format: The output format (`--format`); `nil` keeps the tool's default, a flat list.
    public func showExecutables(format: SwiftPMExecutablesFormat? = nil) -> Self {
        var args = ArgumentList(["show-executables"])
        args.attach("--format", format?.rawValue)
        return select(.package(args.arguments))
    }

    /// `swift package show-traits [--package-id <id>] [--format <format>]`: lists the package's
    /// traits.
    ///
    /// - Parameters:
    ///   - packageID: List the traits of this package from the transitive dependencies instead of
    ///     the root package (`--package-id`).
    ///   - format: The output format (`--format`); `nil` keeps the tool's default, text.
    public func showTraits(packageID: String? = nil, format: SwiftPMTraitsFormat? = nil) -> Self {
        var args = ArgumentList(["show-traits"])
        args.attach("--package-id", packageID)
        args.attach("--format", format?.rawValue)
        return select(.package(args.arguments))
    }

    /// `swift package dump-symbol-graph …`: builds the package and writes symbol graphs for its
    /// modules.
    ///
    /// - Parameters:
    ///   - prettyPrint: Pretty-print the JSON (`--pretty-print`).
    ///   - skipSynthesizedMembers: Leave out members inherited through classes or default
    ///     implementations (`--skip-synthesized-members`).
    ///   - minimumAccessLevel: Include symbols at this access level or above
    ///     (`--minimum-access-level`); `nil` keeps the tool's default, public.
    ///   - skipInheritedDocs: Leave out doc comments of inherited members (`--skip-inherited-docs`).
    ///   - includeSPISymbols: Include SPI symbols (`--include-spi-symbols`).
    ///   - emitExtensionBlockSymbols: Emit extension block symbols
    ///     (`--emit-extension-block-symbols`) or not (`--omit-extension-block-symbols`); `nil`
    ///     keeps the tool's default, omitted.
    public func dumpSymbolGraph(
        prettyPrint: Bool = false,
        skipSynthesizedMembers: Bool = false,
        minimumAccessLevel: SwiftPMAccessLevel? = nil,
        skipInheritedDocs: Bool = false,
        includeSPISymbols: Bool = false,
        emitExtensionBlockSymbols: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["dump-symbol-graph"])
        args.flag("--pretty-print", prettyPrint)
        args.flag("--skip-synthesized-members", skipSynthesizedMembers)
        args.attach("--minimum-access-level", minimumAccessLevel?.rawValue)
        args.flag("--skip-inherited-docs", skipInheritedDocs)
        args.flag("--include-spi-symbols", includeSPISymbols)
        if let emitExtensionBlockSymbols {
            args.append(emitExtensionBlockSymbols ? "--emit-extension-block-symbols" : "--omit-extension-block-symbols")
        }
        return select(.package(args.arguments))
    }

    /// `swift package diagnose-api-breaking-changes [--breakage-allowlist-path <path>] <treeish>
    /// [--products <product>…] [--targets <target>…] …`: builds the package and its baseline and
    /// reports API-breaking changes since `treeish`.
    ///
    /// `treeish` renders before `--products` and `--targets`, because each of them takes every
    /// value up to the next option.
    ///
    /// - Parameters:
    ///   - treeish: The baseline to compare to: a commit, branch, or tag.
    ///   - breakageAllowlistPath: A file of breakage messages to ignore, one per line
    ///     (`--breakage-allowlist-path`).
    ///   - products: Compare only these products, one `--products` each.
    ///   - targets: Compare only these targets, one `--targets` each.
    ///   - baselineDir: Keep the baseline API files here instead of a temporary directory
    ///     (`--baseline-dir`).
    ///   - regenerateBaseline: Regenerate the baseline even when one exists
    ///     (`--regenerate-baseline`).
    public func diagnoseAPIBreakingChanges(
        _ treeish: String,
        breakageAllowlistPath: String? = nil,
        products: [String] = [],
        targets: [String] = [],
        baselineDir: String? = nil,
        regenerateBaseline: Bool = false
    ) -> Self {
        var args = ArgumentList(["diagnose-api-breaking-changes"])
        args.attach("--breakage-allowlist-path", breakageAllowlistPath)
        args.append(treeish)
        args.attachEach("--products", products)
        args.attachEach("--targets", targets)
        args.attach("--baseline-dir", baselineDir)
        args.flag("--regenerate-baseline", regenerateBaseline)
        return select(.package(args.arguments))
    }

    /// `swift package generate-sbom [--product <product>] <SBOM options>`: builds the package
    /// graph and writes a Software Bill of Materials.
    ///
    /// - Parameters:
    ///   - sbom: The specifications and output options.
    ///   - product: Generate the SBOM for this product only (`--product`).
    public func generateSBOM(_ sbom: SwiftPMSBOM, product: String? = nil) -> Self {
        var args = ArgumentList(["generate-sbom"])
        args.attach("--product", product)
        args.append(contentsOf: sbom.arguments)
        return select(.package(args.arguments))
    }

    /// `swift package compute-checksum -- <path>`: prints the checksum of a binary artifact.
    public func computeChecksum(_ path: String) -> Self {
        select(Operation(command: ["package"], arguments: ["compute-checksum"], operands: [path]))
    }

    /// `swift package archive-source [--output <path>]`: writes a source archive of the package.
    ///
    /// - Parameter output: The archive to write (`--output`); the tool defaults to a zip named
    ///   after the package in the package directory.
    public func archiveSource(output: String? = nil) -> Self {
        var args = ArgumentList(["archive-source"])
        args.attach("--output", output)
        return select(.package(args.arguments))
    }

    /// `swift package completion-tool <mode>`: prints a shell completion script or a completion
    /// list.
    public func completionTool(_ mode: SwiftPMCompletionMode) -> Self {
        select(.package(["completion-tool", mode.rawValue]))
    }

    // MARK: - swift package: dependencies

    /// **Mutating**: `swift package resolve [--version <v> | --branch <b> | --revision <r>] [<package>]`:
    /// resolves the dependencies and writes `Package.resolved`, or pins one dependency.
    ///
    /// - Parameters:
    ///   - packageName: Resolve only this dependency.
    ///   - pin: The version, branch, or revision to pin `packageName` at; `nil` keeps its
    ///     requirement from the manifest. SwiftPM reads a pin only together with `packageName`.
    public func resolve(_ packageName: String? = nil, pin: SwiftPMPin? = nil) -> Self {
        var args = ArgumentList(["resolve"])
        args.append(contentsOf: pin?.arguments ?? [])
        if let packageName {
            args.append(packageName)
        }
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package update [--dry-run] [<packages>…]`: updates the dependencies
    /// and `Package.resolved`.
    ///
    /// - Parameters:
    ///   - packages: Update only these dependencies; every dependency when empty.
    ///   - dryRun: Print the dependencies that would be updated, changing nothing (`--dry-run`).
    public func update(_ packages: [String] = [], dryRun: Bool = false) -> Self {
        var args = ArgumentList(["update"])
        args.flag("--dry-run", dryRun)
        args.append(contentsOf: packages)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package edit [--revision <r>] [--branch <b>] [--path <path>] <identity>`:
    /// puts a dependency in editable mode.
    ///
    /// - Parameters:
    ///   - packageIdentity: The identity of the dependency to edit.
    ///   - revision: Check out this revision (`--revision`).
    ///   - branch: Create this branch (`--branch`).
    ///   - path: Create or use the checkout at this path (`--path`).
    public func edit(
        _ packageIdentity: String,
        revision: String? = nil,
        branch: String? = nil,
        path: String? = nil
    ) -> Self {
        var args = ArgumentList(["edit"])
        args.attach("--revision", revision)
        args.attach("--branch", branch)
        args.attach("--path", path)
        args.append(packageIdentity)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package unedit [--force] <identity>`: takes a dependency out of
    /// editable mode.
    ///
    /// - Parameters:
    ///   - packageIdentity: The identity of the dependency.
    ///   - force: Unedit even with uncommitted or unpushed changes (`--force`).
    public func unedit(_ packageIdentity: String, force: Bool = false) -> Self {
        var args = ArgumentList(["unedit"])
        args.flag("--force", force)
        args.append(packageIdentity)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package config set-mirror --original <original> --mirror <mirror>`:
    /// fetches a dependency from a mirror.
    ///
    /// - Parameters:
    ///   - original: The original URL or identity.
    ///   - mirror: The mirror URL or identity.
    public func setMirror(original: String, mirror: String) -> Self {
        select(.package(["config", "set-mirror", "--original=\(original)", "--mirror=\(mirror)"]))
    }

    /// **Mutating**: `swift package config unset-mirror [--original <original>] [--mirror <mirror>]`:
    /// removes a mirror, named by either side.
    public func unsetMirror(original: String? = nil, mirror: String? = nil) -> Self {
        var args = ArgumentList(["config", "unset-mirror"])
        args.attach("--original", original)
        args.attach("--mirror", mirror)
        return select(.package(args.arguments))
    }

    /// `swift package config get-mirror --original <original>`: prints the mirror of a dependency.
    public func getMirror(original: String) -> Self {
        select(.package(["config", "get-mirror", "--original=\(original)"]))
    }

    // MARK: - swift package: build directory and caches

    /// **Mutating**: `swift package clean`: deletes build artifacts.
    public func clean() -> Self {
        select(.package(["clean"]))
    }

    /// **Mutating**: `swift package reset`: deletes the whole build and cache directory.
    public func reset() -> Self {
        select(.package(["reset"]))
    }

    /// **Mutating**: `swift package purge-cache`: deletes the shared repository cache.
    public func purgeCache() -> Self {
        select(.package(["purge-cache"]))
    }

    // MARK: - swift package: manifest editing

    /// **Mutating**: `swift package init …`: creates a package in the package directory.
    ///
    /// - Parameters:
    ///   - type: The template (`--type`); `nil` keeps the tool's default, a library.
    ///   - name: The package name (`--name`); the tool defaults to the directory name.
    ///   - xctest: Generate XCTest support (`--enable-xctest`) or not (`--disable-xctest`); `nil`
    ///     keeps the tool's default.
    ///   - swiftTesting: Generate Swift Testing support (`--enable-swift-testing`) or not
    ///     (`--disable-swift-testing`); `nil` keeps the tool's default.
    public func initPackage(
        type: SwiftPMPackageType? = nil,
        name: String? = nil,
        xctest: Bool? = nil,
        swiftTesting: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["init"])
        args.attach("--type", type?.rawValue)
        args.enableDisable("xctest", xctest)
        args.enableDisable("swift-testing", swiftTesting)
        args.attach("--name", name)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package add-dependency <dependency> …`: adds a dependency to
    /// `Package.swift`.
    ///
    /// - Parameters:
    ///   - dependency: The URL, directory, or registry identity of the package.
    ///   - requirement: The version requirement; the tool requires one for URL dependencies.
    ///   - type: The kind of dependency (`--type`); `nil` keeps the tool's default, a URL.
    public func addDependency(
        _ dependency: String,
        requirement: SwiftPMDependencyRequirement? = nil,
        type: SwiftPMDependencyType? = nil
    ) -> Self {
        var args = ArgumentList(["add-dependency", dependency])
        args.append(contentsOf: requirement?.arguments ?? [])
        args.attach("--type", type?.rawValue)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package add-product <name> [--type <type>] [--targets <target>…]`:
    /// adds a product to `Package.swift`.
    ///
    /// - Parameters:
    ///   - name: The product name.
    ///   - type: The product kind (`--type`); `nil` keeps the tool's default, a library.
    ///   - targets: The product's targets, one `--targets` each.
    public func addProduct(_ name: String, type: SwiftPMProductType? = nil, targets: [String] = []) -> Self {
        var args = ArgumentList(["add-product", name])
        args.attach("--type", type?.rawValue)
        args.attachEach("--targets", targets)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package add-target <name> …`: adds a target to `Package.swift` and
    /// creates its source directory.
    ///
    /// - Parameters:
    ///   - name: The target name.
    ///   - type: The target kind (`--type`); `nil` keeps the tool's default, a library.
    ///   - dependencies: The target's dependencies, one `--dependencies` each.
    ///   - url: The URL of a remote binary target (`--url`).
    ///   - path: The path of a local binary target (`--path`).
    ///   - checksum: The checksum of a remote binary target (`--checksum`).
    ///   - testingLibrary: The testing library of a test target (`--testing-library`); `nil` keeps
    ///     the tool's default, Swift Testing.
    public func addTarget(
        _ name: String,
        type: SwiftPMTargetType? = nil,
        dependencies: [String] = [],
        url: String? = nil,
        path: String? = nil,
        checksum: String? = nil,
        testingLibrary: SwiftPMTestingLibrary? = nil
    ) -> Self {
        var args = ArgumentList(["add-target", name])
        args.attach("--type", type?.rawValue)
        args.attachEach("--dependencies", dependencies)
        args.attach("--url", url)
        args.attach("--path", path)
        args.attach("--checksum", checksum)
        args.attach("--testing-library", testingLibrary?.rawValue)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package add-target-dependency <dependency> <target> [--package <package>]`:
    /// adds a dependency to a target in `Package.swift`.
    ///
    /// - Parameters:
    ///   - dependencyName: The dependency to add.
    ///   - targetName: The target to update.
    ///   - package: The package the dependency comes from (`--package`).
    public func addTargetDependency(_ dependencyName: String, targetName: String, package: String? = nil) -> Self {
        var args = ArgumentList(["add-target-dependency", dependencyName, targetName])
        args.attach("--package", package)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package add-target-plugin <plugin> <target> [--package <package>]`:
    /// adds a plugin to a target in `Package.swift`.
    ///
    /// - Parameters:
    ///   - pluginName: The plugin to add.
    ///   - targetName: The target to update.
    ///   - package: The package the plugin comes from (`--package`).
    public func addTargetPlugin(_ pluginName: String, targetName: String, package: String? = nil) -> Self {
        var args = ArgumentList(["add-target-plugin", pluginName, targetName])
        args.attach("--package", package)
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package add-setting --target <target> --swift <setting>…`: adds Swift
    /// settings to a target in `Package.swift`.
    ///
    /// - Parameters:
    ///   - target: The target to update.
    ///   - swift: The settings to add, one `--swift` each.
    public func addSetting(target: String, swift: [SwiftPMSwiftSetting]) -> Self {
        var args = ArgumentList(["add-setting", "--target=\(target)"])
        args.attachEach("--swift", swift.map(\.rawValue))
        return select(.package(args.arguments))
    }

    /// **Mutating**: `swift package migrate [--target <targets>] --to-feature <features>`: builds
    /// the package and rewrites its sources to adopt language features.
    ///
    /// - Parameters:
    ///   - toFeature: The features to migrate to, comma-separated into one `--to-feature`.
    ///   - target: Migrate only these targets, comma-separated into one `--target`; every Swift
    ///     target when empty.
    public func migrate(toFeature: [String], target: [String] = []) -> Self {
        var args = ArgumentList(["migrate"])
        if !target.isEmpty {
            args.attach("--target", target.joined(separator: ","))
        }
        args.attach("--to-feature", toFeature.joined(separator: ","))
        return select(.package(args.arguments))
    }

    /// `swift package tools-version [--set-current | --set <version>]`: prints the manifest's
    /// tools version, or **mutates** `Package.swift` to change it.
    ///
    /// - Parameter set: The change to make; `nil` prints the tools version.
    public func toolsVersion(set: SwiftPMToolsVersionChange? = nil) -> Self {
        select(.package(["tools-version"] + (set?.arguments ?? [])))
    }

    // MARK: - swift package: plugins

    /// `swift package plugin …  <command> [<arguments>…]`: runs a command plugin, such as
    /// `generate-documentation`, passing `arguments` to it. The plugin may write files or reach the
    /// network only where these parameters allow.
    ///
    /// ``trailingArguments(_:)`` render before `command`, so they reach `swift package plugin`
    /// rather than the plugin.
    ///
    /// - Parameters:
    ///   - command: The plugin's command verb.
    ///   - arguments: The arguments passed to the plugin, verbatim.
    ///   - allowWritingToPackageDirectory: Let the plugin write to the package directory
    ///     (`--allow-writing-to-package-directory`).
    ///   - allowWritingToDirectory: Let the plugin write to these directories, one
    ///     `--allow-writing-to-directory` each.
    ///   - allowNetworkConnections: Let the plugin open these network connections
    ///     (`--allow-network-connections`); `nil` keeps the tool's default, none.
    ///   - package: Look for the plugin only in the package with this identity (`--package`).
    public func plugin(
        _ command: String,
        arguments: [String] = [],
        allowWritingToPackageDirectory: Bool = false,
        allowWritingToDirectory: [String] = [],
        allowNetworkConnections: SwiftPMNetworkPermission? = nil,
        package: String? = nil
    ) -> Self {
        var args = ArgumentList(["plugin"])
        args.flag("--allow-writing-to-package-directory", allowWritingToPackageDirectory)
        args.attachEach("--allow-writing-to-directory", allowWritingToDirectory)
        args.attach("--allow-network-connections", allowNetworkConnections?.rawValue)
        args.attach("--package", package)
        return select(Operation(command: ["package"], arguments: args.arguments, positionals: [command] + arguments))
    }

    /// `swift package plugin --list [--package <package>]`: lists the available command plugins.
    ///
    /// - Parameter package: List only the plugins of the package with this identity (`--package`).
    public func listPlugins(package: String? = nil) -> Self {
        var args = ArgumentList(["plugin", "--list"])
        args.attach("--package", package)
        return select(.package(args.arguments))
    }

    // MARK: - swift format

    /// `swift format lint …`: checks formatting without modifying sources.
    ///
    /// - Parameters:
    ///   - paths: The files or directories to check; standard input when empty.
    ///   - configuration: A swift-format configuration file, or the JSON configuration itself
    ///     (`--configuration`).
    ///   - recursive: Check the `.swift` files in directories (`--recursive`). Required: without it
    ///     directories are not descended into, which makes a lint gate over `Sources` pass vacuously.
    ///   - parallel: Check files in parallel (`--parallel`).
    ///   - ignoreUnparsableFiles: Skip files with invalid syntax (`--ignore-unparsable-files`).
    ///   - followSymlinks: Follow symbolic links (`--follow-symlinks`).
    ///   - colorDiagnostics: Color diagnostics (`--color-diagnostics`) or not
    ///     (`--no-color-diagnostics`); `nil` keeps the tool's default, color on a terminal only.
    ///   - strict: Treat every finding as an error (`--strict`). Required: without it findings are
    ///     warnings and the exit status stays zero.
    public func formatLint(
        paths: [String],
        configuration: String? = nil,
        recursive: Bool,
        parallel: Bool = false,
        ignoreUnparsableFiles: Bool = false,
        followSymlinks: Bool = false,
        colorDiagnostics: Bool? = nil,
        strict: Bool
    ) -> Self {
        var args = ArgumentList(["format", "lint"])
        args.attach("--configuration", configuration)
        args.flag("--recursive", recursive)
        args.flag("--parallel", parallel)
        args.flag("--ignore-unparsable-files", ignoreUnparsableFiles)
        args.flag("--follow-symlinks", followSymlinks)
        args.toggle("color-diagnostics", colorDiagnostics)
        args.flag("--strict", strict)
        return select(.standalone(args.arguments, operands: paths))
    }

    /// `swift format format …`: formats sources, printing the result, or **mutating** the files
    /// with `inPlace`.
    ///
    /// - Parameters:
    ///   - paths: The files or directories to format; standard input when empty.
    ///   - inPlace: Overwrite the files instead of printing (`--in-place`).
    ///   - configuration: A swift-format configuration file, or the JSON configuration itself
    ///     (`--configuration`).
    ///   - recursive: Format the `.swift` files in directories (`--recursive`).
    ///   - parallel: Format files in parallel (`--parallel`).
    ///   - ignoreUnparsableFiles: Skip files with invalid syntax (`--ignore-unparsable-files`).
    ///   - followSymlinks: Follow symbolic links (`--follow-symlinks`).
    ///   - colorDiagnostics: Color diagnostics (`--color-diagnostics`) or not
    ///     (`--no-color-diagnostics`); `nil` keeps the tool's default, color on a terminal only.
    public func format(
        paths: [String],
        inPlace: Bool = false,
        configuration: String? = nil,
        recursive: Bool = false,
        parallel: Bool = false,
        ignoreUnparsableFiles: Bool = false,
        followSymlinks: Bool = false,
        colorDiagnostics: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["format", "format"])
        args.flag("--in-place", inPlace)
        args.attach("--configuration", configuration)
        args.flag("--recursive", recursive)
        args.flag("--parallel", parallel)
        args.flag("--ignore-unparsable-files", ignoreUnparsableFiles)
        args.flag("--follow-symlinks", followSymlinks)
        args.toggle("color-diagnostics", colorDiagnostics)
        return select(.standalone(args.arguments, operands: paths))
    }

    /// `swift format dump-configuration [--effective] [--configuration <configuration>]`: prints
    /// a swift-format configuration as JSON.
    ///
    /// - Parameters:
    ///   - effective: Print the configuration that applies in the working directory instead of
    ///     the default one (`--effective`).
    ///   - configuration: A configuration file, or the JSON configuration itself
    ///     (`--configuration`).
    public func formatDumpConfiguration(effective: Bool = false, configuration: String? = nil) -> Self {
        var args = ArgumentList(["format", "dump-configuration"])
        args.flag("--effective", effective)
        args.attach("--configuration", configuration)
        return select(.standalone(args.arguments))
    }

    // MARK: - Toolchain

    /// `swift --version`: prints the toolchain version.
    public func version() -> Self {
        select(.standalone(["--version"]))
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current
    /// operation; the configured global options are kept for later operations but not rendered
    /// after these arguments, since `swift` subcommands differ in what they take.
    public func custom(_ arguments: [String]) -> Self {
        select(.standalone(arguments))
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them. For
    /// ``runExecutable(_:arguments:skipBuild:buildTests:)`` and
    /// ``plugin(_:arguments:allowWritingToPackageDirectory:allowWritingToDirectory:allowNetworkConnections:package:)``
    /// they render before the executable or plugin command, so `swift` reads them; for the
    /// operations that end with `--` and paths, they render before the `--`.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `swift` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            guard let operation else {
                built.arguments = []
                return
            }
            var args = ArgumentList(operation.command)
            if operation.takesGlobalOptions {
                args.attach("--package-path", packagePathValue)
                args.attach("--scratch-path", scratchPathValue)
                args.attach("--configuration", configurationValue?.rawValue)
                for option in globalOptions {
                    args.append(contentsOf: option.arguments)
                }
            }
            args.append(contentsOf: operation.arguments)
            args.append(contentsOf: built.trailingArguments)
            args.append(contentsOf: operation.positionals)
            if !operation.operands.isEmpty {
                args.append("--")
                args.append(contentsOf: operation.operands)
            }
            built.arguments = args.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ value: Operation) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.operation = value
        }
    }
}

extension SwiftPM {
    /// The selected operation: `command`, then the global options when the command takes them,
    /// then `arguments`, the trailing arguments, `positionals`, and `--` before any `operands`.
    private struct Operation: Sendable {
        /// The subcommand path, such as `["build"]` or `["test", "list"]`; empty for standalone
        /// operations.
        var command: [String]
        /// Whether the global options render after `command`.
        var takesGlobalOptions = true
        /// The operation's own options and positionals.
        var arguments: [String]
        /// Arguments placed after the trailing arguments: an executable or plugin verb and the
        /// arguments passed to it.
        var positionals: [String] = []
        /// Paths placed last, after a `--` that ends the tool's options, so one that starts with a
        /// dash is not read as an option. No `--` renders when there are none.
        var operands: [String] = []

        init(command: [String], arguments: [String], positionals: [String] = [], operands: [String] = []) {
            self.command = command
            self.arguments = arguments
            self.positionals = positionals
            self.operands = operands
        }

        /// `swift build` and its own options.
        static func build(_ arguments: [String]) -> Self {
            Self(command: ["build"], arguments: arguments)
        }

        /// `swift test` and its own options.
        static func test(_ arguments: [String]) -> Self {
            Self(command: ["test"], arguments: arguments)
        }

        /// A `swift package` subcommand and its own options, after the global options.
        static func package(_ arguments: [String]) -> Self {
            Self(command: ["package"], arguments: arguments)
        }

        /// An operation that takes none of the global options.
        static func standalone(_ arguments: [String], operands: [String] = []) -> Self {
            modified(Self(command: [], arguments: arguments, operands: operands)) { $0.takesGlobalOptions = false }
        }
    }
}

extension ArgumentList {
    /// Appends `--enable-<name>` or `--disable-<name>`; `nil` appends nothing.
    fileprivate mutating func enableDisable(_ name: String, _ value: Bool?) {
        if let value {
            append(value ? "--enable-\(name)" : "--disable-\(name)")
        }
    }
}
