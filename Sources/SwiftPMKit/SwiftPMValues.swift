/// Build configurations accepted by `--configuration`.
public enum SwiftPMConfiguration: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `debug` (the tool's default).
    case debug
    /// `release`.
    case release
}

/// Output formats accepted by `swift package describe --type`.
public enum SwiftPMDescribeType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `json`.
    case json
    /// `text` (the tool's default).
    case text
    /// `mermaid`: a Mermaid diagram.
    case mermaid
}

/// Output formats accepted by `swift package show-dependencies --format`.
public enum SwiftPMDependencyFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text` (the tool's default).
    case text
    /// `dot`: a Graphviz graph.
    case dot
    /// `json`.
    case json
    /// `flatlist`: one dependency per line.
    case flatList = "flatlist"
}

/// Output formats accepted by `swift package show-executables --format`.
public enum SwiftPMExecutablesFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `flatlist`: one executable per line (the tool's default).
    case flatList = "flatlist"
    /// `json`.
    case json
}

/// Output formats accepted by `swift package show-traits --format`.
public enum SwiftPMTraitsFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text` (the tool's default).
    case text
    /// `json`.
    case json
}

/// Values accepted by `--manifest-cache`: where evaluated `Package.swift` manifests are cached.
public enum SwiftPMManifestCacheMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `shared`: the shared cache (the tool's default).
    case shared
    /// `local`: the package's build directory.
    case local
    /// `none`: no manifest caching.
    case none
}

/// Values accepted by `--resolver-fingerprint-checking` and `--resolver-signing-entity-checking`.
public enum SwiftPMCheckingMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `strict`: a mismatch is an error.
    case strict
    /// `warn`: a mismatch is a warning.
    case warn
}

/// Values accepted by `--sanitize`.
public enum SwiftPMSanitizer: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `address`: AddressSanitizer.
    case address
    /// `thread`: ThreadSanitizer.
    case thread
    /// `undefined`: UndefinedBehaviorSanitizer.
    case undefined
    /// `scudo`: the Scudo hardened allocator.
    case scudo
    /// `fuzzer`: libFuzzer.
    case fuzzer
}

/// Values accepted by `--explicit-target-dependency-import-check`.
public enum SwiftPMImportCheckMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `none`: no check (the tool's default).
    case none
    /// `warn`: an undeclared import is a warning.
    case warn
    /// `error`: an undeclared import is an error.
    case error
}

/// Values accepted by `-debug-info-format`.
public enum SwiftPMDebugInfoFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `dwarf`.
    case dwarf
    /// `codeview`.
    case codeview
    /// `none`: no debug information.
    case none
}

/// A build system accepted by `--build-system`.
///
/// Open: ``swiftbuild`` is the tool's default and the one build system `swift build --help` does
/// not mark deprecated. ``init(_:)`` takes any other, such as the deprecated `native` or `xcode`.
public struct SwiftPMBuildSystem: Sendable, Equatable, Hashable {
    /// The value passed to `--build-system`.
    public let rawValue: String

    /// Creates a build system from its name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `swiftbuild`: the Swift Build engine (the tool's default).
    public static let swiftbuild = Self("swiftbuild")
}

/// What `swift build` builds when it does not build the whole package without its tests. The
/// tool rejects more than one of `--product`, `--target`, and `--build-tests`.
public enum SwiftPMBuildSubset: Sendable, Equatable, Hashable {
    /// `--product <product>`: one product and its dependencies.
    case product(String)
    /// `--target <target>`: one target and its dependencies.
    case target(String)
    /// `--build-tests`: every target, the test targets included.
    case allIncludingTests

    /// The arguments this subset renders.
    public var arguments: [String] {
        switch self {
        case .product(let product):
            return ["--product=\(product)"]
        case .target(let target):
            return ["--target=\(target)"]
        case .allIncludingTests:
            return ["--build-tests"]
        }
    }
}

/// Whether `swift test` runs XCTest cases in parallel worker processes. The tool rejects
/// `--num-workers` without `--parallel`.
public enum SwiftPMParallelism: Sendable, Equatable, Hashable {
    /// `--parallel [--num-workers <workers>]`: parallel workers, as many as the tool chooses when
    /// `workers` is `nil`.
    case enabled(workers: Int? = nil)
    /// `--no-parallel`: one process (the tool's default).
    case disabled

    /// The arguments this choice renders.
    public var arguments: [String] {
        switch self {
        case .enabled(let workers):
            return ["--parallel"] + (workers.map { ["--num-workers=\($0)"] } ?? [])
        case .disabled:
            return ["--no-parallel"]
        }
    }
}

/// The state `swift package resolve` pins one dependency at. SwiftPM reads one of `--version`,
/// `--branch`, and `--revision`, in that order of precedence, so a pin is exactly one of them.
public enum SwiftPMPin: Sendable, Equatable, Hashable {
    /// `--version <version>`: an exact version.
    case version(String)
    /// `--branch <branch>`: the tip of a branch.
    case branch(String)
    /// `--revision <revision>`: a commit.
    case revision(String)

    /// The arguments this pin renders.
    public var arguments: [String] {
        switch self {
        case .version(let version):
            return ["--version=\(version)"]
        case .branch(let branch):
            return ["--branch=\(branch)"]
        case .revision(let revision):
            return ["--revision=\(revision)"]
        }
    }
}

/// Values accepted by `swift test --repeat-until`.
public enum SwiftPMRepeatCondition: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `pass`: stop repeating a test once it passes.
    case pass
    /// `fail`: stop repeating a test once it fails.
    case fail
}

/// An SBOM specification accepted by `--sbom-spec`.
///
/// Open: SwiftPM adds a case when a new major version of a specification ships, so ``init(_:)``
/// takes any other name.
public struct SwiftPMSBOMSpec: Sendable, Equatable, Hashable {
    /// The value passed to `--sbom-spec`.
    public let rawValue: String

    /// Creates a specification from its name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `cyclonedx`: the latest major version of CycloneDX SwiftPM supports.
    public static let cyclonedx = Self("cyclonedx")
    /// `spdx`: the latest major version of SPDX SwiftPM supports.
    public static let spdx = Self("spdx")
    /// `cyclonedx1`: the latest CycloneDX 1.x.
    public static let cyclonedx1 = Self("cyclonedx1")
    /// `spdx3`: the latest SPDX 3.x.
    public static let spdx3 = Self("spdx3")
}

/// Values accepted by `--sbom-filter`.
public enum SwiftPMSBOMFilter: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `all`: every entity.
    case all
    /// `product`: products and their dependencies only.
    case product
    /// `package`: packages and their dependencies only.
    case package
}

/// Software Bill of Materials options, for ``SwiftPM/build(subset:codeCoverage:staticSwiftStdlib:printManifestJobGraph:printPIFManifestGraph:sbom:)``
/// and ``SwiftPM/generateSBOM(_:product:)``.
public struct SwiftPMSBOM: Sendable, Equatable, Hashable {
    /// The specifications to generate, one `--sbom-spec` each.
    public var specs: [SwiftPMSBOMSpec]
    /// The directory the SBOMs are written to (`--sbom-output-dir`); the tool defaults to
    /// `<scratch path>/sboms`.
    public var outputDir: String?
    /// Which entities the SBOM covers (`--sbom-filter`).
    public var filter: SwiftPMSBOMFilter?
    /// Report SBOM generation errors as warnings (`--sbom-warning-only`).
    public var warningOnly: Bool

    /// Creates SBOM options.
    public init(
        specs: [SwiftPMSBOMSpec],
        outputDir: String? = nil,
        filter: SwiftPMSBOMFilter? = nil,
        warningOnly: Bool = false
    ) {
        self.specs = specs
        self.outputDir = outputDir
        self.filter = filter
        self.warningOnly = warningOnly
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var values = specs.map { "--sbom-spec=\($0.rawValue)" }
        if let outputDir {
            values.append("--sbom-output-dir=\(outputDir)")
        }
        if let filter {
            values.append("--sbom-filter=\(filter.rawValue)")
        }
        if warningOnly {
            values.append("--sbom-warning-only")
        }
        return values
    }
}

/// Package templates accepted by `swift package init --type`.
public enum SwiftPMPackageType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `library`: a package with a library (the tool's default).
    case library
    /// `executable`: a package with an executable.
    case executable
    /// `tool`: an executable that uses Swift Argument Parser.
    case tool
    /// `build-tool-plugin`: a package that vends a build tool plugin.
    case buildToolPlugin = "build-tool-plugin"
    /// `command-plugin`: a package that vends a command plugin.
    case commandPlugin = "command-plugin"
    /// `macro`: a package that vends a macro.
    case macro
    /// `empty`: a `Package.swift` manifest only.
    case empty
}

/// Dependency kinds accepted by `swift package add-dependency --type`.
public enum SwiftPMDependencyType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `url`: a source control URL (the tool's default).
    case url
    /// `path`: a local directory.
    case path
    /// `registry`: a registry identity.
    case registry
}

/// The version requirement of `swift package add-dependency`.
public enum SwiftPMDependencyRequirement: Sendable, Equatable, Hashable {
    /// `--exact <version>`.
    case exact(String)
    /// `--revision <revision>`.
    case revision(String)
    /// `--branch <branch>`.
    case branch(String)
    /// `--from <version> [--to <upper bound>]`: up to the next major version, or up to `to`
    /// (exclusive).
    case from(String, to: String? = nil)
    /// `--up-to-next-minor-from <version> [--to <upper bound>]`: up to the next minor version, or
    /// up to `to` (exclusive).
    case upToNextMinorFrom(String, to: String? = nil)

    /// The arguments this requirement renders.
    public var arguments: [String] {
        switch self {
        case .exact(let version):
            return ["--exact=\(version)"]
        case .revision(let revision):
            return ["--revision=\(revision)"]
        case .branch(let branch):
            return ["--branch=\(branch)"]
        case .from(let version, let upperBound):
            return ["--from=\(version)"] + (upperBound.map { ["--to=\($0)"] } ?? [])
        case .upToNextMinorFrom(let version, let upperBound):
            return ["--up-to-next-minor-from=\(version)"] + (upperBound.map { ["--to=\($0)"] } ?? [])
        }
    }
}

/// Product kinds accepted by `swift package add-product --type`.
public enum SwiftPMProductType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `executable`.
    case executable
    /// `library`: an automatic library (the tool's default).
    case library
    /// `static-library`.
    case staticLibrary = "static-library"
    /// `dynamic-library`.
    case dynamicLibrary = "dynamic-library"
    /// `plugin`.
    case plugin
}

/// Target kinds accepted by `swift package add-target --type`.
public enum SwiftPMTargetType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `library` (the tool's default).
    case library
    /// `executable`.
    case executable
    /// `test`.
    case test
    /// `macro`.
    case macro
}

/// Testing libraries accepted by `swift package add-target --testing-library`.
public enum SwiftPMTestingLibrary: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `xctest`.
    case xctest
    /// `swift-testing` (the tool's default).
    case swiftTesting = "swift-testing"
    /// `none`: generate a test target that imports no testing library. Not named `none`, which
    /// would read as `nil` in an optional parameter.
    case noTestingLibrary = "none"
}

/// A Swift setting accepted by `swift package add-setting --swift`, written `<name>=<value>`.
///
/// Open: ``init(_:)`` takes any `<name>[=<value>]` string the factories below do not model.
public struct SwiftPMSwiftSetting: Sendable, Equatable, Hashable {
    /// The value passed to `--swift`.
    public let rawValue: String

    /// Creates a setting from its raw `<name>[=<value>]` form.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `experimentalFeature=<name>`.
    public static func experimentalFeature(_ name: String) -> Self {
        Self("experimentalFeature=\(name)")
    }

    /// `upcomingFeature=<name>`.
    public static func upcomingFeature(_ name: String) -> Self {
        Self("upcomingFeature=\(name)")
    }

    /// `languageMode=<mode>`, such as `6`.
    public static func languageMode(_ mode: String) -> Self {
        Self("languageMode=\(mode)")
    }

    /// `StrictMemorySafety`.
    public static let strictMemorySafety = Self("StrictMemorySafety")
}

/// Access levels accepted by `swift package dump-symbol-graph --minimum-access-level`.
public enum SwiftPMAccessLevel: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `private`.
    case `private`
    /// `fileprivate`.
    case `fileprivate`
    /// `internal`.
    case `internal`
    /// `package`.
    case `package`
    /// `public` (the tool's default).
    case `public`
    /// `open`.
    case open
}

/// How `swift package tools-version` changes the manifest's tools version.
public enum SwiftPMToolsVersionChange: Sendable, Equatable, Hashable {
    /// `--set-current`: the tools version of the toolchain in use.
    case current
    /// `--set <version>`, such as `6.0`.
    case version(String)

    /// The arguments this change renders.
    public var arguments: [String] {
        switch self {
        case .current:
            return ["--set-current"]
        case .version(let version):
            return ["--set=\(version)"]
        }
    }
}

/// Modes accepted by `swift package completion-tool`.
public enum SwiftPMCompletionMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `generate-bash-script`.
    case generateBashScript = "generate-bash-script"
    /// `generate-zsh-script`.
    case generateZshScript = "generate-zsh-script"
    /// `generate-fish-script`.
    case generateFishScript = "generate-fish-script"
    /// `list-dependencies`.
    case listDependencies = "list-dependencies"
    /// `list-executables`.
    case listExecutables = "list-executables"
    /// `list-snippets`.
    case listSnippets = "list-snippets"
}

/// A network permission accepted by `swift package plugin --allow-network-connections`.
///
/// The tool's default, `none`, has no member here because `.none` would read as `nil` in an
/// optional parameter; pass `SwiftPMNetworkPermission("none")` to spell it out.
public struct SwiftPMNetworkPermission: Sendable, Equatable, Hashable {
    /// The value passed to `--allow-network-connections`.
    public let rawValue: String

    /// Creates a permission from its raw form.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `local` or `local:<ports>`: connections to the local host, on every port when `ports` is
    /// empty.
    public static func local(ports: [Int] = []) -> Self {
        Self(ports.isEmpty ? "local" : "local:\(ports.map(String.init).joined(separator: ","))")
    }

    /// `all` or `all:<ports>`: connections to any host, on every port when `ports` is empty.
    public static func all(ports: [Int] = []) -> Self {
        Self(ports.isEmpty ? "all" : "all:\(ports.map(String.init).joined(separator: ","))")
    }

    /// `docker`: connections to the Docker daemon socket.
    public static let docker = Self("docker")

    /// `unixDomainSocket`: connections through Unix domain sockets.
    public static let unixDomainSocket = Self("unixDomainSocket")
}
