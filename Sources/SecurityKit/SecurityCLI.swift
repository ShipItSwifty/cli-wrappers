import Foundation
import SwiftyShell
internal import WrapperSupport

/// How `security` obtains a keychain password for `create-keychain` and `unlock-keychain`.
public enum SecurityPasswordSource: Sendable, Equatable, Hashable {
    /// `security` reads the password from the terminal; adds no flag. A process with no terminal
    /// cannot answer the prompt.
    case terminal
    /// `security` asks for the password in a GUI prompt: `-P` for `create-keychain`, `-u` for
    /// `unlock-keychain`.
    case securityAgent
    /// The password is passed in argv with `-p`, where every local user can read it from the
    /// process list while the command runs.
    case plain(String)
}

/// A keychain preference domain for `list-keychains -d`.
public enum SecurityPreferenceDomain: String, Sendable, Equatable, Hashable, CaseIterable {
    /// The user's domain.
    case user
    /// The system domain.
    case system
    /// The common domain.
    case common
    /// The dynamic domain.
    case dynamic
}

/// An item type for `import -t`.
public enum SecurityImportType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// A public key.
    case publicKey = "pub"
    /// A private key.
    case privateKey = "priv"
    /// A session key.
    case sessionKey = "session"
    /// A certificate.
    case certificate = "cert"
    /// An aggregate: PKCS #12 or a PEM sequence.
    case aggregate = "agg"
}

/// A data format for `import -f`. `security help import` and `man security` together list these.
public enum SecurityImportFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// OpenSSL.
    case openssl
    /// OpenSSH version 1.
    case openssh1
    /// OpenSSH version 2.
    case openssh2
    /// BSAFE.
    case bsafe
    /// Raw key data.
    case raw
    /// PKCS #7.
    case pkcs7
    /// PKCS #8.
    case pkcs8
    /// PKCS #12.
    case pkcs12
    /// Netscape.
    case netscape
    /// A PEM sequence.
    case pemseq
    /// X.509.
    case x509
}

/// A key class for `set-key-partition-list -t`.
public enum SecurityKeyType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// A symmetric key.
    case symmetric
    /// A public key.
    case publicKey = "public"
    /// A private key.
    case privateKey = "private"
}

/// A criterion `find-key` and `set-key-partition-list` use to pick keys.
public struct SecurityKeyMatch: Sendable, Equatable, Hashable {
    /// The arguments this criterion renders.
    public let arguments: [String]

    /// Creates a criterion the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-a <label>`: matches the application label.
    public static func applicationLabel(_ label: String) -> Self { Self("-a", label) }
    /// `-c <creator>`: matches the four-character creator code.
    public static func creator(_ code: String) -> Self { Self("-c", code) }
    /// `-D <description>`: matches the description.
    public static func description(_ description: String) -> Self { Self("-D", description) }
    /// `-j <comment>`: matches the comment.
    public static func comment(_ comment: String) -> Self { Self("-j", comment) }
    /// `-l <label>`: matches the label.
    public static func label(_ label: String) -> Self { Self("-l", label) }
    /// `-t <type>`: matches the key type.
    public static func keyType(_ type: SecurityKeyType) -> Self { Self("-t", type.rawValue) }
    /// `-d`: keys that can decrypt.
    public static let canDecrypt = Self("-d")
    /// `-e`: keys that can encrypt.
    public static let canEncrypt = Self("-e")
    /// `-r`: keys that can derive.
    public static let canDerive = Self("-r")
    /// `-s`: keys that can sign.
    public static let canSign = Self("-s")
    /// `-u`: keys that can unwrap.
    public static let canUnwrap = Self("-u")
    /// `-v`: keys that can verify.
    public static let canVerify = Self("-v")
    /// `-w`: keys that can wrap.
    public static let canWrap = Self("-w")
}

/// A typed wrapper for macOS `security` keychain and certificate commands.
///
/// Use this command family for keychain and certificate operations instead of constructing raw
/// `Command("security", ...)` values at call sites. Selecting an operation replaces the previous
/// one together with its ``trailingArguments(_:)``. Keychain, file, and URL operands follow a `--`, so
/// one that starts with a dash stays an operand. ``error(_:)`` adds none, because `security error`
/// reads every argument as a code.
///
/// > Important: `security` accepts passwords only as command-line arguments (`-p`, `-P`, `-k`, `-o`),
/// > which every local user can read from the process list while the command runs. It has no
/// > option to read them from a file or environment variable. Where the tool can prompt instead
/// > (``SecurityPasswordSource/terminal`` and ``SecurityPasswordSource/securityAgent``), prefer the
/// > prompting form; on shared machines run these commands only on isolated, single-user hosts such
/// > as CI runners.
public struct SecurityCLI: RunnableCommandFamily {
    private var spec: CommandSpec
    /// The keychain operands and other values that follow every option.
    private var operands: [String] = []
    /// Whether a `--` precedes ``operands``.
    private var endsOptions = false
    /// `-q`, before the command.
    private var isQuiet = false
    /// `-v`, before the command.
    private var isVerbose = false

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `security` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "security") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `security` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `security` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `-q`, before the command: makes `security` less verbose. Kept across operations.
    public func quiet(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isQuiet = enabled }
    }

    /// `-v`, before the command: makes `security` more verbose. Kept across operations.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    // MARK: - Operations

    /// `security help [<command>]`: every command, or one command's usage. Also an availability probe.
    public func help(_ subject: String? = nil) -> Self {
        var values = ArgumentList(["help"])
        if let subject {
            values.append(subject)
        }
        return select(values.arguments)
    }

    /// **Mutating**: `security create-keychain [-p <password> | -P] -- <keychain>`.
    ///
    /// - Parameters:
    ///   - keychain: The keychain's file name or path.
    ///   - password: How `security` gets the new keychain's password. ``SecurityPasswordSource/plain(_:)``
    ///     puts it in argv, where it is visible in the process list.
    public func createKeychain(_ keychain: String, password: SecurityPasswordSource = .terminal) -> Self {
        var values = ArgumentList(["create-keychain"])
        switch password {
        case .terminal:
            break
        case .securityAgent:
            values.append("-P")
        case .plain(let value):
            values.option("-p", value)
        }
        return select(values.arguments, operands: [keychain], endsOptions: true)
    }

    /// **Mutating**: `security set-keychain-settings [-l] [-u] [-t <timeout>] [-- <keychain>]`.
    ///
    /// `security` replaces every setting it manages, so a flag left out turns that behaviour off.
    ///
    /// - Parameters:
    ///   - keychain: The keychain's file name or path; `nil` changes the default keychain.
    ///   - lockOnSleep: Lock the keychain when the system sleeps (`-l`).
    ///   - lockAfterTimeout: Lock the keychain once `timeout` passes without use (`-u`).
    ///   - timeout: The timeout in seconds (`-t`); `nil` means no timeout.
    public func setKeychainSettings(
        _ keychain: String? = nil,
        lockOnSleep: Bool = false,
        lockAfterTimeout: Bool = false,
        timeout: Int? = nil
    ) -> Self {
        var values = ArgumentList(["set-keychain-settings"])
        values.flag("-l", lockOnSleep)
        values.flag("-u", lockAfterTimeout)
        values.option("-t", timeout)
        return select(values.arguments, operands: keychain.map { [$0] } ?? [], endsOptions: keychain != nil)
    }

    /// `security list-keychains [-d <domain>]`: prints the keychain search list.
    ///
    /// - Parameter domain: The preference domain; `security` uses the user domain when `nil`.
    public func listKeychains(domain: SecurityPreferenceDomain? = nil) -> Self {
        var values = ArgumentList(["list-keychains"])
        values.option("-d", domain?.rawValue)
        return select(values.arguments)
    }

    /// **Mutating**: `security list-keychains [-d <domain>] -s [-- <keychains>]`: replaces the
    /// keychain search list. An empty list clears it.
    ///
    /// - Parameters:
    ///   - keychains: The keychains' file names or paths, in search order.
    ///   - domain: The preference domain; `security` uses the user domain when `nil`.
    public func setKeychainSearchList(_ keychains: [String], domain: SecurityPreferenceDomain? = nil) -> Self {
        var values = ArgumentList(["list-keychains"])
        values.option("-d", domain?.rawValue)
        values.append("-s")
        return select(values.arguments, operands: keychains, endsOptions: !keychains.isEmpty)
    }

    /// **Mutating**: `security import <path> [<options>]`: imports the certificates and keys in a
    /// file into a keychain.
    ///
    /// > Warning: `passphrase` is passed with `-P` and is visible in the process list. Leave it
    /// > `nil` to let `security` ask for it in a GUI prompt.
    ///
    /// - Parameters:
    ///   - path: The file to import. It comes before the options, so `security` reads one that starts
    ///     with a dash as an option; write it as `./-name`.
    ///   - keychain: The keychain to import into (`-k`); `security` uses the default keychain when `nil`.
    ///   - type: The item type (`-t`); `security` infers it from the file name and format when `nil`.
    ///   - format: The data format (`-f`); `security` infers it from the file name and type when `nil`.
    ///   - wrapped: Private keys are wrapped and must be unwrapped on import (`-w`).
    ///   - nonExtractable: Make imported private keys non-extractable (`-x`).
    ///   - passphrase: The unwrapping passphrase (`-P`).
    ///   - attributes: Extended attributes for imported keys, one `-a <name> <value>` each, sorted by name.
    ///   - allowAnyApplication: Let any application use the imported key without warning (`-A`).
    ///     Insecure.
    ///   - trustedApplications: Applications that may use the imported keys, one `-T` each; it
    ///     does not apply to imported certificates.
    public func importItems(
        _ path: String,
        keychain: String? = nil,
        type: SecurityImportType? = nil,
        format: SecurityImportFormat? = nil,
        wrapped: Bool = false,
        nonExtractable: Bool = false,
        passphrase: String? = nil,
        attributes: [String: String] = [:],
        allowAnyApplication: Bool = false,
        trustedApplications: [String] = []
    ) -> Self {
        var values = ArgumentList(["import", path])
        values.option("-k", keychain)
        values.option("-t", type?.rawValue)
        values.option("-f", format?.rawValue)
        values.flag("-w", wrapped)
        values.flag("-x", nonExtractable)
        values.option("-P", passphrase)
        for (name, value) in sortedByKey(attributes) {
            values.append(contentsOf: ["-a", name, value])
        }
        values.flag("-A", allowAnyApplication)
        values.repeated("-T", trustedApplications)
        return select(values.arguments)
    }

    /// **Mutating**: `security set-key-partition-list [-S <ids>] [-k <password>] [<criteria>] [-- <keychain>]`:
    /// sets which partitions may use the matching keys without a prompt.
    ///
    /// > Warning: `password` is passed with `-k` and is visible in the process list. Leave it `nil`
    /// > to let `security` ask for it on the terminal.
    ///
    /// - Parameters:
    ///   - keychain: The keychain's file name or path; `security` searches the default search list when `nil`.
    ///   - partitionIDs: The allowed partition IDs, joined with commas into one `-S`. An empty list
    ///     adds no `-S`.
    ///   - password: The keychain's password (`-k`), which `security` marks deprecated.
    ///   - matching: The criteria that pick the keys to change; none matches every key.
    public func setKeyPartitionList(
        _ keychain: String? = nil,
        partitionIDs: [String],
        password: String? = nil,
        matching: [SecurityKeyMatch] = []
    ) -> Self {
        var values = ArgumentList(["set-key-partition-list"])
        if !partitionIDs.isEmpty {
            values.option("-S", partitionIDs.joined(separator: ","))
        }
        values.option("-k", password)
        for criterion in matching {
            values.append(contentsOf: criterion.arguments)
        }
        return select(values.arguments, operands: keychain.map { [$0] } ?? [], endsOptions: keychain != nil)
    }

    /// **Mutating**: `security unlock-keychain [-p <password> | -u] [-- <keychain>]`.
    ///
    /// - Parameters:
    ///   - keychain: The keychain's file name or path; `nil` unlocks the default keychain.
    ///   - password: How `security` gets the password. ``SecurityPasswordSource/plain(_:)`` puts
    ///     it in argv, where it is visible in the process list.
    public func unlockKeychain(_ keychain: String? = nil, password: SecurityPasswordSource = .terminal) -> Self {
        var values = ArgumentList(["unlock-keychain"])
        switch password {
        case .terminal:
            break
        case .securityAgent:
            values.append("-u")
        case .plain(let value):
            values.option("-p", value)
        }
        return select(values.arguments, operands: keychain.map { [$0] } ?? [], endsOptions: keychain != nil)
    }

    /// **Mutating**: `security delete-keychain -- <keychain>`: deletes the keychain file and removes
    /// it from the search list.
    public func deleteKeychain(_ keychain: String) -> Self {
        select(["delete-keychain"], operands: [keychain], endsOptions: true)
    }

    /// `security default-keychain [-d <domain>]`: prints the default keychain.
    ///
    /// - Parameter domain: The preference domain; `security` uses the user domain when `nil`.
    public func defaultKeychain(domain: SecurityPreferenceDomain? = nil) -> Self {
        var values = ArgumentList(["default-keychain"])
        values.option("-d", domain?.rawValue)
        return select(values.arguments)
    }

    /// **Mutating**: `security default-keychain [-d <domain>] -s [-- <keychain>]`: sets the default
    /// keychain, or unsets it when `keychain` is `nil`.
    ///
    /// - Parameters:
    ///   - keychain: The keychain's file name or path; `nil` unsets the default keychain.
    ///   - domain: The preference domain; `security` uses the user domain when `nil`.
    public func setDefaultKeychain(_ keychain: String?, domain: SecurityPreferenceDomain? = nil) -> Self {
        var values = ArgumentList(["default-keychain"])
        values.option("-d", domain?.rawValue)
        values.append("-s")
        return select(values.arguments, operands: keychain.map { [$0] } ?? [], endsOptions: keychain != nil)
    }

    /// `security login-keychain [-d <domain>]`: prints the login keychain.
    ///
    /// - Parameter domain: The preference domain; `security` uses the user domain when `nil`.
    public func loginKeychain(domain: SecurityPreferenceDomain? = nil) -> Self {
        var values = ArgumentList(["login-keychain"])
        values.option("-d", domain?.rawValue)
        return select(values.arguments)
    }

    /// **Mutating**: `security login-keychain [-d <domain>] -s [-- <keychain>]`: sets the login
    /// keychain, or unsets it when `keychain` is `nil`.
    ///
    /// - Parameters:
    ///   - keychain: The keychain's file name or path; `nil` unsets the login keychain.
    ///   - domain: The preference domain; `security` uses the user domain when `nil`.
    public func setLoginKeychain(_ keychain: String?, domain: SecurityPreferenceDomain? = nil) -> Self {
        var values = ArgumentList(["login-keychain"])
        values.option("-d", domain?.rawValue)
        values.append("-s")
        return select(values.arguments, operands: keychain.map { [$0] } ?? [], endsOptions: keychain != nil)
    }

    /// **Mutating**: `security lock-keychain [-a | -- <keychain>]`.
    ///
    /// - Parameter target: The default keychain, one keychain, or every keychain.
    public func lockKeychain(_ target: SecurityLockTarget = .defaultKeychain) -> Self {
        switch target {
        case .defaultKeychain:
            select(["lock-keychain"])
        case .keychain(let keychain):
            select(["lock-keychain"], operands: [keychain], endsOptions: true)
        case .all:
            select(["lock-keychain", "-a"])
        }
    }

    /// **Mutating**: `security set-keychain-password [-o <old>] [-p <new>] [-- <keychain>]`.
    ///
    /// > Warning: Passwords given here are passed in argv and are visible in the process list. Leave
    /// > them `nil` to let `security` ask for them on the terminal.
    ///
    /// - Parameters:
    ///   - keychain: The keychain's file name or path; `nil` changes the default keychain.
    ///   - oldPassword: The current password (`-o`).
    ///   - newPassword: The new password (`-p`).
    public func setKeychainPassword(_ keychain: String? = nil, oldPassword: String? = nil, newPassword: String? = nil) -> Self {
        var values = ArgumentList(["set-keychain-password"])
        values.option("-o", oldPassword)
        values.option("-p", newPassword)
        return select(values.arguments, operands: keychain.map { [$0] } ?? [], endsOptions: keychain != nil)
    }

    /// `security show-keychain-info [-- <keychain>]`: prints the keychain's lock settings.
    ///
    /// - Parameter keychain: The keychain's file name or path; `nil` reads the default keychain.
    public func showKeychainInfo(_ keychain: String? = nil) -> Self {
        select(["show-keychain-info"], operands: keychain.map { [$0] } ?? [], endsOptions: keychain != nil)
    }

    /// `security find-identity [-p <policy>]... [-s <string>] [-v] [-- <keychains>]`: lists
    /// identities (a certificate with its private key) that satisfy the policies.
    ///
    /// - Parameters:
    ///   - keychains: The keychains to search; an empty list searches the default search list.
    ///   - policies: The policies to evaluate, one `-p` each; `security` uses `basic` when empty.
    ///   - policyString: A policy-specific string such as a DNS host name or email address (`-s`).
    ///   - validOnly: List valid identities only (`-v`).
    public func findIdentity(
        _ keychains: [String] = [],
        policies: [SecurityIdentityPolicy] = [],
        policyString: String? = nil,
        validOnly: Bool = false
    ) -> Self {
        var values = ArgumentList(["find-identity"])
        values.repeated("-p", policies.map(\.rawValue))
        values.option("-s", policyString)
        values.flag("-v", validOnly)
        return select(values.arguments, operands: keychains, endsOptions: !keychains.isEmpty)
    }

    /// `security find-certificate [-a] [-c <name>] [-e <emailAddress>] [-m] [-p] [-Z] [-- <keychains>]`.
    ///
    /// - Parameters:
    ///   - keychains: The keychains to search; an empty list searches the default search list.
    ///   - name: Match a string in the certificate's name (`-c`).
    ///   - emailAddress: Match the certificate's email address (`-e`).
    ///   - all: Find every match, not just the first (`-a`).
    ///   - showEmailAddresses: Print the certificate's email addresses (`-m`).
    ///   - pem: Print the certificate in PEM format instead of its attributes (`-p`).
    ///   - hashes: Print the certificate's SHA-256 and SHA-1 hashes (`-Z`).
    public func findCertificate(
        _ keychains: [String] = [],
        name: String? = nil,
        emailAddress: String? = nil,
        all: Bool = false,
        showEmailAddresses: Bool = false,
        pem: Bool = false,
        hashes: Bool = false
    ) -> Self {
        var values = ArgumentList(["find-certificate"])
        values.flag("-a", all)
        values.option("-c", name)
        values.option("-e", emailAddress)
        values.flag("-m", showEmailAddresses)
        values.flag("-p", pem)
        values.flag("-Z", hashes)
        return select(values.arguments, operands: keychains, endsOptions: !keychains.isEmpty)
    }

    /// `security find-key [<criteria>] [-- <keychains>]`: lists the keys that match every criterion.
    ///
    /// - Parameters:
    ///   - keychains: The keychains to search; an empty list searches the default search list.
    ///   - matching: The criteria; none matches every key.
    public func findKey(_ keychains: [String] = [], matching: [SecurityKeyMatch] = []) -> Self {
        var values = ArgumentList(["find-key"])
        for criterion in matching {
            values.append(contentsOf: criterion.arguments)
        }
        return select(values.arguments, operands: keychains, endsOptions: !keychains.isEmpty)
    }

    /// `security find-generic-password [<criteria>] [-g | -w] [-- <keychains>]`.
    ///
    /// > Note: With `showPassword` set, the item's password is written to the command's output.
    ///
    /// - Parameters:
    ///   - keychains: The keychains to search; an empty list searches the default search list.
    ///   - matching: The criteria that pick the item.
    ///   - showPassword: Also print the password; `nil` prints only the attributes.
    public func findGenericPassword(
        _ keychains: [String] = [],
        matching: [SecurityGenericPasswordMatch] = [],
        showPassword: SecurityPasswordDisplay? = nil
    ) -> Self {
        var values = ArgumentList(["find-generic-password"])
        for criterion in matching {
            values.append(contentsOf: criterion.arguments)
        }
        values.append(contentsOf: showPassword?.arguments ?? [])
        return select(values.arguments, operands: keychains, endsOptions: !keychains.isEmpty)
    }

    /// `security find-internet-password [<criteria>] [-g | -w] [-- <keychains>]`.
    ///
    /// > Note: With `showPassword` set, the item's password is written to the command's output.
    ///
    /// - Parameters:
    ///   - keychains: The keychains to search; an empty list searches the default search list.
    ///   - matching: The criteria that pick the item.
    ///   - showPassword: Also print the password; `nil` prints only the attributes.
    public func findInternetPassword(
        _ keychains: [String] = [],
        matching: [SecurityInternetPasswordMatch] = [],
        showPassword: SecurityPasswordDisplay? = nil
    ) -> Self {
        var values = ArgumentList(["find-internet-password"])
        for criterion in matching {
            values.append(contentsOf: criterion.arguments)
        }
        values.append(contentsOf: showPassword?.arguments ?? [])
        return select(values.arguments, operands: keychains, endsOptions: !keychains.isEmpty)
    }

    /// **Mutating**: `security add-certificates [-k <keychain>] -- <paths>`: adds DER-encoded X.509
    /// certificates, one per file.
    ///
    /// - Parameters:
    ///   - paths: The certificate files.
    ///   - keychain: The keychain to add them to (`-k`); `security` uses the default keychain when `nil`.
    public func addCertificates(_ paths: [String], keychain: String? = nil) -> Self {
        var values = ArgumentList(["add-certificates"])
        values.option("-k", keychain)
        return select(values.arguments, operands: paths, endsOptions: true)
    }

    /// **Mutating**: `security delete-certificate (-c <name> | -Z <hash>) [-t] [-- <keychains>]`.
    ///
    /// - Parameters:
    ///   - certificate: The certificate, picked by common name or hash; it must match exactly one.
    ///   - keychains: The keychains to search; an empty list searches the default search list.
    ///   - deleteTrustSettings: Also delete the user trust settings for the certificate (`-t`).
    public func deleteCertificate(
        _ certificate: SecurityCertificateSelector,
        keychains: [String] = [],
        deleteTrustSettings: Bool = false
    ) -> Self {
        var values = ArgumentList(["delete-certificate"])
        values.append(contentsOf: certificate.arguments)
        values.flag("-t", deleteTrustSettings)
        return select(values.arguments, operands: keychains, endsOptions: !keychains.isEmpty)
    }

    /// **Mutating**: `security delete-identity (-c <name> | -Z <hash>) [-t] [-- <keychains>]`:
    /// deletes a certificate and its private key.
    ///
    /// - Parameters:
    ///   - certificate: The identity's certificate, picked by common name or hash; it must match
    ///     exactly one.
    ///   - keychains: The keychains to search; an empty list searches the default search list.
    ///   - deleteTrustSettings: Also delete the user trust settings for the certificate (`-t`).
    public func deleteIdentity(
        _ certificate: SecurityCertificateSelector,
        keychains: [String] = [],
        deleteTrustSettings: Bool = false
    ) -> Self {
        var values = ArgumentList(["delete-identity"])
        values.append(contentsOf: certificate.arguments)
        values.flag("-t", deleteTrustSettings)
        return select(values.arguments, operands: keychains, endsOptions: !keychains.isEmpty)
    }

    /// `security export [<options>]`: writes keychain items in an external format.
    ///
    /// > Warning: `passphrase` is passed with `-P` and is visible in the process list. Leave it
    /// > `nil` to let `security` ask for it in a GUI prompt.
    ///
    /// - Parameters:
    ///   - keychain: The keychain to export from (`-k`); `security` uses the default keychain when `nil`.
    ///   - type: The items to export (`-t`); `security` exports everything when `nil`.
    ///   - format: The output format (`-f`); `security` picks one from the items when `nil`.
    ///   - wrapped: Wrap private keys (`-w`).
    ///   - pem: Apply PEM armour (`-p`).
    ///   - passphrase: The wrapping passphrase (`-P`).
    ///   - output: The file to write (`-o`); `security` writes to standard output when `nil`.
    public func exportItems(
        keychain: String? = nil,
        type: SecurityExportType? = nil,
        format: SecurityExportFormat? = nil,
        wrapped: Bool = false,
        pem: Bool = false,
        passphrase: String? = nil,
        output: String? = nil
    ) -> Self {
        var values = ArgumentList(["export"])
        values.option("-k", keychain)
        values.option("-t", type?.rawValue)
        values.option("-f", format?.rawValue)
        values.flag("-w", wrapped)
        values.flag("-p", pem)
        values.option("-P", passphrase)
        values.option("-o", output)
        return select(values.arguments)
    }

    /// `security cms -D [<options>]`: decodes a CMS message, such as a provisioning profile.
    ///
    /// - Parameters:
    ///   - path: The message to decode (`-i`); `security` reads standard input when `nil`.
    ///   - output: Where to write the content (`-o`); `security` writes to standard output when `nil`.
    ///   - detachedContent: A detached content file (`-c`).
    ///   - suppressContent: Do not write the content (`-n`).
    ///   - headerLevel: Print email headers about the message at this level (`-h`).
    ///   - keychain: The keychain to use (`-k`).
    public func decodeCMS(
        _ path: String? = nil,
        output: String? = nil,
        detachedContent: String? = nil,
        suppressContent: Bool = false,
        headerLevel: Int? = nil,
        keychain: String? = nil
    ) -> Self {
        var values = ArgumentList(["cms", "-D"])
        values.option("-i", path)
        values.option("-o", output)
        values.option("-c", detachedContent)
        values.flag("-n", suppressContent)
        values.option("-h", headerLevel)
        values.option("-k", keychain)
        return select(values.arguments)
    }

    /// `security verify-cert [<options>] [-- <url>]`: verifies certificates, or the TLS chain a
    /// server presents at `url`.
    ///
    /// - Parameters:
    ///   - options: The certificates, policy, and other options.
    ///   - url: A URL to connect to and evaluate with the SSL policy; `security` ignores the
    ///     certificate and policy options when one is given.
    public func verifyCert(_ options: [SecurityVerifyCertOption] = [], url: String? = nil) -> Self {
        var values = ArgumentList(["verify-cert"])
        for option in options {
            values.append(contentsOf: option.arguments)
        }
        return select(values.arguments, operands: url.map { [$0] } ?? [], endsOptions: url != nil)
    }

    /// **Mutating**: `security add-trusted-cert [-d] [<options>] [-- <path>]`: adds a certificate to
    /// the user or admin trust settings.
    ///
    /// `security` asks for authentication in a dialog for the user domain, and needs root or admin
    /// authentication for the admin domain.
    ///
    /// - Parameters:
    ///   - path: The certificate file, DER or PEM; `nil` is valid only with
    ///     ``SecurityTrustSettingsOption/settingsFileOut(_:)``.
    ///   - admin: Change the admin trust settings instead of the user's (`-d`).
    ///   - options: Trust constraints and settings files.
    public func addTrustedCert(_ path: String? = nil, admin: Bool = false, options: [SecurityTrustSettingsOption] = []) -> Self {
        var values = ArgumentList(["add-trusted-cert"])
        values.flag("-d", admin)
        for option in options {
            values.append(contentsOf: option.arguments)
        }
        return select(values.arguments, operands: path.map { [$0] } ?? [], endsOptions: path != nil)
    }

    /// **Mutating**: `security remove-trusted-cert [-d] -- <path>`: removes a certificate from the
    /// user or admin trust settings.
    ///
    /// - Parameters:
    ///   - path: The certificate file, DER or PEM.
    ///   - admin: Change the admin trust settings instead of the user's (`-d`).
    public func removeTrustedCert(_ path: String, admin: Bool = false) -> Self {
        var values = ArgumentList(["remove-trusted-cert"])
        values.flag("-d", admin)
        return select(values.arguments, operands: [path], endsOptions: true)
    }

    /// `security dump-trust-settings [-s | -d]`: prints the trust settings of a domain.
    ///
    /// - Parameter domain: The trust settings domain; `.user` is `security`'s default.
    public func dumpTrustSettings(domain: SecurityTrustSettingsDomain = .user) -> Self {
        select(["dump-trust-settings"] + domain.arguments)
    }

    /// `security error <codes>`: prints the description of each Security framework error code.
    ///
    /// - Parameter codes: The error codes, such as `-25300`.
    public func error(_ codes: [Int]) -> Self {
        select(["error"] + codes.map(String.init))
    }

    // MARK: - Escape hatches

    /// Selects a `security` command this wrapper does not model. `arguments` replace the current
    /// operation and are passed as given, with no `--` added.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own options, replacing earlier ones,
    /// for a flag this wrapper does not model. Selecting another operation drops them.
    ///
    /// They go before a keychain operand and the `--` that precedes it, so they are read as options.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `security` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var global = ArgumentList()
            global.flag("-q", isQuiet)
            global.flag("-v", isVerbose)
            built.globalArguments = global.arguments
            var arguments = ArgumentList(built.arguments)
            arguments.append(contentsOf: built.trailingArguments)
            if endsOptions {
                arguments.append("--")
            }
            arguments.append(contentsOf: operands)
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ arguments: [String], operands: [String] = [], endsOptions: Bool = false) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.operands = operands
            $0.endsOptions = endsOptions
        }
    }
}
