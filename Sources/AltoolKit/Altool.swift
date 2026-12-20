import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `altool`, Apple's command-line client for App Store Connect: uploads and
/// validates builds, manages asset packs and App Store text, and reports build status.
///
/// Every `altool` operation is a long flag (`--upload-package`, `--build-status`). `command()`
/// renders that flag and the operation's own arguments, then the authentication, the provider, the
/// common options, and finally the ``trailingArguments(_:)``, the order altool's help lists them in.
///
/// The authentication (``authentication(_:)``, ``providerPublicID(_:)``) and the common options
/// (``outputFormat(_:)``, ``showProgress(_:)``, ``verbose(_:)``, ``cdTempDir(_:)``) are
/// configuration: they stay in place when another operation is selected, in either call order.
/// ``storePasswordInKeychainItem(_:username:password:storage:)`` and
/// ``generateJWT(apiKey:apiIssuer:privateKey:storage:)`` take their values as parameters and receive
/// none of them, as their usage lines show.
///
/// Every operation except those two contacts App Store Connect.
///
/// altool reads a value that starts with `-` as a flag, and has neither a `--` to end its options
/// nor a `--name=value` form that escapes one. Pass a file whose name starts with a dash as
/// `./-name`.
///
/// ```swift
/// let upload = try await Altool(context: shell)
///     .authentication(.apiKey("KEY1234567", apiIssuer: "issuer-uuid", privateKey: .p8File("AuthKey.p8")))
///     .outputFormat(.json)
///     .uploadPackage("build/ExampleApp.ipa", wait: true)
///     .run()
/// ```
public struct Altool: RunnableCommandFamily {
    private var spec: CommandSpec
    private var authenticationValue: AltoolAuthentication?
    private var providerPublicIDValue: String?
    private var outputFormatValue: AltoolOutputFormat?
    private var showProgressEnabled = false
    private var verboseEnabled = false
    private var cdTempDirValue: String?
    private var scope: OptionScope = .service

    /// Which configured options an operation receives.
    private enum OptionScope: Sendable {
        /// Authentication, provider, and the common options.
        case service
        /// Authentication and the common options; the operation names its own provider.
        case serviceWithOwnProvider
        /// None: the keychain and JWT helpers take their values as parameters.
        case noOptions
    }

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `altool` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `altool` is started; by default `xcrun altool`. `.direct(path:)` runs the
    ///     executable that `xcrun --find altool` reports.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "altool"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `altool` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `altool` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// How the App Store Connect operations authenticate; `nil` removes it.
    ///
    /// A password or private key passed as plain text is visible to other local users in the process
    /// list. Prefer ``AltoolPassword/keychainItem(_:)``, ``AltoolPassword/environment(_:)``, or
    /// ``AltoolPrivateKey/p8File(_:)``.
    public func authentication(_ authentication: AltoolAuthentication?) -> Self {
        modified(self) { $0.authenticationValue = authentication }
    }

    /// `--provider-public-id <id>`: the provider to act for, required when the account belongs to
    /// several (``listProviders(legacy:)`` lists them); `nil` removes it.
    ///
    /// ``listApps(providerPublicID:filter:)`` names its own provider, so this is not rendered there.
    public func providerPublicID(_ id: String?) -> Self {
        modified(self) { $0.providerPublicIDValue = id }
    }

    /// `--output-format <format>`; `nil` removes it and leaves altool's default, `normal`.
    public func outputFormat(_ format: AltoolOutputFormat?) -> Self {
        modified(self) { $0.outputFormatValue = format }
    }

    /// `--show-progress`: progress during the operation.
    public func showProgress(_ enabled: Bool = true) -> Self {
        modified(self) { $0.showProgressEnabled = enabled }
    }

    /// `--verbose`: detailed logging.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.verboseEnabled = enabled }
    }

    /// `-CDTempDir <directory>`: the directory for upload chunks and intermediate files, instead of
    /// the system temporary directory; `nil` removes it.
    public func cdTempDir(_ path: String?) -> Self {
        modified(self) { $0.cdTempDirValue = path }
    }

    // MARK: - App upload and validation

    /// **Mutating**: `altool --upload-package <path> [--wait] [--transport <method> --throttle
    /// <kbps>]`: uploads an app archive to App Store Connect.
    ///
    /// - Parameters:
    ///   - path: The `.ipa` or `.pkg` to upload.
    ///   - wait: Wait for processing to finish before returning its status (`--wait`).
    ///   - transport: Upload over UDP with Aspera or Signiant instead of the default; needs
    ///     iTMSTransporter from the Transporter app.
    public func uploadPackage(_ path: String, wait: Bool = false, transport: AltoolTransport? = nil) -> Self {
        var values = ArgumentList(["--upload-package", path])
        values.flag("--wait", wait)
        values.append(contentsOf: transport?.arguments ?? [])
        return select(values.arguments)
    }

    /// **Mutating**: `altool --upload-app -f <path>`: uploads an app to App Store Connect.
    ///
    /// - Parameter path: The `.ipa` or `.pkg` to upload.
    public func uploadApp(_ path: String) -> Self {
        select(["--upload-app", "-f", path])
    }

    /// `altool --validate-app <path> [--transport <method> --throttle <kbps>]`: validates an app
    /// archive for the App Store.
    ///
    /// - Parameters:
    ///   - path: The `.ipa` or `.pkg` to validate.
    ///   - transport: Upload over UDP with Aspera or Signiant instead of the default; needs
    ///     iTMSTransporter from the Transporter app.
    public func validateApp(_ path: String, transport: AltoolTransport? = nil) -> Self {
        select(["--validate-app", path] + (transport?.arguments ?? []))
    }

    // MARK: - Asset packs

    /// **Mutating**: `altool --upload-asset-pack <path> --apple-id <id> [--wait]`: uploads an asset
    /// pack (`.aar`) for an app.
    ///
    /// - Parameters:
    ///   - path: The `.aar` asset pack.
    ///   - appleID: The app's Apple ID in App Store Connect.
    ///   - wait: Wait for the `READY` or `FAILED` status before returning (`--wait`).
    public func uploadAssetPack(_ path: String, appleID: String, wait: Bool = false) -> Self {
        var values = ArgumentList(["--upload-asset-pack", path])
        values.option("--apple-id", appleID)
        values.flag("--wait", wait)
        return select(values.arguments)
    }

    /// `altool --asset-pack-status <query>`: the processing status of an asset pack version.
    ///
    /// - Parameter query: Which asset pack version to report on.
    public func assetPackStatus(_ query: AltoolAssetPackQuery) -> Self {
        select(["--asset-pack-status"] + query.arguments)
    }

    /// `altool --list-asset-packs --apple-id <id>`: the asset packs of an app.
    ///
    /// - Parameter appleID: The app's Apple ID in App Store Connect.
    public func listAssetPacks(appleID: String) -> Self {
        select(["--list-asset-packs", "--apple-id", appleID])
    }

    /// `altool --list-asset-pack-versions --apple-id <id> --asset-pack-identifier <identifier>`: the
    /// versions of one asset pack.
    ///
    /// - Parameters:
    ///   - appleID: The app's Apple ID in App Store Connect.
    ///   - assetPackIdentifier: The asset pack's developer name.
    public func listAssetPackVersions(appleID: String, assetPackIdentifier: String) -> Self {
        select(["--list-asset-pack-versions", "--apple-id", appleID, "--asset-pack-identifier", assetPackIdentifier])
    }

    // MARK: - Apps and providers

    /// `altool --list-apps --provider-public-id <id> [<filters>]`: the apps of a provider.
    ///
    /// ``providerPublicID(_:)`` is not rendered here; `providerPublicID` takes its place.
    ///
    /// - Parameters:
    ///   - providerPublicID: The provider whose apps to list.
    ///   - filter: Narrows the list; the default filters nothing.
    public func listApps(providerPublicID: String, filter: AltoolAppFilter = AltoolAppFilter()) -> Self {
        select(["--list-apps", "--provider-public-id", providerPublicID] + filter.arguments, scope: .serviceWithOwnProvider)
    }

    /// `altool --list-providers [--legacy]`: the providers the account belongs to.
    ///
    /// - Parameter legacy: Print the legacy format (`--legacy`).
    public func listProviders(legacy: Bool = false) -> Self {
        select(["--list-providers"] + flag("--legacy", legacy))
    }

    // MARK: - App Store text

    /// `altool --app-store-text|--beta-app-store-text <path> --upload|--download --apple-id <id>
    /// --bundle-short-version-string <version> --platform <platform>`: transfers an app version's
    /// App Store text (description, keywords, and the like). **Mutating** when uploading.
    ///
    /// - Parameters:
    ///   - path: The folder the text is read from or written to.
    ///   - transfer: Upload the folder's text or download the current text into it.
    ///   - appleID: The app's Apple ID in App Store Connect.
    ///   - bundleShortVersionString: The app version.
    ///   - platform: The app's platform.
    ///   - beta: Transfer the TestFlight (beta) App Store text (`--beta-app-store-text`) instead.
    public func appStoreText(
        _ path: String,
        transfer: AltoolTextTransfer,
        appleID: String,
        bundleShortVersionString: String,
        platform: AltoolPlatform,
        beta: Bool = false
    ) -> Self {
        var values = ArgumentList([beta ? "--beta-app-store-text" : "--app-store-text", path])
        values.append(contentsOf: transfer.arguments)
        values.option("--apple-id", appleID)
        values.option("--bundle-short-version-string", bundleShortVersionString)
        values.option("--platform", platform.rawValue)
        return select(values.arguments)
    }

    // MARK: - Authentication helpers

    /// **Mutating**: `altool --store-password-in-keychain-item <name> --username <username>
    /// --password <password> [--keychain <path>|--sync]`: saves a password in a keychain item, for
    /// ``AltoolPassword/keychainItem(_:)``.
    ///
    /// The password is visible to other local users in the process list while this runs. No
    /// configured option is rendered.
    ///
    /// - Parameters:
    ///   - name: The keychain item to create.
    ///   - username: The App Store Connect username.
    ///   - password: The password to store.
    ///   - storage: A specific keychain file, or iCloud sync; `nil` uses the default keychain.
    public func storePasswordInKeychainItem(
        _ name: String,
        username: String,
        password: String,
        storage: AltoolKeychainStorage? = nil
    ) -> Self {
        var values = ArgumentList(["--store-password-in-keychain-item", name])
        values.option("--username", username)
        values.option("--password", password)
        values.append(contentsOf: storage?.arguments ?? [])
        return select(values.arguments, scope: .noOptions)
    }

    /// `altool --generate-jwt --api-key <key> --api-issuer <issuer> [--p8-file-path <path>|--auth-string
    /// <key>] [--keychain <path>|--sync]`: generates a JWT for the App Store Connect API.
    ///
    /// No configured option is rendered. A private key passed with ``AltoolPrivateKey/authString(_:)``
    /// is visible to other local users in the process list.
    ///
    /// - Parameters:
    ///   - apiKey: The API key identifier.
    ///   - apiIssuer: The issuer identifier.
    ///   - privateKey: The private key; `nil` lets altool search its default key folders for
    ///     `AuthKey_<apiKey>.p8`.
    ///   - storage: `--keychain <path>` or `--sync`, which the usage line accepts; `nil` passes
    ///     neither.
    public func generateJWT(
        apiKey: String,
        apiIssuer: String,
        privateKey: AltoolPrivateKey? = nil,
        storage: AltoolKeychainStorage? = nil
    ) -> Self {
        var values = ArgumentList(["--generate-jwt"])
        values.option("--api-key", apiKey)
        values.option("--api-issuer", apiIssuer)
        values.append(contentsOf: privateKey?.arguments ?? [])
        values.append(contentsOf: storage?.arguments ?? [])
        return select(values.arguments, scope: .noOptions)
    }

    // MARK: - Status

    /// `altool --build-status <query> [--wait]`: the delivery and App Store Connect processing status
    /// of an uploaded build.
    ///
    /// - Parameters:
    ///   - query: Which build to report on.
    ///   - wait: Wait for processing to finish before returning its status (`--wait`).
    public func buildStatus(_ query: AltoolBuildQuery, wait: Bool = false) -> Self {
        var values = ArgumentList(["--build-status"])
        values.append(contentsOf: query.arguments)
        values.flag("--wait", wait)
        return select(values.arguments)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the authentication, provider, and common options follow them.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments)
    }

    /// Sets raw arguments placed after every other argument, replacing earlier ones, for a flag this
    /// wrapper does not model (`--use-old-altool`). Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `altool` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(built.arguments)
            if scope != .noOptions {
                arguments.append(contentsOf: authenticationValue?.arguments ?? [])
                if scope == .service {
                    arguments.option("--provider-public-id", providerPublicIDValue)
                }
                arguments.option("--output-format", outputFormatValue?.rawValue)
                arguments.flag("--show-progress", showProgressEnabled)
                arguments.flag("--verbose", verboseEnabled)
                arguments.option("-CDTempDir", cdTempDirValue)
            }
            arguments.append(contentsOf: built.trailingArguments)
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ arguments: [String], scope: OptionScope = .service) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.scope = scope
        }
    }
}
