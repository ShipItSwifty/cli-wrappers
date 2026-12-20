import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `xcsigningtool`, which signs an app or framework with a cloud-managed
/// signing certificate.
///
/// `xcsigningtool` rejects a relative path, so every path it takes (the code to sign, an
/// entitlements file, an authentication key) must be absolute; the wrapper passes paths unchanged.
/// It also reads a separate value that starts with `-` as another flag, so every option renders as
/// one `--name=value` argument.
///
/// ```swift
/// let output = try await XCSigningTool(context: shell)
///     .cloudSign(
///         "/tmp/build/ExampleApp.app",
///         certificateSerialNumber: "0123456789ABCDEF",
///         team: "ABCDE12345",
///         authenticationKey: XCSigningToolAuthenticationKey(path: "/tmp/keys/AuthKey.p8", identifier: "KEY1234567")
///     )
///     .run()
/// ```
public struct XCSigningTool: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `xcsigningtool` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `xcsigningtool` is started; by default `xcrun xcsigningtool`. `.direct(path:)` runs the
    ///     executable that `xcrun --find xcsigningtool` reports.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "xcsigningtool"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `xcsigningtool` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `xcsigningtool` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// **Mutating**: `xcsigningtool cloud-sign --path=<path> --certificate-serial-number=<number>
    /// --team=<team> [--entitlements-file-path=<path>] [<authentication key flags>]`: signs `path`
    /// with a managed signing certificate from the team's developer account. Contacts Apple.
    ///
    /// - Parameters:
    ///   - path: The app or framework to sign, as an absolute path; `xcsigningtool` rejects a
    ///     relative one.
    ///   - certificateSerialNumber: The serial number of a managed signing certificate in the
    ///     team's developer account.
    ///   - team: The development team identifier (`--team`).
    ///   - entitlementsFilePath: An entitlements property list to sign with, as an absolute path
    ///     (`--entitlements-file-path`).
    ///   - authenticationKey: An App Store Connect API key to authenticate with; `nil` passes none.
    public func cloudSign(
        _ path: String,
        certificateSerialNumber: String,
        team: String,
        entitlementsFilePath: String? = nil,
        authenticationKey: XCSigningToolAuthenticationKey? = nil
    ) -> Self {
        var values = ArgumentList(["cloud-sign"])
        values.equalsOption("--path", path)
        values.equalsOption("--certificate-serial-number", certificateSerialNumber)
        values.equalsOption("--team", team)
        values.equalsOption("--entitlements-file-path", entitlementsFilePath)
        values.append(contentsOf: authenticationKey?.arguments ?? [])
        return operation(values.arguments)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them. Pass a value that
    /// may start with a dash in the same argument, as `--name=value`.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `xcsigningtool` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// An App Store Connect API key that `xcsigningtool cloud-sign` authenticates with.
public struct XCSigningToolAuthenticationKey: Sendable, Equatable, Hashable {
    /// The private key file, as an absolute path (`--authentication-key-path`).
    public var path: String
    /// The key identifier from App Store Connect (`--authentication-key-identifier`).
    public var identifier: String
    /// The provider identifier from App Store Connect (`--authentication-key-provider-identifier`).
    public var providerIdentifier: String?

    /// Creates an authentication key reference.
    ///
    /// - Parameters:
    ///   - path: The private key file, as an absolute path; `xcsigningtool` rejects a relative one.
    ///   - identifier: The key identifier from App Store Connect.
    ///   - providerIdentifier: The provider identifier from App Store Connect; `nil` passes none.
    public init(path: String, identifier: String, providerIdentifier: String? = nil) {
        self.path = path
        self.identifier = identifier
        self.providerIdentifier = providerIdentifier
    }

    /// `--authentication-key-path=<path> --authentication-key-identifier=<id>
    /// [--authentication-key-provider-identifier=<id>]`.
    public var arguments: [String] {
        var values = ArgumentList()
        values.equalsOption("--authentication-key-path", path)
        values.equalsOption("--authentication-key-identifier", identifier)
        values.equalsOption("--authentication-key-provider-identifier", providerIdentifier)
        return values.arguments
    }
}
