import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the Android SDK's `apksigner`, which signs APKs and checks whether their
/// signatures verify on Android.
///
/// `apksigner` ships in `build-tools/<version>/` and is a Java program: it needs a JDK, found
/// through `JAVA_HOME` or `PATH` in the shell context's environment.
///
/// `sign` and `verify` render `apksigner <command> [-v] [options] [--] <apk>`: the APK is always
/// last, after the operation's options and ``trailingArguments(_:)``, because `apksigner` reads
/// options only up to the first non-option argument. When the APK's path starts with `-`, `--`
/// goes before it so `apksigner` does not read it as an option. ``verbose(_:)`` persists across
/// operations and reaches only `sign` and `verify`.
///
/// ```swift
/// let signed = try await ApkSigner(context: shell, buildToolsVersion: "37.0.0")
///     .sign(
///         "app-release-unsigned.apk",
///         signer: .keystore(path: "release.jks", keyAlias: "upload", keystorePassword: .environment("KS_PASS")),
///         out: "app-release.apk"
///     )
///     .run()
/// ```
public struct ApkSigner: RunnableCommandFamily {
    private var spec: CommandSpec
    private var selection: Selection?
    private var isVerbose = false

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `apksigner` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `apksigner` executable. Any value other than the bare name
    ///     `apksigner` (the default) is used unchanged.
    ///   - buildToolsVersion: With the bare default name, looks up
    ///     `build-tools/<buildToolsVersion>/apksigner` in `ANDROID_HOME` or `ANDROID_SDK_ROOT` from
    ///     the shell context's environment. `nil`, or no such file, leaves `apksigner` to `PATH`.
    ///     The wrapper never picks a build-tools version itself.
    public init(context: ShellContext = ShellContext(), executablePath: String = "apksigner", buildToolsVersion: String? = nil) {
        self.spec = CommandSpec(
            executable: Self.resolveExecutable(executablePath, buildToolsVersion: buildToolsVersion, environment: context.environment),
            context: context
        )
    }

    /// Resolves `build-tools/<buildToolsVersion>/apksigner` under `ANDROID_HOME` /
    /// `ANDROID_SDK_ROOT` when `executablePath` is the bare tool name and a version is given,
    /// falling back to `apksigner` on `PATH`.
    static func resolveExecutable(
        _ executablePath: String = "apksigner",
        buildToolsVersion: String?,
        environment: [String: String],
        fileExists: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> String {
        AndroidSDK.resolve(
            executablePath,
            tool: "apksigner",
            relativePaths: buildToolsVersion.map { ["build-tools/\($0)/apksigner"] } ?? [],
            environment: environment,
            fileExists: fileExists
        )
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `apksigner` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `apksigner` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `-v`: verbose output. Rendered right after `sign` or `verify`; ``version()`` and
    /// ``custom(_:)`` do not take it.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    // MARK: - Operations

    /// **Mutating**: `apksigner sign <signer options> [--out <out>] [options] <apk>`: sign an APK,
    /// replacing any existing signatures.
    ///
    /// - Parameters:
    ///   - path: The APK to sign. Without `out`, it is signed in place.
    ///   - signer: The signer's key and certificate. A ``ApkSignerPassword/plain(_:)`` password is
    ///     visible to other local users in the process list; prefer
    ///     ``ApkSignerPassword/environment(_:)``, ``ApkSignerPassword/file(_:)``, or
    ///     ``ApkSignerPassword/stdin``, or leave it `nil` to be prompted.
    ///   - out: Pass `--out` with the file to write the signed APK to.
    ///   - options: Signing options, rendered in order after the signer.
    ///
    /// Further signers (`--next-signer …`) go in ``trailingArguments(_:)``, which render before the
    /// APK.
    public func sign(_ path: String, signer: ApkSignerKey, out: String? = nil, options: [ApkSignerSignOption] = []) -> Self {
        var args = ArgumentList(signer.arguments)
        args.option("--out", out)
        args.append(contentsOf: options.flatMap(\.arguments))
        return select(Selection(name: "sign", options: args.arguments, path: path, takesVerbose: true))
    }

    /// `apksigner verify [--print-certs|--print-certs-pem] [--min-sdk-version <n>] [--max-sdk-version
    /// <n>] [-Werr] <apk>`: check whether an APK's signatures verify on Android. Exits non-zero
    /// when they do not.
    ///
    /// - Parameters:
    ///   - path: The APK to verify.
    ///   - printCerts: Show the signing certificates, as text or with their PEM encoding.
    ///   - minSDKVersion: Pass `--min-sdk-version` with the lowest API level to verify against;
    ///     `nil` uses the manifest's `minSdkVersion`.
    ///   - maxSDKVersion: Pass `--max-sdk-version` with the highest API level to verify against;
    ///     `nil` uses the highest possible.
    ///   - warningsAsErrors: Pass `-Werr` to treat warnings as errors.
    public func verify(
        _ path: String,
        printCerts: ApkSignerPrintCerts? = nil,
        minSDKVersion: Int? = nil,
        maxSDKVersion: Int? = nil,
        warningsAsErrors: Bool = false
    ) -> Self {
        var args = ArgumentList()
        if let printCerts {
            args.append(printCerts.rawValue)
        }
        args.option("--min-sdk-version", minSDKVersion)
        args.option("--max-sdk-version", maxSDKVersion)
        args.flag("-Werr", warningsAsErrors)
        return select(Selection(name: "verify", options: args.arguments, path: path, takesVerbose: true))
    }

    /// `apksigner version`: print the tool's version.
    public func version() -> Self {
        select(Selection(name: "version", options: [], path: nil, takesVerbose: false))
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model (`rotate`, `lineage`, …). `arguments`
    /// replace the current operation and are passed as given; ``verbose(_:)`` does not reach them.
    public func custom(_ arguments: [String]) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.selection = nil
        }
    }

    /// Sets raw arguments placed after the selected operation's own options and before its APK,
    /// replacing earlier ones, for a flag this wrapper does not model (`--next-signer`,
    /// `--ks-provider-class`, …). Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `apksigner` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            guard let selection else { return }
            var arguments = ArgumentList([selection.name])
            arguments.flag("-v", selection.takesVerbose && isVerbose)
            arguments.append(contentsOf: selection.options)
            arguments.append(contentsOf: built.trailingArguments)
            if let path = selection.path {
                arguments.flag("--", path.hasPrefix("-"))
                arguments.append(path)
            }
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ selection: Selection) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.selection = selection
        }
    }

    /// A modelled `apksigner` command: its name, its own options, and the APK that ends it.
    private struct Selection: Sendable {
        var name: String
        var options: [String]
        var path: String?
        var takesVerbose: Bool
    }
}

/// A password source for `apksigner --ks-pass` / `--key-pass`.
public enum ApkSignerPassword: Sendable, Equatable, Hashable {
    /// The password in the named environment variable: `env:<name>`.
    case environment(String)
    /// The first line of a file: `file:<path>`.
    case file(String)
    /// A line read from standard input: `stdin`.
    case stdin
    /// The password itself: `pass:<password>`. Other local users can read it from the process list.
    case plain(String)

    /// The value `apksigner` expects after `--ks-pass` / `--key-pass`.
    public var argumentValue: String {
        switch self {
        case .environment(let name): "env:\(name)"
        case .file(let path): "file:\(path)"
        case .stdin: "stdin"
        case .plain(let password): "pass:\(password)"
        }
    }
}

/// The private key and certificate of one `apksigner sign` signer.
public enum ApkSignerKey: Sendable, Equatable, Hashable {
    /// A Java keystore: `--ks <path> [--ks-key-alias <alias>] [--ks-pass <password>] [--key-pass
    /// <password>] [--ks-type <type>]`.
    ///
    /// `path` is the keystore file, or `NONE` for a keystore that needs no file (some PKCS #11
    /// keystores). `keyAlias` is required when the keystore holds several keys. A `nil`
    /// `keystorePassword` makes `apksigner` prompt for it; a `nil` `keyPassword` makes it try the
    /// keystore password first. `type` is the keystore type, e.g. `PKCS12`.
    case keystore(
        path: String,
        keyAlias: String? = nil,
        keystorePassword: ApkSignerPassword? = nil,
        keyPassword: ApkSignerPassword? = nil,
        type: String? = nil
    )
    /// A PKCS #8 DER private key file and an X.509 PEM or DER certificate file: `--key <key> --cert
    /// <cert> [--key-pass <password>]`. A `nil` key password prompts only when the key needs one.
    case keyAndCertificate(key: String, cert: String, keyPassword: ApkSignerPassword? = nil)

    /// The arguments this signer renders.
    public var arguments: [String] {
        var args = ArgumentList()
        switch self {
        case .keystore(let path, let keyAlias, let keystorePassword, let keyPassword, let type):
            args.option("--ks", path)
            args.option("--ks-key-alias", keyAlias)
            args.option("--ks-pass", keystorePassword?.argumentValue)
            args.option("--key-pass", keyPassword?.argumentValue)
            args.option("--ks-type", type)
        case .keyAndCertificate(let key, let cert, let keyPassword):
            args.option("--key", key)
            args.option("--cert", cert)
            args.option("--key-pass", keyPassword?.argumentValue)
        }
        return args.arguments
    }
}

/// How `apksigner verify` shows the signing certificates.
public enum ApkSignerPrintCerts: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--print-certs`: information about each certificate.
    case text = "--print-certs"
    /// `--print-certs-pem`: the information plus each certificate's PEM encoding.
    case pem = "--print-certs-pem"
}

/// A typed `apksigner sign` option and its raw arguments.
///
/// Boolean options render `--<name> true|false`, which `apksigner` reads as the option's value.
public struct ApkSignerSignOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--v1-signing-enabled true|false`: JAR signing (v1 scheme). By default it follows the min
    /// and max SDK versions.
    public static func v1SigningEnabled(_ enabled: Bool) -> Self { Self("--v1-signing-enabled", String(enabled)) }
    /// `--v2-signing-enabled true|false`: APK Signature Scheme v2.
    public static func v2SigningEnabled(_ enabled: Bool) -> Self { Self("--v2-signing-enabled", String(enabled)) }
    /// `--v3-signing-enabled true|false`: APK Signature Scheme v3.
    public static func v3SigningEnabled(_ enabled: Bool) -> Self { Self("--v3-signing-enabled", String(enabled)) }
    /// `--v4-signing-enabled true|false`: APK Signature Scheme v4.
    public static func v4SigningEnabled(_ enabled: Bool) -> Self { Self("--v4-signing-enabled", String(enabled)) }
    /// `--min-sdk-version <level>`: the lowest API level the signatures must verify on.
    public static func minSDKVersion(_ level: Int) -> Self { Self("--min-sdk-version", String(level)) }
    /// `--max-sdk-version <level>`: the highest API level the signatures must verify on.
    public static func maxSDKVersion(_ level: Int) -> Self { Self("--max-sdk-version", String(level)) }
    /// `--rotation-min-sdk-version <level>`: the lowest API level that uses the rotated signing key.
    public static func rotationMinSDKVersion(_ level: Int) -> Self { Self("--rotation-min-sdk-version", String(level)) }
    /// `--rotation-targets-dev-release`: the rotation minimum SDK version targets a platform
    /// release under development.
    public static let rotationTargetsDevRelease = Self("--rotation-targets-dev-release")
    /// `--align-file-size`: pad the APK to a multiple of 4 KB.
    public static let alignFileSize = Self("--align-file-size")
    /// `--alignment-preserved true|false`: keep the APK's existing alignment.
    public static func alignmentPreserved(_ enabled: Bool) -> Self { Self("--alignment-preserved", String(enabled)) }
    /// `--lib-page-alignment <bytes>`: page alignment for native libraries; the tool's default is
    /// 16384.
    public static func libPageAlignment(_ bytes: Int) -> Self { Self("--lib-page-alignment", String(bytes)) }
    /// `--lineage <path>`: the signing certificate lineage for key rotation.
    public static func lineage(_ path: String) -> Self { Self("--lineage", path) }
    /// `--debuggable-apk-permitted true|false`: whether to sign an APK marked
    /// `android:debuggable="true"`.
    public static func debuggableAPKPermitted(_ permitted: Bool) -> Self { Self("--debuggable-apk-permitted", String(permitted)) }
    /// `--verity-enabled true|false`: the verity signature algorithm for the v2 and v3 schemes.
    public static func verityEnabled(_ enabled: Bool) -> Self { Self("--verity-enabled", String(enabled)) }
    /// `--force-stamp-overwrite true|false`: overwrite an existing source stamp.
    public static func forceStampOverwrite(_ enabled: Bool) -> Self { Self("--force-stamp-overwrite", String(enabled)) }
    /// `--deterministic-dsa-signing true|false`: deterministic DSA signatures (RFC 6979).
    public static func deterministicDSASigning(_ enabled: Bool) -> Self { Self("--deterministic-dsa-signing", String(enabled)) }
    /// `--append-signature`: add this signature to the APK's existing ones instead of replacing them.
    public static let appendSignature = Self("--append-signature")
}
