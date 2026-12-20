/// A typed SwiftPM global option and its raw arguments.
///
/// `swift build`, `swift test`, `swift run`, and `swift package` all accept the same global
/// options (paths, caching, logging, security, resolution, build, and trait options), so
/// ``SwiftPM/option(_:)`` renders them for each of those operations and for no other.
public struct SwiftPMOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, such as one of the
    /// `--experimental-…` flags.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    private static func enableDisable(_ name: String, _ enabled: Bool) -> Self {
        Self(enabled ? "--enable-\(name)" : "--disable-\(name)")
    }

    // MARK: - Paths and locations

    /// `--cache-path <path>`: the shared cache directory.
    public static func cachePath(_ path: String) -> Self {
        Self("--cache-path=\(path)")
    }

    /// `--config-path <path>`: the shared configuration directory.
    public static func configPath(_ path: String) -> Self {
        Self("--config-path=\(path)")
    }

    /// `--security-path <path>`: the shared security directory.
    public static func securityPath(_ path: String) -> Self {
        Self("--security-path=\(path)")
    }

    /// `--swift-sdks-path <path>`: the directory of installed Swift SDKs.
    public static func swiftSDKsPath(_ path: String) -> Self {
        Self("--swift-sdks-path=\(path)")
    }

    /// `--toolset <path>`: a toolset JSON file. Add it several times to merge toolsets in order.
    public static func toolset(_ path: String) -> Self {
        Self("--toolset=\(path)")
    }

    /// `--pkg-config-path <path>`: an extra directory to search for `.pc` files. Add it several
    /// times for several directories.
    public static func pkgConfigPath(_ path: String) -> Self {
        Self("--pkg-config-path=\(path)")
    }

    // MARK: - Caching

    /// `--enable-dependency-cache` or `--disable-dependency-cache`: whether dependency fetching
    /// uses the shared cache (the tool enables it by default).
    public static func dependencyCache(_ enabled: Bool) -> Self {
        enableDisable("dependency-cache", enabled)
    }

    /// `--enable-build-manifest-caching` or `--disable-build-manifest-caching` (the tool enables
    /// it by default).
    public static func buildManifestCaching(_ enabled: Bool) -> Self {
        enableDisable("build-manifest-caching", enabled)
    }

    /// `--manifest-cache <mode>`: where evaluated manifests are cached (the tool defaults to
    /// ``SwiftPMManifestCacheMode/shared``).
    public static func manifestCache(_ mode: SwiftPMManifestCacheMode) -> Self {
        Self("--manifest-cache=\(mode.rawValue)")
    }

    // MARK: - Logging

    /// `--verbose`: include informational output.
    public static let verbose = Self("--verbose")

    /// `--very-verbose`: include debug output.
    public static let veryVerbose = Self("--very-verbose")

    /// `--quiet`: print errors only.
    public static let quiet = Self("--quiet")

    /// `--color-diagnostics` or `--no-color-diagnostics`; the tool colors diagnostics only when
    /// writing to a terminal by default.
    public static func colorDiagnostics(_ enabled: Bool) -> Self {
        Self(enabled ? "--color-diagnostics" : "--no-color-diagnostics")
    }

    // MARK: - Security

    /// `--disable-sandbox`: run subprocesses (manifests, plugins) without the sandbox.
    public static let disableSandbox = Self("--disable-sandbox")

    /// `--netrc`: use the netrc file even where other credential stores are preferred.
    public static let forceNetrc = Self("--netrc")

    /// `--enable-netrc` or `--disable-netrc`: whether credentials load from a netrc file (the
    /// tool enables it by default).
    public static func netrc(_ enabled: Bool) -> Self {
        enableDisable("netrc", enabled)
    }

    /// `--netrc-file <path>`: the netrc file to read.
    public static func netrcFile(_ path: String) -> Self {
        Self("--netrc-file=\(path)")
    }

    /// `--enable-keychain` or `--disable-keychain`: whether credentials are looked up in the macOS
    /// keychain (the tool enables it by default on macOS).
    public static func keychain(_ enabled: Bool) -> Self {
        enableDisable("keychain", enabled)
    }

    /// `--resolver-fingerprint-checking <mode>` (the tool defaults to
    /// ``SwiftPMCheckingMode/strict``).
    public static func resolverFingerprintChecking(_ mode: SwiftPMCheckingMode) -> Self {
        Self("--resolver-fingerprint-checking=\(mode.rawValue)")
    }

    /// `--resolver-signing-entity-checking <mode>` (the tool defaults to
    /// ``SwiftPMCheckingMode/warn``).
    public static func resolverSigningEntityChecking(_ mode: SwiftPMCheckingMode) -> Self {
        Self("--resolver-signing-entity-checking=\(mode.rawValue)")
    }

    /// `--enable-signature-validation` or `--disable-signature-validation`: whether signatures of
    /// registry package releases are validated (the tool enables it by default).
    public static func signatureValidation(_ enabled: Bool) -> Self {
        enableDisable("signature-validation", enabled)
    }

    // MARK: - Resolution

    /// `--enable-prefetching` or `--disable-prefetching` (the tool enables it by default).
    public static func prefetching(_ enabled: Bool) -> Self {
        enableDisable("prefetching", enabled)
    }

    /// `--force-resolved-versions`: use only the versions in `Package.resolved` and fail when it
    /// is out of date.
    public static let forceResolvedVersions = Self("--force-resolved-versions")

    /// `--skip-update`: do not update dependencies from their remotes while resolving.
    public static let skipUpdate = Self("--skip-update")

    /// `--disable-scm-to-registry-transformation`: keep source control dependencies as they are
    /// (the tool's default).
    public static let disableSCMToRegistryTransformation = Self("--disable-scm-to-registry-transformation")

    /// `--use-registry-identity-for-scm`: identify source control dependencies by their registry
    /// identity where possible.
    public static let useRegistryIdentityForSCM = Self("--use-registry-identity-for-scm")

    /// `--replace-scm-with-registry`: fetch source control dependencies from the registry where
    /// possible.
    public static let replaceSCMWithRegistry = Self("--replace-scm-with-registry")

    /// `--default-registry-url <url>`: the registry to use instead of `registries.json`.
    public static func defaultRegistryURL(_ url: String) -> Self {
        Self("--default-registry-url=\(url)")
    }

    // MARK: - Build

    /// `-Xcc <flag>`: pass a flag to every C compiler invocation.
    public static func xcc(_ flag: String) -> Self {
        Self("-Xcc", flag)
    }

    /// `-Xswiftc <flag>`: pass a flag to every Swift compiler invocation.
    public static func xswiftc(_ flag: String) -> Self {
        Self("-Xswiftc", flag)
    }

    /// `-Xlinker <flag>`: pass a flag to every linker invocation.
    public static func xlinker(_ flag: String) -> Self {
        Self("-Xlinker", flag)
    }

    /// `-Xcxx <flag>`: pass a flag to every C++ compiler invocation.
    public static func xcxx(_ flag: String) -> Self {
        Self("-Xcxx", flag)
    }

    /// `--triple <triple>`: the target triple, such as `arm64-apple-macosx`.
    public static func triple(_ triple: String) -> Self {
        Self("--triple=\(triple)")
    }

    /// `--sdk <path>`: the SDK to compile against.
    public static func sdk(_ path: String) -> Self {
        Self("--sdk=\(path)")
    }

    /// `--toolchain <path>`: the toolchain to compile with.
    public static func toolchain(_ path: String) -> Self {
        Self("--toolchain=\(path)")
    }

    /// `--swift-sdk <selector>`: the installed Swift SDK to build with.
    public static func swiftSDK(_ selector: String) -> Self {
        Self("--swift-sdk=\(selector)")
    }

    /// `--sanitize <sanitizer>`. Add it several times for several sanitizers.
    public static func sanitize(_ sanitizer: SwiftPMSanitizer) -> Self {
        Self("--sanitize=\(sanitizer.rawValue)")
    }

    /// `--auto-index-store`: index while building when the tool decides to (the tool's default).
    public static let autoIndexStore = Self("--auto-index-store")

    /// `--enable-index-store`: always index while building.
    public static let enableIndexStore = Self("--enable-index-store")

    /// `--disable-index-store`: never index while building.
    public static let disableIndexStore = Self("--disable-index-store")

    /// `--enable-parseable-module-interfaces`.
    public static let enableParseableModuleInterfaces = Self("--enable-parseable-module-interfaces")

    /// `--jobs <count>`: the number of parallel build jobs (the tool defaults to the number of
    /// cores).
    public static func jobs(_ count: Int) -> Self {
        Self("--jobs=\(count)")
    }

    /// `--explicit-target-dependency-import-check <mode>`: check that targets import only their
    /// declared dependencies (the tool defaults to ``SwiftPMImportCheckMode/none``).
    public static func explicitTargetDependencyImportCheck(_ mode: SwiftPMImportCheckMode) -> Self {
        Self("--explicit-target-dependency-import-check=\(mode.rawValue)")
    }

    /// `--build-system <system>` (the tool defaults to ``SwiftPMBuildSystem/swiftbuild``).
    public static func buildSystem(_ system: SwiftPMBuildSystem) -> Self {
        Self("--build-system=\(system.rawValue)")
    }

    /// `-debug-info-format <format>`, with a single dash as the tool spells it.
    public static func debugInfoFormat(_ format: SwiftPMDebugInfoFormat) -> Self {
        Self("-debug-info-format=\(format.rawValue)")
    }

    /// `--enable-dead-strip` or `--disable-dead-strip`: whether the linker strips unused code
    /// (the tool enables it by default).
    public static func deadStrip(_ enabled: Bool) -> Self {
        enableDisable("dead-strip", enabled)
    }

    /// `--disable-local-rpath`: do not add `$ORIGIN` or `@loader_path` to the rpath.
    public static let disableLocalRpath = Self("--disable-local-rpath")

    // MARK: - Traits

    /// `--traits <traits>`, comma-separated. Include `defaults` to keep the default traits
    /// enabled alongside these.
    public static func traits(_ names: [String]) -> Self {
        Self("--traits=\(names.joined(separator: ","))")
    }

    /// `--enable-all-traits`.
    public static let enableAllTraits = Self("--enable-all-traits")

    /// `--disable-default-traits`.
    public static let disableDefaultTraits = Self("--disable-default-traits")
}
