import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for `bundletool`, the tool for working with Android App Bundles (AABs).
///
/// `bundletool` ships as a JAR run with `java -jar bundletool.jar`, or as a native `bundletool`
/// launcher (for example from Homebrew).
///
/// Each command's flags are parameters of its method. A flag bundletool accepts only in some
/// modes is part of that mode's value (``BundletoolBuildMode``, ``BundletoolTransparencyMode``,
/// ``BundletoolTransparencyCheck``, ``BundletoolDumpTarget``), so a combination bundletool rejects
/// does not compile.
///
/// ## Usage
/// ```swift
/// // Build an APK set for the connected device, then install it
/// let apks = try await Bundletool(context: shell)
///     .buildApks(bundle: "build/app-release.aab", output: "build/app.apks", mode: .connectedDevice())
///     .run()
/// let install = try await Bundletool(context: shell).installApks(apks: "build/app.apks", device: "emulator-5554").run()
/// ```
public struct Bundletool: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    // MARK: - Init

    /// Creates a `Bundletool` command family bound to a shell context.
    ///
    /// The JAR is resolved once, here, from `jarPath` and then `BUNDLETOOL_JAR` in the shell
    /// context's environment, so ``command()`` stays a pure function of the value.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The native `bundletool` executable, used when no JAR is configured.
    ///   - jarPath: Path to `bundletool.jar`, run as `java -jar <jarPath>`. `nil` uses
    ///     `BUNDLETOOL_JAR` from the context's environment; when neither is set, `executablePath`
    ///     runs.
    ///   - javaPath: The `java` executable that runs the JAR.
    public init(
        context: ShellContext = ShellContext(),
        executablePath: String = "bundletool",
        jarPath: String? = nil,
        javaPath: String = "java"
    ) {
        if let jar = jarPath ?? Self.jarPath(environment: context.environment) {
            self.spec = CommandSpec(executable: javaPath, prefix: ["-jar", jar], context: context)
        } else {
            self.spec = CommandSpec(executable: executablePath, context: context)
        }
    }

    /// The JAR named by `BUNDLETOOL_JAR`, if set and non-empty.
    static func jarPath(environment: [String: String]) -> String? {
        environment["BUNDLETOOL_JAR"].flatMap { $0.isEmpty ? nil : $0 }
    }

    // MARK: - RunnableCommandFamily

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `bundletool` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `bundletool` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    /// Builds the raw `bundletool` (or `java -jar bundletool.jar`) command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model, such as `build-apks --system-apk-options=<list>`. Selecting
    /// another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    // MARK: - Operations: building

    /// `bundletool build-apks --bundle=<aab> --output=<apks> [options]` — Build an APK set from an AAB.
    ///
    /// ```swift
    /// // Universal APK for sideloading; the keystore password is read from a file, not argv.
    /// let universal = Bundletool(context: shell).buildApks(
    ///     bundle: "app-release.aab",
    ///     output: "app.apks",
    ///     mode: .universal,
    ///     signing: BundletoolSigning(keystorePath: "release.jks", keyAlias: "upload", keystorePassword: .file("ks-pass.txt")),
    ///     overwrite: true
    /// )
    /// ```
    ///
    /// - Parameters:
    ///   - bundle: Path to the `.aab` file.
    ///   - output: Path for the output `.apks` archive, or the output directory with
    ///     ``BundletoolOutputFormat/directory``.
    ///   - mode: Which APKs to generate, with the device targeting and module options that mode
    ///     takes. The default, ``BundletoolBuildMode/default``, passes nothing.
    ///   - outputFormat: Pass `--output-format`; `nil` keeps bundletool's default, an APK set archive.
    ///   - signing: Keystore signing. `nil` lets bundletool use the debug keystore when it exists.
    ///     A ``BundletoolPassword/plain(_:)`` password is visible to other local users in the
    ///     process list; prefer ``BundletoolPassword/file(_:)`` or leave it `nil` to be prompted.
    ///   - keyRotation: Signing-key rotation options (`--lineage`, `--oldest-signer`, and the
    ///     minimum versions).
    ///   - stamp: Pass `--create-stamp` and the stamp signing options to embed a source stamp.
    ///   - overwrite: Pass `--overwrite` to replace an existing output file.
    ///   - localTesting: Pass `--local-testing` to build the set in local testing mode.
    ///   - aapt2: Pass `--aapt2` with the `aapt2` binary to use.
    ///   - maxThreads: Pass `--max-threads` to cap the worker threads.
    ///   - verbose: Pass `--verbose` to print extra information.
    ///   - sevenZip: Pass `--7zip` with the 7-Zip binary, which bundles that need 7-Zip
    ///     compression require.
    ///   - injectMinSDK: Pass `--inject-min-sdk` to write each variant's `minSdk` into the manifests
    ///     of the generated APKs.
    ///   - enableSparseEncoding: Pass `--enable-sparse-encoding` to add a sparse-encoded variant for
    ///     Android 12 and later.
    ///   - runtimeEnabledSDKs: The SDK bundles or archives of the runtime-enabled SDKs the app
    ///     depends on.
    public func buildApks(
        bundle: String,
        output: String,
        mode: BundletoolBuildMode = .default,
        outputFormat: BundletoolOutputFormat? = nil,
        signing: BundletoolSigning? = nil,
        keyRotation: BundletoolKeyRotation? = nil,
        stamp: BundletoolStamp? = nil,
        overwrite: Bool = false,
        localTesting: Bool = false,
        aapt2: String? = nil,
        maxThreads: Int? = nil,
        verbose: Bool = false,
        sevenZip: String? = nil,
        injectMinSDK: Bool = false,
        enableSparseEncoding: Bool = false,
        runtimeEnabledSDKs: BundletoolRuntimeEnabledSDKs? = nil
    ) -> Self {
        var args = ArgumentList(["build-apks", "--bundle=\(bundle)", "--output=\(output)"])
        args.append(contentsOf: mode.arguments)
        args.equalsOption("--output-format", outputFormat?.rawValue)
        args.append(contentsOf: signing?.arguments ?? [])
        args.append(contentsOf: keyRotation?.arguments ?? [])
        args.append(contentsOf: stamp?.arguments ?? [])
        args.flag("--overwrite", overwrite)
        args.flag("--local-testing", localTesting)
        args.equalsOption("--aapt2", aapt2)
        args.equalsOption("--max-threads", maxThreads)
        args.flag("--verbose", verbose)
        args.equalsOption("--7zip", sevenZip)
        args.flag("--inject-min-sdk", injectMinSDK)
        args.flag("--enable-sparse-encoding", enableSparseEncoding)
        args.append(contentsOf: runtimeEnabledSDKs?.arguments ?? [])
        return operation(args.arguments)
    }

    /// `bundletool build-bundle --modules=<zips> --output=<aab> [options]` — Build an Android App
    /// Bundle from module ZIP files.
    ///
    /// - Parameters:
    ///   - modules: The module ZIP files, joined with commas.
    ///   - output: Path for the output `.aab`.
    ///   - config: Pass `--config` with a `BundleConfig.pb.json` merged with bundletool's defaults.
    ///   - metadataFiles: Files to include as bundle metadata, one `--metadata-file` each.
    ///   - overwrite: Pass `--overwrite` to replace an existing output file.
    public func buildBundle(
        modules: [String],
        output: String,
        config: String? = nil,
        metadataFiles: [BundletoolMetadataFile] = [],
        overwrite: Bool = false
    ) -> Self {
        var args = ArgumentList(["build-bundle", "--modules=\(modules.joined(separator: ","))", "--output=\(output)"])
        args.equalsOption("--config", config)
        args.append(contentsOf: metadataFiles.flatMap(\.arguments))
        args.flag("--overwrite", overwrite)
        return operation(args.arguments)
    }

    /// `bundletool build-sdk-bundle --modules=<zips> --sdk-modules-config=<json> --output=<asb> [options]`
    /// — Build an Android SDK Bundle.
    ///
    /// - Parameters:
    ///   - modules: The module ZIP files, joined with commas.
    ///   - sdkModulesConfig: The `SdkModulesConfig.pb.json` describing the SDK modules.
    ///   - output: Path for the output `.asb`.
    ///   - sdkBundleConfig: Pass `--sdk-bundle-config` with an `SdkBundleConfig.pb.json`.
    ///   - sdkInterfaceDescriptors: Pass `--sdk-interface-descriptors` with the SDK's packaged
    ///     public API stubs.
    ///   - metadataFiles: Files to include as bundle metadata, one `--metadata-file` each.
    ///   - overwrite: Pass `--overwrite` to replace an existing output file.
    public func buildSDKBundle(
        modules: [String],
        sdkModulesConfig: String,
        output: String,
        sdkBundleConfig: String? = nil,
        sdkInterfaceDescriptors: String? = nil,
        metadataFiles: [BundletoolMetadataFile] = [],
        overwrite: Bool = false
    ) -> Self {
        var args = ArgumentList(["build-sdk-bundle", "--modules=\(modules.joined(separator: ","))"])
        args.append("--sdk-modules-config=\(sdkModulesConfig)")
        args.append("--output=\(output)")
        args.equalsOption("--sdk-bundle-config", sdkBundleConfig)
        args.equalsOption("--sdk-interface-descriptors", sdkInterfaceDescriptors)
        args.append(contentsOf: metadataFiles.flatMap(\.arguments))
        args.flag("--overwrite", overwrite)
        return operation(args.arguments)
    }

    /// `bundletool build-sdk-apks (--sdk-bundle=<asb> | --sdk-archive=<asar>) --output=<apks> --ks=… [options]`
    /// — Build an APK set from an SDK bundle or archive.
    ///
    /// - Parameters:
    ///   - input: The SDK bundle or SDK archive.
    ///   - output: Path for the output `.apks` archive, or the output directory with
    ///     ``BundletoolOutputFormat/directory``.
    ///   - signing: Keystore signing, which this command requires. A
    ///     ``BundletoolPassword/plain(_:)`` password is visible to other local users in the
    ///     process list.
    ///   - versionCode: Pass `--version-code` with the SDK version code.
    ///   - outputFormat: Pass `--output-format`; `nil` keeps bundletool's default, an APK set archive.
    ///   - overwrite: Pass `--overwrite` to replace an existing output file.
    ///   - aapt2: Pass `--aapt2` with the `aapt2` binary to use.
    ///   - verbose: Pass `--verbose` to print extra information.
    public func buildSDKApks(
        _ input: BundletoolSDKInput,
        output: String,
        signing: BundletoolSigning,
        versionCode: Int? = nil,
        outputFormat: BundletoolOutputFormat? = nil,
        overwrite: Bool = false,
        aapt2: String? = nil,
        verbose: Bool = false
    ) -> Self {
        var args = ArgumentList(["build-sdk-apks"])
        args.append(contentsOf: input.arguments)
        args.append("--output=\(output)")
        args.append(contentsOf: signing.arguments)
        args.equalsOption("--version-code", versionCode)
        args.equalsOption("--output-format", outputFormat?.rawValue)
        args.flag("--overwrite", overwrite)
        args.equalsOption("--aapt2", aapt2)
        args.flag("--verbose", verbose)
        return operation(args.arguments)
    }

    /// `bundletool build-sdk-apks-for-app (--sdk-bundle=<asb> | --sdk-archive=<asar>) --app-properties=<json> --output=<apks> [options]`
    /// — Build app-specific split APKs from an SDK, for apps that do not use the SDK runtime.
    ///
    /// - Parameters:
    ///   - input: The SDK bundle or SDK archive.
    ///   - appProperties: The JSON app properties the SDK split inherits.
    ///   - output: Path for the output `.apks` archive, or the output directory with
    ///     ``BundletoolOutputFormat/directory``.
    ///   - outputFormat: Pass `--output-format`; `nil` keeps bundletool's default, an APK set archive.
    ///   - aapt2: Pass `--aapt2` with the `aapt2` binary to use.
    ///   - signing: Keystore signing. `nil` lets bundletool use the debug keystore when it exists.
    ///     A ``BundletoolPassword/plain(_:)`` password is visible to other local users in the
    ///     process list.
    public func buildSDKApksForApp(
        _ input: BundletoolSDKInput,
        appProperties: String,
        output: String,
        outputFormat: BundletoolOutputFormat? = nil,
        aapt2: String? = nil,
        signing: BundletoolSigning? = nil
    ) -> Self {
        var args = ArgumentList(["build-sdk-apks-for-app"])
        args.append(contentsOf: input.arguments)
        args.append("--app-properties=\(appProperties)")
        args.append("--output=\(output)")
        args.equalsOption("--output-format", outputFormat?.rawValue)
        args.equalsOption("--aapt2", aapt2)
        args.append(contentsOf: signing?.arguments ?? [])
        return operation(args.arguments)
    }

    /// `bundletool build-sdk-asar --sdk-bundle=<asb> --apk-signing-key-certificate=<crt> --output=<asar> [--overwrite]`
    /// — Build an SDK archive from an SDK bundle.
    ///
    /// - Parameters:
    ///   - sdkBundle: Path to the `.asb`.
    ///   - apkSigningKeyCertificate: The SDK's APK signing certificate.
    ///   - output: Path for the output `.asar`.
    ///   - overwrite: Pass `--overwrite` to replace an existing output file.
    public func buildSDKAsar(
        sdkBundle: String,
        apkSigningKeyCertificate: String,
        output: String,
        overwrite: Bool = false
    ) -> Self {
        var args = ArgumentList(["build-sdk-asar", "--sdk-bundle=\(sdkBundle)"])
        args.append("--apk-signing-key-certificate=\(apkSigningKeyCertificate)")
        args.append("--output=\(output)")
        args.flag("--overwrite", overwrite)
        return operation(args.arguments)
    }

    // MARK: - Operations: devices

    /// **Mutating**: `bundletool install-apks --apks=<path> [options]` — Install an APK set on a
    /// connected device.
    ///
    /// - Parameters:
    ///   - apks: Path to the `.apks` archive.
    ///   - device: Pass `--device-id` with the target device serial when several are connected.
    ///   - allowDowngrade: Pass `--allow-downgrade` to install over a newer version.
    ///   - allowTestOnly: Pass `--allow-test-only` to install `android:testOnly` APKs.
    ///   - grantRuntimePermissions: Pass `--grant-runtime-permissions` to grant every runtime
    ///     permission at install.
    ///   - adb: Pass `--adb` with the `adb` binary to use.
    ///   - modules: Pass `--modules` with the modules to install, or `["_ALL_"]` for every module.
    ///   - deviceTier: Pass `--device-tier` with the device's tier for tier-targeted APKs.
    ///   - deviceGroups: Pass `--device-groups` with the device's groups for group-targeted modules.
    ///   - countrySet: Pass `--country-set` with the account's country set.
    ///   - additionalLocalTestingFiles: Pass `--additional-local-testing-files` with extra files
    ///     to push to the local testing folder of a set built with `localTesting`.
    ///   - timeoutMillis: Pass `--timeout-millis` with the timeout passed to `adb`.
    public func installApks(
        apks: String,
        device: String? = nil,
        allowDowngrade: Bool = false,
        allowTestOnly: Bool = false,
        grantRuntimePermissions: Bool = false,
        adb: String? = nil,
        modules: [String] = [],
        deviceTier: Int? = nil,
        deviceGroups: [String] = [],
        countrySet: String? = nil,
        additionalLocalTestingFiles: [String] = [],
        timeoutMillis: Int? = nil
    ) -> Self {
        var args = ArgumentList(["install-apks", "--apks=\(apks)"])
        args.equalsOption("--device-id", device)
        args.flag("--allow-downgrade", allowDowngrade)
        args.flag("--allow-test-only", allowTestOnly)
        args.flag("--grant-runtime-permissions", grantRuntimePermissions)
        args.equalsOption("--adb", adb)
        args.equalsOption("--modules", commaList(modules))
        args.equalsOption("--device-tier", deviceTier)
        args.equalsOption("--device-groups", commaList(deviceGroups))
        args.equalsOption("--country-set", countrySet)
        args.equalsOption("--additional-local-testing-files", commaList(additionalLocalTestingFiles))
        args.equalsOption("--timeout-millis", timeoutMillis)
        return operation(args.arguments)
    }

    /// **Mutating**: `bundletool install-multi-apks (--apks=<list> | --apks-zip=<zip>) [options]` —
    /// Install several APK sets atomically.
    ///
    /// - Parameters:
    ///   - source: The `.apks` files, or a ZIP containing them.
    ///   - device: Pass `--device-id` with the target device serial when several are connected.
    ///   - adb: Pass `--adb` with the `adb` binary to use.
    ///   - staged: Pass `--staged` to apply the install on the next reboot.
    ///   - enableRollback: Pass `--enable-rollback` to allow rolling back the whole install.
    ///   - updateOnly: Pass `--update-only` to update installed packages only.
    ///   - allowDowngrade: Pass `--allow-downgrade` to install over a newer version.
    ///   - aapt2: Pass `--aapt2` with the `aapt2` binary to use.
    ///   - timeoutMillis: Pass `--timeout-millis` with the timeout passed to
    ///     `adb install-multi-package`.
    public func installMultiApks(
        _ source: BundletoolMultiApksSource,
        device: String? = nil,
        adb: String? = nil,
        staged: Bool = false,
        enableRollback: Bool = false,
        updateOnly: Bool = false,
        allowDowngrade: Bool = false,
        aapt2: String? = nil,
        timeoutMillis: Int? = nil
    ) -> Self {
        var args = ArgumentList(["install-multi-apks"])
        args.append(contentsOf: source.arguments)
        args.equalsOption("--device-id", device)
        args.equalsOption("--adb", adb)
        args.flag("--staged", staged)
        args.flag("--enable-rollback", enableRollback)
        args.flag("--update-only", updateOnly)
        args.flag("--allow-downgrade", allowDowngrade)
        args.equalsOption("--aapt2", aapt2)
        args.equalsOption("--timeout-millis", timeoutMillis)
        return operation(args.arguments)
    }

    /// `bundletool extract-apks --apks=<path> --device-spec=<json> [options]` — Extract the APKs a
    /// device spec matches from an APK set.
    ///
    /// - Parameters:
    ///   - apks: Path to the `.apks` archive.
    ///   - deviceSpec: The device spec JSON written by ``getDeviceSpec(output:device:overwrite:adb:deviceTier:deviceGroups:countrySet:)``.
    ///   - outputDir: Pass `--output-dir` with the extraction directory; `nil` extracts into a
    ///     temporary directory.
    ///   - modules: Pass `--modules` with the modules to extract, or `["_ALL_"]` for every module.
    ///   - instant: Pass `--instant` to extract the instant APKs instead of the installable ones.
    ///   - includeMetadata: Pass `--include-metadata` to write a `metadata.json` describing the
    ///     extracted APKs.
    public func extractApks(
        apks: String,
        deviceSpec: String,
        outputDir: String? = nil,
        modules: [String] = [],
        instant: Bool = false,
        includeMetadata: Bool = false
    ) -> Self {
        var args = ArgumentList(["extract-apks", "--apks=\(apks)", "--device-spec=\(deviceSpec)"])
        args.equalsOption("--output-dir", outputDir)
        args.equalsOption("--modules", commaList(modules))
        args.flag("--instant", instant)
        args.flag("--include-metadata", includeMetadata)
        return operation(args.arguments)
    }

    /// `bundletool get-device-spec --output=<path> [options]` — Write a connected device's spec to
    /// a JSON file.
    ///
    /// - Parameters:
    ///   - output: Path for the device spec JSON.
    ///   - device: Pass `--device-id` with the device serial when several are connected.
    ///   - overwrite: Pass `--overwrite` to replace an existing output file.
    ///   - adb: Pass `--adb` with the `adb` binary to use.
    ///   - deviceTier: Pass `--device-tier` with the device's tier.
    ///   - deviceGroups: Pass `--device-groups` with the device's groups.
    ///   - countrySet: Pass `--country-set` with the account's country set.
    public func getDeviceSpec(
        output: String,
        device: String? = nil,
        overwrite: Bool = false,
        adb: String? = nil,
        deviceTier: Int? = nil,
        deviceGroups: [String] = [],
        countrySet: String? = nil
    ) -> Self {
        var args = ArgumentList(["get-device-spec", "--output=\(output)"])
        args.equalsOption("--device-id", device)
        args.flag("--overwrite", overwrite)
        args.equalsOption("--adb", adb)
        args.equalsOption("--device-tier", deviceTier)
        args.equalsOption("--device-groups", commaList(deviceGroups))
        args.equalsOption("--country-set", countrySet)
        return operation(args.arguments)
    }

    /// `bundletool print-device-targeting-config --config=<json>` — Print a device targeting
    /// configuration in a readable form.
    public func printDeviceTargetingConfig(config: String) -> Self {
        operation(["print-device-targeting-config", "--config=\(config)"])
    }

    /// `bundletool evaluate-device-targeting-config --config=<json> (--device-properties=<json> | --connected-device) [options]`
    /// — Print the device groups and tier a device falls into under a targeting configuration.
    ///
    /// - Parameters:
    ///   - config: The device targeting configuration JSON.
    ///   - device: The device to evaluate: a device properties JSON or the connected device.
    ///   - countryCode: Pass `--country-code` with the account's ISO 3166 alpha-2 country, to
    ///     derive its country set.
    public func evaluateDeviceTargetingConfig(
        config: String,
        device: BundletoolTargetedDevice,
        countryCode: String? = nil
    ) -> Self {
        var args = ArgumentList(["evaluate-device-targeting-config", "--config=\(config)"])
        args.append(contentsOf: device.arguments)
        args.equalsOption("--country-code", countryCode)
        return operation(args.arguments)
    }

    // MARK: - Operations: inspection

    /// `bundletool validate --bundle=<path>` — Validate an AAB file.
    public func validate(bundle: String) -> Self {
        operation(["validate", "--bundle=\(bundle)"])
    }

    /// `bundletool dump <target> --bundle=<path> [options]` — Print a file or values from an AAB.
    ///
    /// ```swift
    /// let manifest = Bundletool(context: shell).dump(.manifest(xpath: "/manifest/@android:versionCode"), bundle: "app.aab")
    /// ```
    public func dump(_ target: BundletoolDumpTarget, bundle: String) -> Self {
        operation(["dump", target.subcommand, "--bundle=\(bundle)"] + target.options)
    }

    /// `bundletool dump-sdk-bundle <target> --bundle=<path> [options]` — Print a file or values
    /// from an SDK bundle.
    public func dumpSDKBundle(_ target: BundletoolSDKDumpTarget, bundle: String) -> Self {
        operation(["dump-sdk-bundle", target.subcommand, "--bundle=\(bundle)"] + target.options)
    }

    /// `bundletool get-size total --apks=<path> [options]` — Estimate the download size of an APK set.
    ///
    /// - Parameters:
    ///   - apks: Path to the `.apks` archive.
    ///   - deviceSpec: Pass `--device-spec` with a device spec JSON to size for that device.
    ///   - humanReadableSizes: Pass `--human-readable-sizes` to print sizes in KB/MB instead of bytes.
    ///   - modules: Pass `--modules` with the modules to size.
    ///   - instant: Pass `--instant` to size the instant APKs instead of the installable ones.
    ///   - dimensions: Pass `--dimensions` to break the sizes down by these dimensions.
    public func getSize(
        apks: String,
        deviceSpec: String? = nil,
        humanReadableSizes: Bool = false,
        modules: [String] = [],
        instant: Bool = false,
        dimensions: [BundletoolSizeDimension] = []
    ) -> Self {
        var args = ArgumentList(["get-size", "total", "--apks=\(apks)"])
        args.equalsOption("--device-spec", deviceSpec)
        args.flag("--human-readable-sizes", humanReadableSizes)
        args.equalsOption("--modules", commaList(modules))
        args.flag("--instant", instant)
        args.equalsOption("--dimensions", commaList(dimensions.map(\.rawValue)))
        return operation(args.arguments)
    }

    // MARK: - Operations: code transparency

    /// `bundletool add-transparency --bundle=<aab> --output=<path> [mode options]` — Add a code
    /// transparency file to an AAB, or generate one for external signing.
    ///
    /// - Parameters:
    ///   - bundle: Path to the `.aab`.
    ///   - output: Path for the output `.aab`, or the `.jwe` transparency file with
    ///     ``BundletoolTransparencyMode/generateCodeTransparencyFile(transparencyKeyCertificate:)``.
    ///   - mode: What to add, with the inputs that mode requires.
    ///   - allowSharedUserID: Pass `--allow-shared-user-id` to allow a bundle that declares
    ///     `sharedUserId`.
    public func addTransparency(
        bundle: String,
        output: String,
        mode: BundletoolTransparencyMode,
        allowSharedUserID: Bool = false
    ) -> Self {
        var args = ArgumentList(["add-transparency", "--bundle=\(bundle)", "--output=\(output)"])
        args.append(contentsOf: mode.arguments)
        args.flag("--allow-shared-user-id", allowSharedUserID)
        return operation(args.arguments)
    }

    /// `bundletool check-transparency --mode=<mode> [mode options]` — Verify the code transparency
    /// of an installed app, an AAB, or a set of device APKs.
    ///
    /// - Parameters:
    ///   - check: What to verify, with the inputs that mode requires.
    ///   - transparencyKeyCertificate: Pass `--transparency-key-certificate` with the certificate to
    ///     verify the transparency signature against; `nil` prints the certificate fingerprint
    ///     instead.
    public func checkTransparency(_ check: BundletoolTransparencyCheck, transparencyKeyCertificate: String? = nil) -> Self {
        var args = ArgumentList(["check-transparency"])
        args.append(contentsOf: check.arguments)
        args.equalsOption("--transparency-key-certificate", transparencyKeyCertificate)
        return operation(args.arguments)
    }

    // MARK: - Operations: information

    /// `bundletool version` — Report the bundletool version.
    public func version() -> Self {
        operation(["version"])
    }

    /// `bundletool help [<command>]` — Print the command list, or one command's flags.
    public func help(_ command: String? = nil) -> Self {
        operation(["help"] + (command.map { [$0] } ?? []))
    }

    // MARK: - Private

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// `values` joined with commas, or `nil` when empty so the flag is left out.
func commaList(_ values: [String]) -> String? {
    values.isEmpty ? nil : values.joined(separator: ",")
}
