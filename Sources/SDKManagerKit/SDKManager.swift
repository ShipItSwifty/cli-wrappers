import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the Android SDK's `sdkmanager`, which installs and updates SDK packages
/// (platforms, build tools, system images, the emulator).
///
/// Common options (``sdkRoot(_:)``, ``channel(_:)``, ``verbose(_:)``, ``noHTTPS(_:)``,
/// ``proxy(_:)``) persist when an operation is selected and render before it; `sdkmanager` reads
/// its arguments in any order, and rendering the options first keeps the package list last.
/// ``version()`` takes no options, so they are left out of it. Installing and accepting licenses
/// mutate the machine; callers decide when that is allowed.
///
/// > Important: Command-line Tools 24 ships `sdkmanager` as a deprecated front end to the Android
/// > CLI's `android sdk`. It takes only ``sdkRoot(_:)`` and ``channel(_:)``. It ignores
/// > ``verbose(_:)``, ``noHTTPS(_:)``, ``proxy(_:)``, `includeObsolete`, and `newer` with a warning on
/// > stderr, and ``licenses()`` exits 0 without prompting or accepting anything. They work in earlier
/// > releases; ``version()`` prints `(Android CLI)` after the version in the new front end. New code
/// > can use `AndroidCLI.sdkInstall` in `AndroidCLIKit`.
///
/// ```swift
/// let output = try await SDKManager(context: shell)
///     .channel(.stable)
///     .install(["platform-tools", "system-images;android-35;google_apis;arm64-v8a"])
///     .run()
/// ```
public struct SDKManager: RunnableCommandFamily {
    private var spec: CommandSpec
    private var sdkRootPath: String?
    private var channelID: SDKManagerChannel?
    private var isVerbose = false
    private var forcesHTTP = false
    private var proxySettings: SDKManagerProxy?
    private var acceptsOptions = true

    /// Candidate locations under the SDK root, newest layout first.
    static let sdkRelativePaths = ["cmdline-tools/latest/bin/sdkmanager", "tools/bin/sdkmanager"]

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `sdkmanager` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `sdkmanager` executable. The bare name `sdkmanager` (the default) is
    ///     looked up as `cmdline-tools/latest/bin/sdkmanager`, then `tools/bin/sdkmanager`, under
    ///     `ANDROID_HOME` or `ANDROID_SDK_ROOT` from the shell context's environment and otherwise
    ///     left to `PATH`; any other value is used unchanged.
    ///   - searchesAndroidSDK: `true` (the default) resolves the bare name `sdkmanager` through the SDK
    ///     directories as described above. `false` skips that lookup, so `executablePath` is used
    ///     unchanged and a bare name is left to `PATH` even when the SDK contains the file.
    public init(
        context: ShellContext = ShellContext(),
        executablePath: String = "sdkmanager",
        searchesAndroidSDK: Bool = true
    ) {
        self.spec = CommandSpec(
            executable: searchesAndroidSDK ? Self.resolveExecutable(executablePath, environment: context.environment) : executablePath,
            context: context
        )
    }

    /// Resolves the SDK's `sdkmanager` from `ANDROID_HOME` / `ANDROID_SDK_ROOT` when
    /// `executablePath` is the bare tool name, falling back to `sdkmanager` on `PATH`.
    static func resolveExecutable(
        _ executablePath: String = "sdkmanager",
        environment: [String: String],
        fileExists: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> String {
        AndroidSDK.resolve(
            executablePath,
            tool: "sdkmanager",
            relativePaths: sdkRelativePaths,
            environment: environment,
            fileExists: fileExists
        )
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `sdkmanager` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `sdkmanager` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--sdk_root=<path>`: use this SDK root instead of the SDK containing the tool; `nil` removes it.
    public func sdkRoot(_ path: String?) -> Self {
        modified(self) { $0.sdkRootPath = path }
    }

    /// `--channel=<id>`: include packages from channels up to this one; `nil` removes it.
    public func channel(_ channel: SDKManagerChannel?) -> Self {
        modified(self) { $0.channelID = channel }
    }

    /// `--verbose`: print errors, warnings, and informational messages. Command-line Tools 24 ignores
    /// it.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    /// `--no_https`: force every connection to use HTTP instead of HTTPS. Command-line Tools 24
    /// ignores it.
    public func noHTTPS(_ enabled: Bool = true) -> Self {
        modified(self) { $0.forcesHTTP = enabled }
    }

    /// `--proxy=<type> --proxy_host=<host> --proxy_port=<port>`: connect through a proxy; `nil`
    /// removes it. Command-line Tools 24 ignores it and uses the system's proxy configuration.
    public func proxy(_ proxy: SDKManagerProxy?) -> Self {
        modified(self) { $0.proxySettings = proxy }
    }

    // MARK: - Operations

    /// `sdkmanager --list [--include_obsolete] [--newer]` — List installed and available packages.
    ///
    /// - Parameters:
    ///   - includeObsolete: Pass `--include_obsolete` to list obsolete packages too. Command-line
    ///     Tools 24 ignores it.
    ///   - newer: Pass `--newer` to list only new or updatable packages. Command-line Tools 24
    ///     ignores it.
    public func list(includeObsolete: Bool = false, newer: Bool = false) -> Self {
        var args = ArgumentList(["--list"])
        args.flag("--include_obsolete", includeObsolete)
        args.flag("--newer", newer)
        return operation(args.arguments)
    }

    /// `sdkmanager --list_installed` — List the installed packages.
    public func listInstalled() -> Self {
        operation(["--list_installed"])
    }

    /// **Mutating**: `sdkmanager [--package_file=<file>]... <package>...` — Install or update
    /// packages.
    ///
    /// - Parameters:
    ///   - packages: SDK-style package paths, e.g. `platform-tools` or
    ///     `system-images;android-35;google_apis;arm64-v8a`. The help of Command-line Tools 24 shows
    ///     them with slashes (`platforms/android-35`).
    ///   - packageFiles: Files listing one package path per line, one `--package_file=<file>` each.
    public func install(_ packages: [String], packageFiles: [String] = []) -> Self {
        operation(packageFiles.map { "--package_file=\($0)" } + packages)
    }

    /// **Mutating**: `sdkmanager --uninstall [--package_file=<file>]... <package>...` — Uninstall
    /// packages.
    ///
    /// - Parameters:
    ///   - packages: SDK-style package paths.
    ///   - packageFiles: Files listing one package path per line, one `--package_file=<file>` each.
    public func uninstall(_ packages: [String], packageFiles: [String] = []) -> Self {
        operation(["--uninstall"] + packageFiles.map { "--package_file=\($0)" } + packages)
    }

    /// **Mutating**: `sdkmanager --update [--include_obsolete]` — Update every installed package.
    ///
    /// - Parameter includeObsolete: Pass `--include_obsolete` to update obsolete packages too.
    ///   Command-line Tools 24 ignores it.
    public func updateAll(includeObsolete: Bool = false) -> Self {
        operation(["--update"] + flag("--include_obsolete", includeObsolete))
    }

    /// **Mutating**: `sdkmanager --licenses` — Prompt for every unaccepted license, before
    /// Command-line Tools 24. Feed `y` lines on stdin to accept them.
    ///
    /// > Warning: Command-line Tools 24 prints that the option is no longer needed and exits 0
    /// > without prompting, so a zero exit status does not show that a license was accepted.
    public func licenses() -> Self {
        operation(["--licenses"])
    }

    /// `sdkmanager --version` — Report the tool version. Common options are not passed to it.
    public func version() -> Self {
        modified(operation(["--version"])) { $0.acceptsOptions = false }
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

    /// Builds the raw `sdkmanager` command, common options first. Pure: launches nothing.
    public func command() -> Command {
        guard acceptsOptions else { return spec.command() }
        var options = ArgumentList()
        options.equalsOption("--sdk_root", sdkRootPath)
        options.equalsOption("--channel", channelID?.rawValue)
        options.flag("--verbose", isVerbose)
        options.flag("--no_https", forcesHTTP)
        options.append(contentsOf: proxySettings?.arguments ?? [])
        return modified(spec) { $0.globalArguments = options.arguments }.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.acceptsOptions = true
        }
    }
}

/// A package channel for ``SDKManager/channel(_:)``. `sdkmanager` includes packages from every
/// channel up to the one named.
public struct SDKManagerChannel: Sendable, Equatable, Hashable {
    /// The channel id passed to `--channel`.
    public let rawValue: Int

    /// Creates a channel from an id the members below do not model.
    public init(_ rawValue: Int) {
        self.rawValue = rawValue
    }

    /// `0`: stable.
    public static let stable = Self(0)
    /// `1`: beta.
    public static let beta = Self(1)
    /// `2`: dev.
    public static let dev = Self(2)
    /// `3`: canary.
    public static let canary = Self(3)
}

/// A proxy for ``SDKManager/proxy(_:)``.
public struct SDKManagerProxy: Sendable, Equatable, Hashable {
    /// The proxy protocol (`--proxy`).
    public var type: SDKManagerProxyType
    /// The proxy's IP or DNS address (`--proxy_host`).
    public var host: String
    /// The proxy port (`--proxy_port`).
    public var port: Int

    /// Creates a proxy configuration.
    public init(type: SDKManagerProxyType, host: String, port: Int) {
        self.type = type
        self.host = host
        self.port = port
    }

    /// The `--proxy`, `--proxy_host`, and `--proxy_port` arguments this proxy renders.
    public var arguments: [String] {
        ["--proxy=\(type.rawValue)", "--proxy_host=\(host)", "--proxy_port=\(port)"]
    }
}

/// A proxy protocol for ``SDKManagerProxy``.
public enum SDKManagerProxyType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `http`: a proxy for high-level protocols such as HTTP or FTP.
    case http
    /// `socks`: a SOCKS (v4 or v5) proxy.
    case socks
}
