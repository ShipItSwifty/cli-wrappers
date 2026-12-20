import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for `bundletool`, the tool for working with Android App Bundles (AABs).
///
/// `bundletool` ships as a JAR run with `java -jar bundletool.jar`, or as a native `bundletool`
/// launcher (for example from Homebrew).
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
    /// flag this wrapper does not model (`--adb=<path>`, `--modules=<list>`, …). Selecting another
    /// operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    // MARK: - Operations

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
    ///   - output: Path for the output `.apks` archive.
    ///   - mode: Which APKs to generate. The default, ``BundletoolBuildMode/default``, passes nothing.
    ///   - signing: Keystore signing. `nil` lets bundletool use the debug keystore when it exists.
    ///     A ``BundletoolPassword/plain(_:)`` password is visible to other local users in the
    ///     process list; prefer ``BundletoolPassword/file(_:)`` or leave it `nil` to be prompted.
    ///   - overwrite: Pass `--overwrite` to replace an existing output file.
    ///   - localTesting: Pass `--local-testing` to build the set in local testing mode.
    public func buildApks(
        bundle: String,
        output: String,
        mode: BundletoolBuildMode = .default,
        signing: BundletoolSigning? = nil,
        overwrite: Bool = false,
        localTesting: Bool = false
    ) -> Self {
        var args = ArgumentList(["build-apks", "--bundle=\(bundle)", "--output=\(output)"])
        args.append(contentsOf: mode.arguments)
        args.append(contentsOf: signing?.arguments ?? [])
        args.flag("--overwrite", overwrite)
        args.flag("--local-testing", localTesting)
        return operation(args.arguments)
    }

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
    public func installApks(
        apks: String,
        device: String? = nil,
        allowDowngrade: Bool = false,
        allowTestOnly: Bool = false,
        grantRuntimePermissions: Bool = false
    ) -> Self {
        var args = ArgumentList(["install-apks", "--apks=\(apks)"])
        args.equalsOption("--device-id", device)
        args.flag("--allow-downgrade", allowDowngrade)
        args.flag("--allow-test-only", allowTestOnly)
        args.flag("--grant-runtime-permissions", grantRuntimePermissions)
        return operation(args.arguments)
    }

    /// `bundletool validate --bundle=<path>` — Validate an AAB file.
    public func validate(bundle: String) -> Self {
        operation(["validate", "--bundle=\(bundle)"])
    }

    /// `bundletool get-device-spec --output=<path> [--device-id=<serial>] [--overwrite]` — Write a
    /// connected device's spec to a JSON file.
    ///
    /// - Parameters:
    ///   - output: Path for the device spec JSON.
    ///   - device: Pass `--device-id` with the device serial when several are connected.
    ///   - overwrite: Pass `--overwrite` to replace an existing output file.
    public func getDeviceSpec(output: String, device: String? = nil, overwrite: Bool = false) -> Self {
        var args = ArgumentList(["get-device-spec", "--output=\(output)"])
        args.equalsOption("--device-id", device)
        args.flag("--overwrite", overwrite)
        return operation(args.arguments)
    }

    /// `bundletool get-size total --apks=<path> [options]` — Estimate the download size of an APK set.
    ///
    /// - Parameters:
    ///   - apks: Path to the `.apks` archive.
    ///   - deviceSpec: Pass `--device-spec` with a device spec JSON to size for that device.
    ///   - humanReadableSizes: Pass `--human-readable-sizes` to print sizes in KB/MB instead of bytes.
    public func getSize(apks: String, deviceSpec: String? = nil, humanReadableSizes: Bool = false) -> Self {
        var args = ArgumentList(["get-size", "total", "--apks=\(apks)"])
        args.equalsOption("--device-spec", deviceSpec)
        args.flag("--human-readable-sizes", humanReadableSizes)
        return operation(args.arguments)
    }

    /// `bundletool version` — Report the bundletool version.
    public func version() -> Self {
        operation(["version"])
    }

    // MARK: - Private

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// A keystore or key password source for ``BundletoolSigning``.
public enum BundletoolPassword: Sendable, Equatable, Hashable {
    /// The password itself, passed as `pass:<value>`. Other local users can read it from the
    /// process list.
    case plain(String)
    /// A file whose first line is the password, passed as `file:<path>`.
    case file(String)

    /// The value bundletool expects after `--ks-pass=` / `--key-pass=`.
    public var argumentValue: String {
        switch self {
        case .plain(let value): "pass:\(value)"
        case .file(let path): "file:\(path)"
        }
    }
}

/// Keystore signing for ``Bundletool/buildApks(bundle:output:mode:signing:overwrite:localTesting:)``.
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

/// Which APKs `bundletool build-apks` generates.
///
/// Device targeting is part of the mode because bundletool only accepts it with some modes:
/// `--connected-device` with the default mode, and `--device-spec` with the default mode or (where
/// it is required) `system`.
public enum BundletoolBuildMode: Sendable, Equatable, Hashable {
    /// Split, standalone, and instant APKs for every device: bundletool's default, passes nothing.
    case `default`
    /// APKs optimized for the connected device: `--connected-device [--device-id=<serial>]`.
    case connectedDevice(device: String? = nil)
    /// APKs optimized for a spec written by `get-device-spec`: `--device-spec=<path>`.
    case deviceSpec(String)
    /// A single universal APK: `--mode=universal`.
    case universal
    /// APKs for a system image: `--mode=system --device-spec=<path>`.
    case system(deviceSpec: String)
    /// `--mode=persistent`.
    case persistent
    /// APKs for instant-app delivery: `--mode=instant`.
    case instant
    /// The archived APK: `--mode=archive`.
    case archive

    /// The arguments this mode renders.
    public var arguments: [String] {
        switch self {
        case .default:
            []
        case .connectedDevice(let device):
            ["--connected-device"] + equalsOption("--device-id", device)
        case .deviceSpec(let path):
            ["--device-spec=\(path)"]
        case .universal:
            ["--mode=universal"]
        case .system(let deviceSpec):
            ["--mode=system", "--device-spec=\(deviceSpec)"]
        case .persistent:
            ["--mode=persistent"]
        case .instant:
            ["--mode=instant"]
        case .archive:
            ["--mode=archive"]
        }
    }
}
