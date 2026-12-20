import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `notarytool`, which submits software to Apple's notary service and reads
/// back the result.
///
/// The service options (``credentials(_:)``, ``outputFormat(_:)``, ``progress(_:)``) are
/// configuration: `submit`, `info`, `wait`, `history`, and `log` accept them, and they stay in place
/// when another operation is selected, in either call order. ``verbose(_:)`` reaches every
/// subcommand. ``storeCredentials(_:source:storage:validate:)`` takes its credentials as
/// parameters and receives only ``verbose(_:)``; ``version()`` receives none of them.
///
/// `command()` renders the subcommand, the configured options, the operation's own flags, the
/// ``trailingArguments(_:)``, and then a `--` and the operation's positionals (the file to submit, a
/// submission identifier, a profile name), as `notarytool help <subcommand>` lists them.
///
/// notarytool reads a separate value that starts with `-` as another flag, so every option with a
/// value renders as one `--name=value` argument, and the `--` keeps a positional that starts with a
/// dash a positional.
///
/// Every operation but ``version()`` and ``storeCredentials(_:source:storage:validate:)`` with
/// `validate: false` contacts Apple's notary service.
///
/// ```swift
/// let result = try await NotaryTool(context: shell)
///     .credentials(.keychainProfile("notary-profile"))
///     .outputFormat(.json)
///     .submit("build/ExampleApp.zip", wait: .timeout(.minutes(30)))
///     .run()
/// ```
public struct NotaryTool: RunnableCommandFamily {
    private var spec: CommandSpec
    private var credentialsValue: NotaryCredentials?
    private var outputFormatValue: NotaryOutputFormat?
    private var progressValue: Bool?
    private var verboseEnabled = false
    private var scope: OptionScope = .service
    /// The selected subcommand, rendered before the configured options.
    private var subcommand: [String] = []
    /// The operation's positionals, rendered after every option and the trailing arguments.
    private var positionals: [String] = []

    /// Which configured options an operation receives.
    private enum OptionScope: Sendable {
        /// Credentials, output format, progress, and verbose.
        case service
        /// Verbose only: `store-credentials` takes its credentials as parameters.
        case storeCredentials
        /// None: `--version`.
        case noOptions
    }

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `notarytool` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `notarytool` is started; by default `xcrun notarytool`. `.direct(path:)` runs the
    ///     executable that `xcrun --find notarytool` reports.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "notarytool"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `notarytool` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `notarytool` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// How the service operations authenticate; `nil` removes it.
    ///
    /// ``NotaryCredentials/keychainProfile(_:keychain:)`` keeps every secret out of argv. An Apple ID
    /// password passed through ``NotaryCredentialSource/appleID(_:teamID:password:)`` is visible to
    /// other local users in the process list.
    public func credentials(_ credentials: NotaryCredentials?) -> Self {
        modified(self) { $0.credentialsValue = credentials }
    }

    /// `--output-format=<format>`; `nil` removes it and leaves notarytool's default, `normal`.
    ///
    /// `json` and `plist` print a single update when the operation ends. `log` always prints JSON,
    /// whatever this is set to.
    public func outputFormat(_ format: NotaryOutputFormat?) -> Self {
        modified(self) { $0.outputFormatValue = format }
    }

    /// `--progress` (`true`) or `--no-progress` (`false`); `nil` leaves notarytool's default, which
    /// shows progress for the `normal` output format only.
    public func progress(_ enabled: Bool?) -> Self {
        modified(self) { $0.progressValue = enabled }
    }

    /// `--verbose`: more logging output. Every subcommand accepts it.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.verboseEnabled = enabled }
    }

    // MARK: - Operations

    /// **Mutating**: `notarytool submit <options> [--wait [--timeout=<duration>]] [--webhook=<url>]
    /// [--s3-acceleration|--no-s3-acceleration] [--force] -- <path>`: uploads an archive to the
    /// notary service.
    ///
    /// - Parameters:
    ///   - path: The archive to submit: a zip, a disk image, or a flat installer package.
    ///   - wait: Wait until processing is complete, optionally with a time limit; `nil` returns once
    ///     the upload finishes (notarytool's default).
    ///   - webhook: A public URL that receives an HTTP notification when processing ends
    ///     (`--webhook`).
    ///   - s3Acceleration: `true` or `false` passes `--s3-acceleration` or `--no-s3-acceleration`;
    ///     `nil` leaves notarytool's default, which uses S3 Transfer Acceleration.
    ///   - force: Upload even when pre-flight validation or other problems are found (`--force`).
    public func submit(
        _ path: String,
        wait: NotaryWait? = nil,
        webhook: String? = nil,
        s3Acceleration: Bool? = nil,
        force: Bool = false
    ) -> Self {
        var values = ArgumentList()
        values.append(contentsOf: wait?.arguments ?? [])
        values.equalsOption("--webhook", webhook)
        values.toggle("s3-acceleration", s3Acceleration)
        values.flag("--force", force)
        return select(["submit"], values.arguments, positionals: [path])
    }

    /// `notarytool info <options> -- <submission-id>`: the status of one submission.
    ///
    /// - Parameter submissionID: The submission identifier (a UUID) that `submit` or `history` reports.
    public func info(_ submissionID: String) -> Self {
        select(["info"], positionals: [submissionID])
    }

    /// `notarytool wait <options> [--timeout=<duration>] -- <submission-id>`: polls until a
    /// submission finishes processing.
    ///
    /// - Parameters:
    ///   - submissionID: The submission identifier (a UUID) that `submit` or `history` reports.
    ///   - timeout: Stop polling after this long (`--timeout`); the service keeps processing.
    public func wait(_ submissionID: String, timeout: NotaryDuration? = nil) -> Self {
        var values = ArgumentList()
        values.equalsOption("--timeout", timeout?.argumentValue)
        return select(["wait"], values.arguments, positionals: [submissionID])
    }

    /// `notarytool history <options>`: the team's previous submissions.
    public func history() -> Self {
        select(["history"])
    }

    /// `notarytool log <options> -- <submission-id> [<output-path>]`: the notarization log of a
    /// completed submission, always as pretty-printed JSON.
    ///
    /// - Parameters:
    ///   - submissionID: The submission identifier (a UUID) that `submit` or `history` reports.
    ///   - outputPath: Where to write the log; `nil` writes it to stdout.
    public func log(_ submissionID: String, outputPath: String? = nil) -> Self {
        select(["log"], positionals: [submissionID] + (outputPath.map { [$0] } ?? []))
    }

    /// **Mutating**: `notarytool store-credentials [<source flags>] [--sync|--keychain=<path>]
    /// [--validate|--no-validate] [-- <profile-name>]`: saves notary credentials to a keychain under
    /// a profile name, for ``NotaryCredentials/keychainProfile(_:keychain:)``.
    ///
    /// notarytool prompts on the terminal for anything left out (the profile name, the credential
    /// source, the password), so pass every value when there is no terminal. The service options
    /// other than ``verbose(_:)`` are not rendered here.
    ///
    /// - Parameters:
    ///   - profileName: The profile to create or update; `nil` prompts for it.
    ///   - source: The credentials to store; `nil` prompts for them.
    ///   - storage: Where to save the profile; `nil` uses the login keychain.
    ///   - validate: `true` or `false` passes `--validate` or `--no-validate`; `nil` leaves
    ///     notarytool's default, which checks the credentials with the notary service first.
    public func storeCredentials(
        _ profileName: String? = nil,
        source: NotaryCredentialSource? = nil,
        storage: NotaryKeychainStorage? = nil,
        validate: Bool? = nil
    ) -> Self {
        var values = ArgumentList()
        values.append(contentsOf: source?.arguments ?? [])
        values.append(contentsOf: storage?.arguments ?? [])
        values.toggle("validate", validate)
        return select(["store-credentials"], values.arguments, positionals: profileName.map { [$0] } ?? [], scope: .storeCredentials)
    }

    /// `notarytool --version`. No configured option is rendered.
    public func version() -> Self {
        select(["--version"], scope: .noOptions)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// the configured service options follow them, and no `--` is added.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own flags and before the `--` that
    /// precedes its positionals, replacing earlier ones, for a flag this wrapper does not model.
    /// Selecting another operation drops them. Pass a value that may start with a dash in the same
    /// argument, as `--name=value`.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `notarytool` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(subcommand)
            switch scope {
            case .service:
                arguments.flag("--verbose", verboseEnabled)
                arguments.append(contentsOf: credentialsValue?.arguments ?? [])
                arguments.equalsOption("--output-format", outputFormatValue?.rawValue)
                arguments.toggle("progress", progressValue)
            case .storeCredentials:
                arguments.flag("--verbose", verboseEnabled)
            case .noOptions:
                break
            }
            arguments.append(contentsOf: built.arguments)
            arguments.append(contentsOf: built.trailingArguments)
            if !positionals.isEmpty {
                arguments.append("--")
                arguments.append(contentsOf: positionals)
            }
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(
        _ subcommand: [String],
        _ arguments: [String] = [],
        positionals: [String] = [],
        scope: OptionScope = .service
    ) -> Self {
        modified(self) {
            $0.subcommand = subcommand
            $0.spec.select(arguments)
            $0.positionals = positionals
            $0.scope = scope
        }
    }
}
