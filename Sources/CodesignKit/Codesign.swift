import Foundation
import SwiftyShell
internal import WrapperSupport

/// An option flag `codesign --options` embeds in a signature. `man codesign` lists these under
/// OPTION FLAGS.
public enum CodesignOptionFlag: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Sets the kill flag when the code starts.
    case kill
    /// Sets the hard flag when the code starts.
    case hard
    /// Marks the code as able to host guest code.
    case host
    /// Makes validation consider certificate expiration.
    case expires
    /// Sets the library validation flag when the code starts.
    case library
    /// Opts into the hardened runtime, which notarization requires.
    case runtime
    /// Marks the signature as made by the linker.
    case linkerSigned = "linker-signed"
}

/// What `codesign --preserve-metadata` reuses from an existing signature when re-signing.
public enum CodesignPreservedMetadata: String, Sendable, Equatable, Hashable, CaseIterable {
    /// The signing identifier.
    case identifier
    /// The entitlements.
    case entitlements
    /// The internal requirements, including any explicit designated requirement.
    case requirements
    /// The option flags.
    case flags
    /// The hardened runtime version.
    case runtime
    /// Existing launch constraints.
    case launchConstraints = "launch-constraints"
    /// Existing library load constraints.
    case libraryConstraints = "library-constraints"
}

/// The representation `codesign --display --entitlements` writes.
public enum CodesignEntitlementsFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// An XML property list (`--xml`).
    case xml
    /// DER (`--der`).
    case der
}

/// A typed wrapper for macOS `codesign`: sign, verify, and inspect app bundles and binaries.
///
/// Every operation ends `codesign`'s options with `--`, so a path that starts with a dash stays a
/// path. Selecting an operation replaces the previous one together with its ``trailingArguments(_:)``.
///
/// ```swift
/// let output = try await Codesign(context: shell).verify("Build/ExampleApp.app", deep: true, strict: true).run()
/// ```
public struct Codesign: RunnableCommandFamily {
    private var spec: CommandSpec
    /// The paths that follow the `--`; `nil` for an operation that adds no separator.
    private var paths: [String]?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `codesign` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "codesign") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `codesign` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `codesign` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// **Mutating**: `codesign [--force] --sign <identity> [<options>] -- <path>`.
    ///
    /// - Parameters:
    ///   - path: The bundle or binary to sign.
    ///   - identity: Certificate name or SHA-1 hash; `-` signs ad hoc.
    ///   - force: Replace an existing signature (`--force`). Without it, signing code that is
    ///     already signed fails.
    ///   - entitlements: Entitlements plist to embed (`--entitlements`).
    ///   - options: Option flags to embed (`--options`), joined with commas; `.runtime` enables the
    ///     hardened runtime that notarization requires.
    ///   - timestamp: `true` requests a secure timestamp (`--timestamp`), `false` disables it
    ///     (`--timestamp=none`), and `nil` leaves codesign's system-specific default.
    ///   - keychain: Only look for the identity in this keychain (`--keychain`).
    ///   - deep: Sign nested code too (`--deep`); deprecated for signing as of macOS 13.
    ///   - preserveMetadata: What to reuse from the existing signature (`--preserve-metadata=`),
    ///     joined with commas. Needs `force`.
    public func sign(
        _ path: String,
        identity: String,
        force: Bool = false,
        entitlements: String? = nil,
        options: [CodesignOptionFlag] = [],
        timestamp: Bool? = nil,
        keychain: String? = nil,
        deep: Bool = false,
        preserveMetadata: [CodesignPreservedMetadata] = []
    ) -> Self {
        var values = ArgumentList()
        values.flag("--force", force)
        values.option("--sign", identity)
        values.option("--entitlements", entitlements)
        if !options.isEmpty {
            values.option("--options", options.map(\.rawValue).joined(separator: ","))
        }
        if let timestamp {
            values.append(timestamp ? "--timestamp" : "--timestamp=none")
        }
        values.option("--keychain", keychain)
        values.flag("--deep", deep)
        if !preserveMetadata.isEmpty {
            values.equalsOption("--preserve-metadata", preserveMetadata.map(\.rawValue).joined(separator: ","))
        }
        return select(values.arguments, paths: [path])
    }

    /// `codesign --verify [--verbose=<level>] [--deep] [--strict] -- <path>`; exits non-zero when the
    /// signature is invalid.
    ///
    /// - Parameters:
    ///   - path: The bundle or binary to verify.
    ///   - deep: Verify nested code too (`--deep`).
    ///   - strict: Apply every additional check (`--strict`).
    ///   - verbose: The verbosity level (`--verbose=<level>`); codesign prints nothing on success
    ///     when `nil`.
    public func verify(_ path: String, deep: Bool = false, strict: Bool = false, verbose: Int? = nil) -> Self {
        var values = ArgumentList(["--verify"])
        values.equalsOption("--verbose", verbose)
        values.flag("--deep", deep)
        values.flag("--strict", strict)
        return select(values.arguments, paths: [path])
    }

    /// `codesign --display [--verbose=<level>] -- <path>`; the signing details are written to stderr.
    ///
    /// - Parameters:
    ///   - path: The bundle or binary to display.
    ///   - verbose: The verbosity level (`--verbose=<level>`); higher levels print more.
    public func display(_ path: String, verbose: Int? = nil) -> Self {
        var values = ArgumentList(["--display"])
        values.equalsOption("--verbose", verbose)
        return select(values.arguments, paths: [path])
    }

    /// `codesign --display --entitlements <output> [--xml|--der] -- <path>`: the embedded
    /// entitlements. Nothing is written when the signature has none.
    ///
    /// - Parameters:
    ///   - path: The bundle or binary to read.
    ///   - output: Where to write them; `-` is standard output.
    ///   - format: XML or DER; `nil` leaves codesign's abstract representation.
    public func entitlements(_ path: String, output: String = "-", format: CodesignEntitlementsFormat? = nil) -> Self {
        var values = ArgumentList(["--display"])
        values.option("--entitlements", output)
        if let format {
            values.append("--\(format.rawValue)")
        }
        return select(values.arguments, paths: [path])
    }

    /// **Mutating**: `codesign --remove-signature -- <path>`.
    public func removeSignature(_ path: String) -> Self {
        select(["--remove-signature"], paths: [path])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation
    /// and are passed as given, with no `--` added.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments, paths: nil)
    }

    /// Sets raw arguments placed after the selected operation's own options, replacing earlier
    /// ones, for a flag this wrapper does not model. Selecting another operation drops them.
    ///
    /// For a modelled operation they go before the `--` that ends `codesign`'s options, so they are
    /// read as options (`--identifier <id>`, `--strict=symlinks`) and never as paths.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `codesign` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(built.arguments)
            arguments.append(contentsOf: built.trailingArguments)
            if let paths {
                arguments.append("--")
                arguments.append(contentsOf: paths)
            }
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ arguments: [String], paths: [String]?) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.paths = paths
        }
    }
}
