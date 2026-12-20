import Foundation
internal import WrapperSupport

/// A keystore or key password source for ``BundletoolSigning`` and ``BundletoolStamp``.
public enum BundletoolPassword: Sendable, Equatable, Hashable {
    /// The password itself, passed as `pass:<value>`. Other local users can read it from the
    /// process list.
    case plain(String)
    /// A file whose first line is the password, passed as `file:<path>`.
    case file(String)

    /// The value bundletool expects after a password flag such as `--ks-pass=`.
    public var argumentValue: String {
        switch self {
        case .plain(let value): "pass:\(value)"
        case .file(let path): "file:\(path)"
        }
    }
}

/// Keystore signing for the bundletool commands that sign their output.
public struct BundletoolSigning: Sendable, Equatable, Hashable {
    /// Path to the keystore (`--ks`).
    public var keystorePath: String
    /// Alias of the signing key (`--ks-key-alias`). bundletool requires it with `--ks`.
    public var keyAlias: String
    /// Keystore password source (`--ks-pass`). `nil` makes bundletool prompt for it on stdin.
    public var keystorePassword: BundletoolPassword?
    /// Key password source (`--key-pass`). `nil` makes bundletool try the keystore password, then
    /// prompt.
    public var keyPassword: BundletoolPassword?

    /// Creates a signing configuration.
    public init(
        keystorePath: String,
        keyAlias: String,
        keystorePassword: BundletoolPassword? = nil,
        keyPassword: BundletoolPassword? = nil
    ) {
        self.keystorePath = keystorePath
        self.keyAlias = keyAlias
        self.keystorePassword = keystorePassword
        self.keyPassword = keyPassword
    }

    /// The `--ks`, `--ks-pass`, `--ks-key-alias`, and `--key-pass` arguments this configuration renders.
    public var arguments: [String] {
        var args = ArgumentList(["--ks=\(keystorePath)"])
        args.equalsOption("--ks-pass", keystorePassword?.argumentValue)
        args.append("--ks-key-alias=\(keyAlias)")
        args.equalsOption("--key-pass", keyPassword?.argumentValue)
        return args.arguments
    }
}

/// Signing-key rotation options for ``Bundletool/buildApks(bundle:output:mode:outputFormat:signing:keyRotation:stamp:overwrite:localTesting:aapt2:maxThreads:verbose:sevenZip:injectMinSDK:enableSparseEncoding:runtimeEnabledSDKs:)``.
public struct BundletoolKeyRotation: Sendable, Equatable, Hashable {
    /// The minimum API level for signing with rotation using APK Signature Scheme v3
    /// (`--min-v3-rotation-api-version`).
    public var minV3RotationAPIVersion: Int?
    /// The minimum Android version for signing with rotation; older versions get the original
    /// key (`--rotation-min-sdk-version`).
    public var rotationMinSDKVersion: Int?
    /// The `SigningCertificateLineage` file with the proof of rotation (`--lineage`).
    public var lineage: String?
    /// A properties file describing the oldest keystore used for signing, for v1 and v2
    /// signatures (`--oldest-signer`).
    public var oldestSigner: String?

    /// Creates rotation options. Every field defaults to bundletool's own default and renders
    /// nothing.
    public init(
        minV3RotationAPIVersion: Int? = nil,
        rotationMinSDKVersion: Int? = nil,
        lineage: String? = nil,
        oldestSigner: String? = nil
    ) {
        self.minV3RotationAPIVersion = minV3RotationAPIVersion
        self.rotationMinSDKVersion = rotationMinSDKVersion
        self.lineage = lineage
        self.oldestSigner = oldestSigner
    }

    /// The arguments these options render.
    public var arguments: [String] {
        var args = ArgumentList()
        args.equalsOption("--min-v3-rotation-api-version", minV3RotationAPIVersion)
        args.equalsOption("--rotation-min-sdk-version", rotationMinSDKVersion)
        args.equalsOption("--lineage", lineage)
        args.equalsOption("--oldest-signer", oldestSigner)
        return args.arguments
    }
}

/// A source stamp for ``Bundletool/buildApks(bundle:output:mode:outputFormat:signing:keyRotation:stamp:overwrite:localTesting:aapt2:maxThreads:verbose:sevenZip:injectMinSDK:enableSparseEncoding:runtimeEnabledSDKs:)``,
/// rendered as `--create-stamp` and the stamp signing options.
///
/// A ``BundletoolPassword/plain(_:)`` password is visible to other local users in the process
/// list; prefer ``BundletoolPassword/file(_:)``.
public struct BundletoolStamp: Sendable, Equatable, Hashable {
    /// The stamp keystore (`--stamp-ks`). `nil` tries the signing keystore, then the debug keystore.
    public var keystorePath: String?
    /// The stamp keystore password source (`--stamp-ks-pass`).
    public var keystorePassword: BundletoolPassword?
    /// The stamp key alias (`--stamp-key-alias`). `nil` tries the signing key alias.
    public var keyAlias: String?
    /// The stamp key password source (`--stamp-key-pass`).
    public var keyPassword: BundletoolPassword?
    /// The name of the stamp's source, such as a store's package name or `local` (`--stamp-source`).
    public var source: String?
    /// Leave the signing time out of the stamp (`--stamp-exclude-timestamp`).
    public var excludeTimestamp: Bool

    /// Creates a stamp configuration. Every field defaults to bundletool's own default.
    public init(
        keystorePath: String? = nil,
        keystorePassword: BundletoolPassword? = nil,
        keyAlias: String? = nil,
        keyPassword: BundletoolPassword? = nil,
        source: String? = nil,
        excludeTimestamp: Bool = false
    ) {
        self.keystorePath = keystorePath
        self.keystorePassword = keystorePassword
        self.keyAlias = keyAlias
        self.keyPassword = keyPassword
        self.source = source
        self.excludeTimestamp = excludeTimestamp
    }

    /// The arguments this stamp renders, starting with `--create-stamp`.
    public var arguments: [String] {
        var args = ArgumentList(["--create-stamp"])
        args.equalsOption("--stamp-ks", keystorePath)
        args.equalsOption("--stamp-ks-pass", keystorePassword?.argumentValue)
        args.equalsOption("--stamp-key-alias", keyAlias)
        args.equalsOption("--stamp-key-pass", keyPassword?.argumentValue)
        args.equalsOption("--stamp-source", source)
        args.flag("--stamp-exclude-timestamp", excludeTimestamp)
        return args.arguments
    }
}

/// Which APKs `bundletool build-apks` generates, with the options bundletool accepts only in
/// that mode.
///
/// Device targeting goes with the default mode (`--connected-device` or `--device-spec`),
/// `--optimize-for` with the default mode, `--modules` with `universal` and `system`, and
/// `--store-package` with `archive`.
public struct BundletoolBuildMode: Sendable, Equatable, Hashable {
    /// The arguments this mode renders.
    public let arguments: [String]

    /// Creates a mode the factories below do not model, e.g. `BundletoolBuildMode(["--mode=default"])`.
    public init(_ arguments: [String]) {
        self.arguments = arguments
    }

    /// Split, standalone, and instant APKs for every device: bundletool's default, passes nothing.
    public static let `default` = Self([])

    /// The default mode with optimizations for the given dimensions: `--optimize-for=<list>`.
    public static func `default`(optimizeFor dimensions: [BundletoolOptimizationDimension]) -> Self {
        Self(equalsOption("--optimize-for", commaList(dimensions.map(\.rawValue))))
    }

    /// APKs optimized for the connected device:
    /// `--connected-device [--device-id=<serial>] [--adb=<path>] [matching]`.
    public static func connectedDevice(
        device: String? = nil,
        adb: String? = nil,
        matching: BundletoolDeviceMatching? = nil
    ) -> Self {
        var args = ArgumentList(["--connected-device"])
        args.equalsOption("--device-id", device)
        args.equalsOption("--adb", adb)
        args.append(contentsOf: matching?.arguments ?? [])
        return Self(args.arguments)
    }

    /// APKs optimized for a spec written by `get-device-spec`:
    /// `--device-spec=<path> [matching] [--fuse-only-device-matching-modules]`.
    ///
    /// - Parameters:
    ///   - path: The device spec JSON.
    ///   - matching: Device group, tier, and country set overrides for the spec.
    ///   - fuseOnlyDeviceMatchingModules: Pass `--fuse-only-device-matching-modules` to fuse only
    ///     the conditional modules that match the device.
    public static func deviceSpec(
        _ path: String,
        matching: BundletoolDeviceMatching? = nil,
        fuseOnlyDeviceMatchingModules: Bool = false
    ) -> Self {
        var args = ArgumentList(["--device-spec=\(path)"])
        args.append(contentsOf: matching?.arguments ?? [])
        args.flag("--fuse-only-device-matching-modules", fuseOnlyDeviceMatchingModules)
        return Self(args.arguments)
    }

    /// A single universal APK: `--mode=universal`.
    public static let universal = Self(["--mode=universal"])

    /// A universal APK with only the given modules: `--mode=universal --modules=<list>`.
    public static func universal(modules: [String]) -> Self {
        Self(["--mode=universal"] + equalsOption("--modules", commaList(modules)))
    }

    /// APKs for a system image: `--mode=system --device-spec=<path> [--modules=<list>]`.
    public static func system(deviceSpec: String, modules: [String] = []) -> Self {
        Self(["--mode=system", "--device-spec=\(deviceSpec)"] + equalsOption("--modules", commaList(modules)))
    }

    /// `--mode=persistent`.
    public static let persistent = Self(["--mode=persistent"])

    /// APKs for instant-app delivery: `--mode=instant`.
    public static let instant = Self(["--mode=instant"])

    /// The archived APK: `--mode=archive`.
    public static let archive = Self(["--mode=archive"])

    /// The archived APK, naming the store the archived app calls to reinstall itself:
    /// `--mode=archive --store-package=<package>`.
    public static func archive(storePackage: String) -> Self {
        Self(["--mode=archive", "--store-package=\(storePackage)"])
    }
}

/// Device group, tier, and country set overrides for device-targeted
/// ``BundletoolBuildMode`` values.
public struct BundletoolDeviceMatching: Sendable, Equatable, Hashable {
    /// The device group to match (`--device-group`).
    public var deviceGroup: String?
    /// The device tier to match (`--device-tier`).
    public var deviceTier: Int?
    /// The country set to match (`--country-set`).
    public var countrySet: String?

    /// Creates overrides. Every field defaults to the device's own value and renders nothing.
    public init(deviceGroup: String? = nil, deviceTier: Int? = nil, countrySet: String? = nil) {
        self.deviceGroup = deviceGroup
        self.deviceTier = deviceTier
        self.countrySet = countrySet
    }

    /// The arguments these overrides render.
    public var arguments: [String] {
        var args = ArgumentList()
        args.equalsOption("--device-group", deviceGroup)
        args.equalsOption("--device-tier", deviceTier)
        args.equalsOption("--country-set", countrySet)
        return args.arguments
    }
}

/// Where the APK-building commands write their APKs (`--output-format`).
public enum BundletoolOutputFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `apk_set`: an `.apks` archive (bundletool's default).
    case apkSet = "apk_set"
    /// `directory`: the output path is a directory.
    case directory
}

/// A dimension for ``BundletoolBuildMode/default(optimizeFor:)``. The deprecated `device_tier`
/// is left out; use ``deviceGroup``.
public enum BundletoolOptimizationDimension: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `abi`.
    case abi
    /// `screen_density`.
    case screenDensity = "screen_density"
    /// `language`.
    case language
    /// `texture_compression_format`.
    case textureCompressionFormat = "texture_compression_format"
    /// `device_group`.
    case deviceGroup = "device_group"
    /// `country_set`.
    case countrySet = "country_set"
    /// `ai_model_version`.
    case aiModelVersion = "ai_model_version"
}

/// A dimension `bundletool get-size` breaks the sizes down by. The deprecated `device_tier` is
/// left out; use ``deviceGroup``.
public enum BundletoolSizeDimension: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `sdk`.
    case sdk
    /// `abi`.
    case abi
    /// `screen_density`.
    case screenDensity = "screen_density"
    /// `language`.
    case language
    /// `texture_compression_format`.
    case textureCompressionFormat = "texture_compression_format"
    /// `device_group`.
    case deviceGroup = "device_group"
    /// `country_set`.
    case countrySet = "country_set"
    /// `sdk_runtime`.
    case sdkRuntime = "sdk_runtime"
    /// `all`: every other dimension.
    case all
}

/// The runtime-enabled SDKs an app bundle depends on, for `build-apks`.
public enum BundletoolRuntimeEnabledSDKs: Sendable, Equatable, Hashable {
    /// SDK bundles (`.asb`): `--sdk-bundles=<list> [--local-runtime-enabled-sdk-config=<json>]`.
    case sdkBundles([String], localRuntimeEnabledSDKConfig: String? = nil)
    /// SDK archives (`.asar`): `--sdk-archives=<list> [--local-runtime-enabled-sdk-config=<json>]`.
    case sdkArchives([String], localRuntimeEnabledSDKConfig: String? = nil)

    /// The arguments this value renders.
    public var arguments: [String] {
        switch self {
        case .sdkBundles(let paths, let config):
            ["--sdk-bundles=\(paths.joined(separator: ","))"] + equalsOption("--local-runtime-enabled-sdk-config", config)
        case .sdkArchives(let paths, let config):
            ["--sdk-archives=\(paths.joined(separator: ","))"] + equalsOption("--local-runtime-enabled-sdk-config", config)
        }
    }
}

/// The SDK an SDK-building command reads.
public enum BundletoolSDKInput: Sendable, Equatable, Hashable {
    /// An SDK bundle: `--sdk-bundle=<asb>`.
    case sdkBundle(String)
    /// An SDK archive: `--sdk-archive=<asar>`.
    case sdkArchive(String)

    /// The arguments this value renders.
    public var arguments: [String] {
        switch self {
        case .sdkBundle(let path): ["--sdk-bundle=\(path)"]
        case .sdkArchive(let path): ["--sdk-archive=\(path)"]
        }
    }
}

/// A file stored as bundle metadata: `--metadata-file=<bundle-path>:<physical-file>`.
public struct BundletoolMetadataFile: Sendable, Equatable, Hashable {
    /// The path inside the bundle's metadata, `<namespace>/<file-name>`.
    public var bundlePath: String
    /// The file on disk.
    public var path: String

    /// Creates a metadata file entry.
    public init(bundlePath: String, path: String) {
        self.bundlePath = bundlePath
        self.path = path
    }

    /// The `--metadata-file` argument this entry renders.
    public var arguments: [String] {
        ["--metadata-file=\(bundlePath):\(path)"]
    }
}

/// The APK sets `bundletool install-multi-apks` installs.
public enum BundletoolMultiApksSource: Sendable, Equatable, Hashable {
    /// The `.apks` files: `--apks=<list>`.
    case apks([String])
    /// A ZIP containing `.apks` files: `--apks-zip=<zip>`.
    case apksZip(String)

    /// The arguments this value renders.
    public var arguments: [String] {
        switch self {
        case .apks(let paths): ["--apks=\(paths.joined(separator: ","))"]
        case .apksZip(let path): ["--apks-zip=\(path)"]
        }
    }
}

/// The device `bundletool evaluate-device-targeting-config` evaluates.
public enum BundletoolTargetedDevice: Sendable, Equatable, Hashable {
    /// A JSON description of a device: `--device-properties=<json>`.
    case deviceProperties(String)
    /// The connected device: `--connected-device [--device-id=<serial>] [--adb=<path>]`.
    case connectedDevice(device: String? = nil, adb: String? = nil)

    /// The arguments this value renders.
    public var arguments: [String] {
        switch self {
        case .deviceProperties(let path):
            ["--device-properties=\(path)"]
        case .connectedDevice(let device, let adb):
            ["--connected-device"] + equalsOption("--device-id", device) + equalsOption("--adb", adb)
        }
    }
}

/// What `bundletool dump` prints from an app bundle, with the options that target takes.
public enum BundletoolDumpTarget: Sendable, Equatable, Hashable {
    /// `manifest [--module=<name>] [--xpath=<expression>]`: a module's manifest (`base` by
    /// default), or the values an XPath expression selects from it.
    case manifest(module: String? = nil, xpath: String? = nil)
    /// `resources [--resource=<name or id>] [--values]`: the resource table, or one resource's
    /// configurations, with their values when `values` is set.
    case resources(resource: String? = nil, values: Bool = false)
    /// `config`: the bundle configuration.
    case config
    /// `runtime-enabled-sdk-config`: the runtime-enabled SDK configuration.
    case runtimeEnabledSDKConfig

    /// The subcommand, then its options.
    public var arguments: [String] {
        [subcommand] + options
    }

    var subcommand: String {
        switch self {
        case .manifest: "manifest"
        case .resources: "resources"
        case .config: "config"
        case .runtimeEnabledSDKConfig: "runtime-enabled-sdk-config"
        }
    }

    var options: [String] {
        switch self {
        case .manifest(let module, let xpath):
            equalsOption("--module", module) + equalsOption("--xpath", xpath)
        case .resources(let resource, let values):
            equalsOption("--resource", resource) + flag("--values", values)
        case .config, .runtimeEnabledSDKConfig:
            []
        }
    }
}

/// What `bundletool dump-sdk-bundle` prints from an SDK bundle, with the options that target takes.
public enum BundletoolSDKDumpTarget: Sendable, Equatable, Hashable {
    /// `manifest [--xpath=<expression>]`: the manifest, or the values an XPath expression selects.
    case manifest(xpath: String? = nil)
    /// `resources [--resource=<name or id>] [--values]`: the resource table, or one resource's
    /// configurations, with their values when `values` is set.
    case resources(resource: String? = nil, values: Bool = false)
    /// `config`: the SDK bundle configuration.
    case config

    /// The subcommand, then its options.
    public var arguments: [String] {
        [subcommand] + options
    }

    var subcommand: String {
        switch self {
        case .manifest: "manifest"
        case .resources: "resources"
        case .config: "config"
        }
    }

    var options: [String] {
        switch self {
        case .manifest(let xpath):
            equalsOption("--xpath", xpath)
        case .resources(let resource, let values):
            equalsOption("--resource", resource) + flag("--values", values)
        case .config:
            []
        }
    }
}

/// What `bundletool add-transparency` does, with the inputs that mode requires.
public enum BundletoolTransparencyMode: Sendable, Equatable, Hashable {
    /// Sign a code transparency file with the keystore and add it to the bundle (bundletool's
    /// default mode, so no `--mode` is passed).
    ///
    /// A ``BundletoolPassword/plain(_:)`` password is visible to other local users in the
    /// process list.
    ///
    /// - Parameters:
    ///   - signing: The keystore that signs the transparency file.
    ///   - dexMergingChoice: Pass `--dex-merging-choice` to answer the dex merging question
    ///     without a prompt.
    case `default`(signing: BundletoolSigning, dexMergingChoice: BundletoolDexMergingChoice? = nil)
    /// Write an unsigned transparency file for external signing:
    /// `--mode=generate_code_transparency_file --transparency-key-certificate=<cert>`.
    case generateCodeTransparencyFile(transparencyKeyCertificate: String)
    /// Add an externally signed transparency file to the bundle:
    /// `--mode=inject_signature --transparency-key-certificate=<cert> --transparency-signature=<file>`.
    case injectSignature(transparencyKeyCertificate: String, transparencySignature: String)

    /// The arguments this mode renders.
    public var arguments: [String] {
        switch self {
        case .default(let signing, let choice):
            signing.arguments + equalsOption("--dex-merging-choice", choice?.rawValue)
        case .generateCodeTransparencyFile(let certificate):
            ["--mode=generate_code_transparency_file", "--transparency-key-certificate=\(certificate)"]
        case .injectSignature(let certificate, let signature):
            [
                "--mode=inject_signature", "--transparency-key-certificate=\(certificate)",
                "--transparency-signature=\(signature)",
            ]
        }
    }
}

/// How `bundletool add-transparency` answers when standalone or universal APKs need dex merging.
public enum BundletoolDexMergingChoice: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `ask_in_console`: prompt (bundletool's default).
    case askInConsole = "ask_in_console"
    /// `continue`: add the transparency file anyway.
    case `continue`
    /// `reject`: stop without adding it.
    case reject
}

/// What `bundletool check-transparency` verifies, with the inputs that mode requires.
public enum BundletoolTransparencyCheck: Sendable, Equatable, Hashable {
    /// An app installed on a connected device:
    /// `--mode=connected_device --package-name=<package> [--device-id=<serial>] [--adb=<path>] [--apk-signing-key-certificate=<cert>]`.
    case connectedDevice(
        package: String,
        device: String? = nil,
        adb: String? = nil,
        apkSigningKeyCertificate: String? = nil
    )
    /// An app bundle: `--mode=bundle --bundle=<aab>`.
    case bundle(String)
    /// A ZIP of device-specific APKs: `--mode=apk --apk-zip=<zip> [--apk-signing-key-certificate=<cert>]`.
    case apk(apkZip: String, apkSigningKeyCertificate: String? = nil)

    /// The arguments this mode renders.
    public var arguments: [String] {
        switch self {
        case .connectedDevice(let package, let device, let adb, let certificate):
            var args = ArgumentList(["--mode=connected_device", "--package-name=\(package)"])
            args.equalsOption("--device-id", device)
            args.equalsOption("--adb", adb)
            args.equalsOption("--apk-signing-key-certificate", certificate)
            return args.arguments
        case .bundle(let path):
            return ["--mode=bundle", "--bundle=\(path)"]
        case .apk(let zip, let certificate):
            return ["--mode=apk", "--apk-zip=\(zip)"] + equalsOption("--apk-signing-key-certificate", certificate)
        }
    }
}
