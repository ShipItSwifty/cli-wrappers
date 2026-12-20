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
    case argument(String)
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

/// A criterion `set-key-partition-list` uses to pick the keys it changes.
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
/// one together with its ``trailingArguments(_:)``. A keychain operand follows a `--`, so a keychain
/// path that starts with a dash stays a path.
///
/// > Important: `security` accepts passwords only as command-line arguments (`-p`, `-P`, `-k`),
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
    ///   - password: How `security` gets the new keychain's password. ``SecurityPasswordSource/argument(_:)``
    ///     puts it in argv, where it is visible in the process list.
    public func createKeychain(_ keychain: String, password: SecurityPasswordSource = .terminal) -> Self {
        var values = ArgumentList(["create-keychain"])
        switch password {
        case .terminal:
            break
        case .securityAgent:
            values.append("-P")
        case .argument(let value):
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

    /// **Mutating**: `security list-keychains [-d <domain>] -s <keychains>`: replaces the keychain
    /// search list. An empty list clears it.
    ///
    /// - Parameters:
    ///   - keychains: The keychains' file names or paths, in search order.
    ///   - domain: The preference domain; `security` uses the user domain when `nil`.
    public func setKeychainSearchList(_ keychains: [String], domain: SecurityPreferenceDomain? = nil) -> Self {
        var values = ArgumentList(["list-keychains"])
        values.option("-d", domain?.rawValue)
        return select(values.arguments, operands: ["-s"] + keychains, endsOptions: false)
    }

    /// **Mutating**: `security import <path> [<options>]`: imports the certificates and keys in a
    /// file into a keychain.
    ///
    /// > Warning: `passphrase` is passed with `-P` and is visible in the process list. Leave it
    /// > `nil` to let `security` ask for it in a GUI prompt.
    ///
    /// - Parameters:
    ///   - path: The file to import.
    ///   - keychain: The keychain to import into (`-k`); `security` uses the default keychain when `nil`.
    ///   - type: The item type (`-t`); `security` infers it from the file name and format when `nil`.
    ///   - format: The data format (`-f`); `security` infers it from the file name and type when `nil`.
    ///   - wrapped: Private keys are wrapped and must be unwrapped on import (`-w`).
    ///   - nonExtractable: Make imported private keys non-extractable (`-x`).
    ///   - passphrase: The unwrapping passphrase (`-P`).
    ///   - attributes: Extended attributes for imported keys, one `-a <name> <value>` each, sorted by name.
    ///   - allowAnyApplication: Let any application use the imported key without warning (`-A`).
    ///     Insecure.
    ///   - trustedApplications: Applications that may use the imported key, one `-T` each.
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
    ///   - password: How `security` gets the password. ``SecurityPasswordSource/argument(_:)`` puts
    ///     it in argv, where it is visible in the process list.
    public func unlockKeychain(_ keychain: String? = nil, password: SecurityPasswordSource = .terminal) -> Self {
        var values = ArgumentList(["unlock-keychain"])
        switch password {
        case .terminal:
            break
        case .securityAgent:
            values.append("-u")
        case .argument(let value):
            values.option("-p", value)
        }
        return select(values.arguments, operands: keychain.map { [$0] } ?? [], endsOptions: keychain != nil)
    }

    /// **Mutating**: `security delete-keychain -- <keychain>`: deletes the keychain file and removes
    /// it from the search list.
    public func deleteKeychain(_ keychain: String) -> Self {
        select(["delete-keychain"], operands: [keychain], endsOptions: true)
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
    /// They go before a keychain operand and the `--` that precedes it, and before the keychains of
    /// ``setKeychainSearchList(_:domain:)``, so they are read as options.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `security` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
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
