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

/// Where `codesign --display --entitlements` writes the embedded entitlements, and in which
/// representation. Nothing is written when the signature has none.
public enum CodesignEntitlementsOutput: Sendable, Equatable, Hashable {
    /// `--entitlements - [--xml|--der]`: standard output.
    ///
    /// - Parameter format: XML or DER; `nil` leaves codesign's abstract representation.
    case standardOutput(format: CodesignEntitlementsFormat? = nil)
    /// `--entitlements <path> [--xml|--der]`: a file.
    ///
    /// - Parameters:
    ///   - path: The file to write.
    ///   - format: XML or DER; `nil` leaves codesign's abstract representation.
    case file(String, format: CodesignEntitlementsFormat? = nil)

    /// The arguments this destination renders.
    public var arguments: [String] {
        switch self {
        case .standardOutput(let format):
            ["--entitlements", "-"] + (format.map { ["--\($0.rawValue)"] } ?? [])
        case .file(let path, let format):
            ["--entitlements", path] + (format.map { ["--\($0.rawValue)"] } ?? [])
        }
    }
}

/// Where `codesign` writes a list or text it produces, for `--requirements` while displaying and
/// `--file-list`.
public enum CodesignOutputDestination: Sendable, Equatable, Hashable {
    /// `-`: standard output.
    case standardOutput
    /// A file. `--file-list` appends to it; `--requirements` replaces it.
    case file(String)

    /// The value `codesign` reads.
    public var rawValue: String {
        switch self {
        case .standardOutput: "-"
        case .file(let path): path
        }
    }
}

/// Whether and how `codesign --sign` timestamps a signature.
public enum CodesignTimestamp: Sendable, Equatable, Hashable {
    /// `--timestamp`: use Apple's default timestamp server.
    case defaultServer
    /// `--timestamp=<url>`: use the timestamp authority at this URL.
    case server(String)
    /// `--timestamp=none`: do not timestamp.
    case disabled

    /// The arguments this choice renders.
    public var arguments: [String] {
        switch self {
        case .defaultServer: ["--timestamp"]
        case .server(let url): ["--timestamp=\(url)"]
        case .disabled: ["--timestamp=none"]
        }
    }
}

/// An additional check `codesign --verify --strict` applies. `man codesign` lists these.
public enum CodesignStrictCheck: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Symbolic links inside the bundle must point to sealed files inside it.
    case symlinks
    /// No resource forks, Finder attributes, or similar sideband data.
    case sideband
    /// Every check, including ones later versions add; the same as plain `--strict`.
    case all
}

/// A code requirement for `codesign --requirements` and `--test-requirement`, in one of the forms
/// `man codesign` lists under SPECIFYING REQUIREMENTS.
public enum CodesignRequirement: Sendable, Equatable, Hashable {
    /// A file with compiled requirements or requirement source. A path that starts with `=` is
    /// read as ``source(_:)``.
    case file(String)
    /// `-`: read the requirements from standard input.
    case standardInput
    /// `=<text>`: literal requirement source text, such as
    /// `designated => anchor apple generic and identifier "com.example.app"`.
    case source(String)

    /// The value `codesign` reads.
    public var rawValue: String {
        switch self {
        case .file(let path): path
        case .standardInput: "-"
        case .source(let text): "=\(text)"
        }
    }
}

/// The Mach-O architectures `codesign --verify` checks.
public enum CodesignArchitecture: Sendable, Equatable, Hashable {
    /// `--all-architectures`: every architecture, separately; `codesign`'s default for verification.
    case all
    /// `--architecture <name>`: one architecture, by name (`arm64`) or number.
    case named(String)

    /// The arguments this choice renders.
    public var arguments: [String] {
        switch self {
        case .all: ["--all-architectures"]
        case .named(let name): ["--architecture", name]
        }
    }
}

/// A typed wrapper for macOS `codesign`: sign, verify, and inspect app bundles and binaries.
///
/// Every operation that takes paths or process IDs ends `codesign`'s options with `--`, so a path
/// that starts with a dash stays a path. Selecting an operation replaces the previous one together
/// with its ``trailingArguments(_:)``. `verbose:` is the last parameter of every operation that
/// takes it.
///
/// ```swift
/// let output = try await Codesign(context: shell).verify("Build/ExampleApp.app", deep: true, strict: [.all]).run()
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
    ///   - identifier: The signing identifier to embed (`--identifier`); codesign derives one from
    ///     the Info.plist or file name when `nil`.
    ///   - prefix: Prefix for a derived identifier that has no dot (`--prefix`).
    ///   - requirements: Internal requirements to embed (`--requirements`).
    ///   - entitlements: Entitlements plist to embed (`--entitlements`).
    ///   - options: Option flags to embed (`--options`), joined with commas; `.runtime` enables the
    ///     hardened runtime that notarization requires.
    ///   - runtimeVersion: The hardened runtime version to record (`--runtime-version`).
    ///   - timestamp: The timestamp to request (`--timestamp`); `nil` leaves codesign's
    ///     system-specific default.
    ///   - keychain: Only look for the identity in this keychain (`--keychain`).
    ///   - deep: Sign nested code too (`--deep`); deprecated for signing as of macOS 13.
    ///   - preserveMetadata: What to reuse from the existing signature (`--preserve-metadata=`),
    ///     joined with commas. Needs `force`.
    ///   - detached: Write a detached signature to this file instead of changing the code
    ///     (`--detached`).
    ///   - pageSize: The signing granularity in bytes, a power of two; `0` signs the code as one page
    ///     (`--pagesize`).
    ///   - bundleVersion: The version of a versioned bundle to sign (`--bundle-version`).
    ///   - fileList: Where to append the paths of files signing may have changed (`--file-list`).
    ///   - generateEntitlementDER: Embed the entitlements as DER as well as XML
    ///     (`--generate-entitlement-der`), the default as of macOS 12.
    ///   - forceLibraryEntitlements: Embed the entitlements in library signatures too
    ///     (`--force-library-entitlements`).
    ///   - launchConstraintSelf: A launch constraint plist for this executable
    ///     (`--launch-constraint-self`).
    ///   - launchConstraintParent: A launch constraint plist for its parent
    ///     (`--launch-constraint-parent`).
    ///   - launchConstraintResponsible: A launch constraint plist for its responsible process
    ///     (`--launch-constraint-responsible`).
    ///   - libraryConstraint: A constraint plist for the libraries it may load
    ///     (`--library-constraint`).
    ///   - enforceConstraintValidity: Fail when a supplied constraint is not valid on this macOS
    ///     version (`--enforce-constraint-validity`).
    ///   - outputDetachedCertificates: With hybrid post-quantum signatures, write the certificate
    ///     chain to this file instead of embedding it (`--output-detached-certificates`).
    ///   - keepRootDetachedCertificates: Include the root certificate in that file
    ///     (`--keep-root-detached-certificates`).
    ///   - stripDisallowedXattrs: Strip extended attributes that interfere with signing
    ///     (`--strip-disallowed-xattrs`).
    ///   - singleThreadedSigning: Build the resource seal on one thread
    ///     (`--single-threaded-signing`).
    ///   - dryRun: Do everything but write the signature (`--dryrun`).
    ///   - verbose: The verbosity level (`--verbose=<level>`).
    public func sign(
        _ path: String,
        identity: String,
        force: Bool = false,
        identifier: String? = nil,
        prefix: String? = nil,
        requirements: CodesignRequirement? = nil,
        entitlements: String? = nil,
        options: [CodesignOptionFlag] = [],
        runtimeVersion: String? = nil,
        timestamp: CodesignTimestamp? = nil,
        keychain: String? = nil,
        deep: Bool = false,
        preserveMetadata: [CodesignPreservedMetadata] = [],
        detached: String? = nil,
        pageSize: Int? = nil,
        bundleVersion: String? = nil,
        fileList: CodesignOutputDestination? = nil,
        generateEntitlementDER: Bool = false,
        forceLibraryEntitlements: Bool = false,
        launchConstraintSelf: String? = nil,
        launchConstraintParent: String? = nil,
        launchConstraintResponsible: String? = nil,
        libraryConstraint: String? = nil,
        enforceConstraintValidity: Bool = false,
        outputDetachedCertificates: String? = nil,
        keepRootDetachedCertificates: Bool = false,
        stripDisallowedXattrs: Bool = false,
        singleThreadedSigning: Bool = false,
        dryRun: Bool = false,
        verbose: Int? = nil
    ) -> Self {
        var values = ArgumentList()
        values.flag("--force", force)
        values.option("--sign", identity)
        values.option("--identifier", identifier)
        values.option("--prefix", prefix)
        values.option("--requirements", requirements?.rawValue)
        values.option("--entitlements", entitlements)
        if !options.isEmpty {
            values.option("--options", options.map(\.rawValue).joined(separator: ","))
        }
        values.option("--runtime-version", runtimeVersion)
        values.append(contentsOf: timestamp?.arguments ?? [])
        values.option("--keychain", keychain)
        values.flag("--deep", deep)
        if !preserveMetadata.isEmpty {
            values.equalsOption("--preserve-metadata", preserveMetadata.map(\.rawValue).joined(separator: ","))
        }
        values.option("--detached", detached)
        values.option("--pagesize", pageSize)
        values.option("--bundle-version", bundleVersion)
        values.option("--file-list", fileList?.rawValue)
        values.flag("--generate-entitlement-der", generateEntitlementDER)
        values.flag("--force-library-entitlements", forceLibraryEntitlements)
        values.option("--launch-constraint-self", launchConstraintSelf)
        values.option("--launch-constraint-parent", launchConstraintParent)
        values.option("--launch-constraint-responsible", launchConstraintResponsible)
        values.option("--library-constraint", libraryConstraint)
        values.flag("--enforce-constraint-validity", enforceConstraintValidity)
        values.option("--output-detached-certificates", outputDetachedCertificates)
        values.flag("--keep-root-detached-certificates", keepRootDetachedCertificates)
        values.flag("--strip-disallowed-xattrs", stripDisallowedXattrs)
        values.flag("--single-threaded-signing", singleThreadedSigning)
        values.flag("--dryrun", dryRun)
        values.equalsOption("--verbose", verbose)
        return select(values.arguments, paths: [path])
    }

    /// `codesign --verify [<options>] -- <path>`; exits non-zero when the signature is invalid, and
    /// with 3 when it is valid but fails `testRequirement`.
    ///
    /// - Parameters:
    ///   - path: The bundle or binary to verify, or `+<pid>` for a running process.
    ///   - deep: Verify nested code too (`--deep`).
    ///   - strict: Additional checks (`--strict=<checks>`), joined with commas; `[.all]` applies
    ///     every check.
    ///   - architecture: The Mach-O architectures to verify; codesign verifies every one when `nil`.
    ///   - bundleVersion: The version of a versioned bundle to verify (`--bundle-version`).
    ///   - testRequirement: A requirement the code must also satisfy (`--test-requirement`).
    ///   - detached: A detached signature to verify against, ignoring any embedded one
    ///     (`--detached`).
    ///   - inputDetachedCertificates: Files with detached certificates, one
    ///     `--input-detached-certificates` each.
    ///   - ignoreResources: Do not validate the bundle's resources (`--ignore-resources`).
    ///   - checkNotarization: Force an online notarization check (`--check-notarization`).
    ///   - useSoftwareSigningCert: Validate with the software update policy
    ///     (`--use-software-signing-cert`).
    ///   - signatureSlot: The signature slot to verify, `1` or `2` (`--signature-slot`).
    ///   - verbose: The verbosity level (`--verbose=<level>`); codesign prints nothing on success
    ///     when `nil`.
    public func verify(
        _ path: String,
        deep: Bool = false,
        strict: [CodesignStrictCheck] = [],
        architecture: CodesignArchitecture? = nil,
        bundleVersion: String? = nil,
        testRequirement: CodesignRequirement? = nil,
        detached: String? = nil,
        inputDetachedCertificates: [String] = [],
        ignoreResources: Bool = false,
        checkNotarization: Bool = false,
        useSoftwareSigningCert: Bool = false,
        signatureSlot: Int? = nil,
        verbose: Int? = nil
    ) -> Self {
        var values = ArgumentList(["--verify"])
        values.equalsOption("--verbose", verbose)
        values.flag("--deep", deep)
        if !strict.isEmpty {
            values.equalsOption("--strict", strict.map(\.rawValue).joined(separator: ","))
        }
        values.append(contentsOf: architecture?.arguments ?? [])
        values.option("--bundle-version", bundleVersion)
        values.option("--test-requirement", testRequirement?.rawValue)
        values.option("--detached", detached)
        values.repeated("--input-detached-certificates", inputDetachedCertificates)
        values.flag("--ignore-resources", ignoreResources)
        values.flag("--check-notarization", checkNotarization)
        values.flag("--use-software-signing-cert", useSoftwareSigningCert)
        values.option("--signature-slot", signatureSlot)
        return select(values.arguments, paths: [path])
    }

    /// `codesign --display [<options>] -- <path>`; the signing details are written to stderr, and
    /// the entitlements, when requested, wherever `entitlements` says.
    ///
    /// Every option defaults to codesign's own default and renders nothing then: pass `verbose: 4`
    /// for the `Authority=` and `TeamIdentifier=` lines, and
    /// `entitlements: .standardOutput(format: .xml)` for the entitlements as an XML property list.
    ///
    /// - Parameters:
    ///   - path: The bundle or binary to read, or `+<pid>` for a running process.
    ///   - architecture: The Mach-O architecture to read, by name or number (`--architecture`);
    ///     codesign reads the host's native one when `nil`.
    ///   - bundleVersion: The version of a versioned bundle to read (`--bundle-version`).
    ///   - deep: Also list directly nested code (`--deep`).
    ///   - requirements: Where to write the internal requirements (`--requirements`).
    ///   - entitlements: Also write the embedded entitlements here, in this representation
    ///     (`--entitlements`, `--xml`, `--der`); `nil` leaves them out.
    ///   - extractCertificates: Write each certificate of the embedded chain to `<prefix>0`,
    ///     `<prefix>1`, and so on, in DER (`--extract-certificates=<prefix>`). codesign's own default
    ///     prefix is `codesign`.
    ///   - fileList: Where to append the paths of the files that make up the signature
    ///     (`--file-list`).
    ///   - signatureSlot: The signature slot to read, `1` or `2` (`--signature-slot`).
    ///   - verbose: The verbosity level (`--verbose=<level>`); higher levels print more.
    public func display(
        _ path: String,
        architecture: String? = nil,
        bundleVersion: String? = nil,
        deep: Bool = false,
        requirements: CodesignOutputDestination? = nil,
        entitlements: CodesignEntitlementsOutput? = nil,
        extractCertificates: String? = nil,
        fileList: CodesignOutputDestination? = nil,
        signatureSlot: Int? = nil,
        verbose: Int? = nil
    ) -> Self {
        var values = ArgumentList(["--display"])
        values.equalsOption("--verbose", verbose)
        values.option("--architecture", architecture)
        values.option("--bundle-version", bundleVersion)
        values.flag("--deep", deep)
        values.option("--requirements", requirements?.rawValue)
        values.append(contentsOf: entitlements?.arguments ?? [])
        values.equalsOption("--extract-certificates", extractCertificates)
        values.option("--file-list", fileList?.rawValue)
        values.option("--signature-slot", signatureSlot)
        return select(values.arguments, paths: [path])
    }

    /// `codesign --hosting [--verbose=<level>] -- <pids>`: prints the hosting chain of each running
    /// process.
    ///
    /// - Parameters:
    ///   - pids: The process IDs.
    ///   - verbose: The verbosity level (`--verbose=<level>`); any level adds each host's dynamic
    ///     validity.
    public func hosting(_ pids: [Int], verbose: Int? = nil) -> Self {
        var values = ArgumentList(["--hosting"])
        values.equalsOption("--verbose", verbose)
        return select(values.arguments, paths: pids.map(String.init))
    }

    /// `codesign --validate-constraint -- <paths>`: checks that launch or library constraint plists
    /// are well formed and use only keys this macOS version knows.
    public func validateConstraint(_ paths: [String]) -> Self {
        select(["--validate-constraint"], paths: paths)
    }

    /// `codesign --merge-detached-certificates --input-detached-certificates <path>...
    /// --output-detached-certificates <path> [--keep-root-detached-certificates]`.
    ///
    /// - Parameters:
    ///   - inputDetachedCertificates: The detached certificate files to merge.
    ///   - outputDetachedCertificates: The merged file to write.
    ///   - keepRootDetachedCertificates: Keep root certificates, which codesign drops by default.
    public func mergeDetachedCertificates(
        inputDetachedCertificates: [String],
        outputDetachedCertificates: String,
        keepRootDetachedCertificates: Bool = false
    ) -> Self {
        var values = ArgumentList(["--merge-detached-certificates"])
        values.repeated("--input-detached-certificates", inputDetachedCertificates)
        values.option("--output-detached-certificates", outputDetachedCertificates)
        values.flag("--keep-root-detached-certificates", keepRootDetachedCertificates)
        return select(values.arguments, paths: nil)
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
    /// read as options (`--continue`, `--detached-database`) and never as paths.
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
