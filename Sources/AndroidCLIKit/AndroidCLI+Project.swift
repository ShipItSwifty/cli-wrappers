import Foundation
internal import WrapperSupport

// MARK: - Project, environment, and documentation commands

extension AndroidCLI {

    /// **Mutating**: `android create [options] [template]` — Scaffold a new Android project.
    ///
    /// - Parameters:
    ///   - name: Pass `--name` with the app name, e.g. `My Application`.
    ///   - output: Pass `--output` with the project directory. The tool defaults to `.`.
    ///   - template: Template name (see ``listTemplates()``). `nil` uses the tool's default.
    ///   - package: Pass `--application-id` with the app id, e.g. `com.example.app`.
    ///   - namespace: Pass `--namespace` with the resource namespace and Kotlin package.
    ///   - minSDK: Pass `--min-sdk` with the app's `minSdk`. The template defines the default.
    ///   - force: Pass `--force` to create the project in a non-empty directory, overwriting files.
    public func create(
        name: String? = nil,
        output: String? = nil,
        template: String? = nil,
        package: String? = nil,
        namespace: String? = nil,
        minSDK: Int? = nil,
        force: Bool = false
    ) -> Self {
        var args = ArgumentList(["create"])
        args.equalsOption("--name", name)
        args.equalsOption("--output", output)
        args.equalsOption("--application-id", package)
        args.equalsOption("--namespace", namespace)
        args.equalsOption("--min-sdk", minSDK)
        args.flag("--force", force)
        if let template {
            args.append(template)
        }
        return operation(args.arguments)
    }

    /// `android create --list` — List the available project templates.
    public func listTemplates() -> Self {
        operation(["create", "--list"])
    }

    /// `android describe [--project_dir=<dir>]` — Describe the project's modules, variants, and
    /// build outputs.
    ///
    /// - Parameter projectDir: Pass `--project_dir` with the project to describe. The tool
    ///   describes the current directory without it.
    public func describe(projectDir: String? = nil) -> Self {
        operation(["describe"] + equalsOption("--project_dir", projectDir))
    }

    /// `android info [field]` — Print environment information (SDK location, versions). Parse the
    /// `key: value` output with ``AndroidCLIOutputParser/keyValues(from:)``.
    ///
    /// - Parameter field: The one field to print. `nil` prints every field.
    public func info(field: AndroidCLIInfoField? = nil) -> Self {
        operation(["info"] + (field.map { [$0.rawValue] } ?? []))
    }

    /// **Mutating**: `android init` — Set up Android CLI's configuration, directories, and default
    /// skills.
    public func initialize() -> Self {
        operation(["init"])
    }

    /// `android docs search <query>` — Search the Android developer documentation.
    public func docsSearch(_ query: String) -> Self {
        operation(["docs", "search", query])
    }

    /// `android docs fetch <url>` — Fetch one documentation article (a `kb://` URL from
    /// ``docsSearch(_:)``) as text.
    public func docsFetch(_ url: String) -> Self {
        operation(["docs", "fetch", url])
    }

    /// `android auth status` — Print the signed-in Google account. Exits non-zero when no account
    /// is signed in, so a script can check authentication with it.
    ///
    /// `android auth login` is not modelled: it opens a browser and waits for a person to sign in.
    /// Select it with ``custom(_:)`` when a person is at the keyboard.
    public func authStatus() -> Self {
        operation(["auth", "status"])
    }

    /// **Mutating**: `android auth logout` — Sign out, revoking the stored refresh token and
    /// deleting it from the machine.
    public func authLogout() -> Self {
        operation(["auth", "logout"])
    }

    /// `android completion [<shell>]` — Print or install the shell completion script.
    ///
    /// - Parameter shell: The shell to print the completion script for, to standard output, without
    ///   changing any file. `nil` is **Mutating**: the tool detects the active shell and adds the
    ///   script to the user's shell profile.
    public func completion(shell: AndroidCLIShell? = nil) -> Self {
        operation(["completion"] + (shell.map { [$0.rawValue] } ?? []))
    }
}

/// A shell ``AndroidCLI/completion(shell:)`` prints a completion script for.
public enum AndroidCLIShell: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `bash`.
    case bash
    /// `zsh`.
    case zsh
}

/// A field ``AndroidCLI/info(field:)`` can print on its own.
public enum AndroidCLIInfoField: String, Sendable, Equatable, Hashable, CaseIterable {
    /// The SDK location.
    case sdk
    /// The Android CLI version.
    case version
    /// The launcher version.
    case launcherVersion = "launcher_version"
}
