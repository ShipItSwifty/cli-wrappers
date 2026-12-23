import Foundation
import SwiftyShell
internal import WrapperSupport

/// Where `keytool` reads a password from.
public enum KeytoolPassword: Sendable, Equatable, Hashable {
    /// The password itself, passed as `-storepass <value>`. Other local users can read it from the
    /// process list.
    case plain(String)
    /// The name of an environment variable holding the password (`-storepass:env <name>`).
    case environmentVariable(String)
    /// A file holding the password (`-storepass:file <path>`).
    case file(String)

    /// The flag and value for the password option `name`, such as `-storepass`.
    ///
    /// - Parameter name: The option the password belongs to.
    public func arguments(for name: String) -> [String] {
        switch self {
        case .plain(let value): [name, value]
        case .environmentVariable(let variable): ["\(name):env", variable]
        case .file(let path): ["\(name):file", path]
        }
    }
}

/// A typed wrapper for `keytool`, the JDK's key and certificate manager.
///
/// ```swift
/// let listing = try await KeytoolCLI(context: shell)
///     .list(keystorePath: "release.jks", storePassword: .environmentVariable("STORE_PASSWORD"), verbose: true)
///     .run()
/// ```
public struct KeytoolCLI: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `keytool` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "keytool") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `keytool` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `keytool` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// `keytool -list [-v] -keystore <path> -storepass <password>`: lists the keystore's entries.
    ///
    /// - Parameters:
    ///   - keystorePath: The keystore to read (`-keystore`).
    ///   - storePassword: The keystore password (`-storepass`).
    ///   - verbose: Print each entry's details, including its alias name (`-v`).
    public func list(keystorePath: String, storePassword: KeytoolPassword, verbose: Bool = false) -> Self {
        var args = ArgumentList(["-list"])
        args.flag("-v", verbose)
        args.append(contentsOf: ["-keystore", keystorePath])
        args.append(contentsOf: storePassword.arguments(for: "-storepass"))
        return operation(args.arguments)
    }

    /// `keytool -genkeypair`: creates a key pair with a self-signed certificate. **Mutating.**
    ///
    /// Without passwords or a distinguished name, `keytool` prompts for them.
    ///
    /// - Parameters:
    ///   - keystorePath: The keystore to write (`-keystore`).
    ///   - alias: The name of the new entry (`-alias`).
    ///   - keyAlgorithm: The key algorithm, such as `RSA` (`-keyalg`).
    ///   - keySize: The key size in bits (`-keysize`).
    ///   - validityDays: How many days the certificate is valid (`-validity`).
    ///   - storePassword: The keystore password (`-storepass`).
    ///   - keyPassword: The key password (`-keypass`).
    ///   - distinguishedName: The certificate subject, such as `CN=Example` (`-dname`).
    ///   - verbose: Print the generated certificate (`-v`).
    public func generateKeyPair(
        keystorePath: String,
        alias: String,
        keyAlgorithm: String? = nil,
        keySize: Int? = nil,
        validityDays: Int? = nil,
        storePassword: KeytoolPassword? = nil,
        keyPassword: KeytoolPassword? = nil,
        distinguishedName: String? = nil,
        verbose: Bool = false
    ) -> Self {
        var args = ArgumentList(["-genkeypair"])
        args.flag("-v", verbose)
        args.append(contentsOf: ["-keystore", keystorePath, "-alias", alias])
        args.option("-keyalg", keyAlgorithm)
        args.option("-keysize", keySize)
        args.option("-validity", validityDays)
        args.append(contentsOf: storePassword?.arguments(for: "-storepass") ?? [])
        args.append(contentsOf: keyPassword?.arguments(for: "-keypass") ?? [])
        args.option("-dname", distinguishedName)
        return operation(args.arguments)
    }

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// configured options are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `keytool` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}
