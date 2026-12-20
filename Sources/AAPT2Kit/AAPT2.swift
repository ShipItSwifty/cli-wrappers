import Foundation
import SwiftyShell
internal import WrapperSupport

/// What `aapt2 dump` prints, with the options that subcommand takes.
public enum AAPT2DumpKind: Sendable, Equatable, Hashable {
    /// `apc [--no-values] [-v]`: the contents of an AAPT2 Container from compilation.
    case apc(noValues: Bool = false, verbose: Bool = false)
    /// `badging [--include-meta-data]`: information from the APK's manifest.
    case badging(includeMetaData: Bool = false)
    /// `configurations`: every configuration a resource in the APK uses.
    case configurations
    /// `packagename`: the APK's package name.
    case packageName
    /// `permissions`: the permissions in the APK's manifest.
    case permissions
    /// `strings`: the resource table's string pool.
    case strings
    /// `styleparents --style <style>`: the parents of a style.
    case styleParents(style: String)
    /// `resources [--no-values] [-v]`: the resource table.
    case resources(noValues: Bool = false, verbose: Bool = false)
    /// `chunks`: the chunks of the compiled `resources.arsc`.
    case chunks
    /// `xmlstrings --file <file>`: the string pool of a compiled XML file in the APK.
    case xmlStrings(file: String)
    /// `xmltree --file <file>`: the tree of a compiled XML file in the APK.
    case xmlTree(file: String)
    /// `overlayable`: the APK's `<overlayable>` resources.
    case overlayable

    /// The subcommand and options this kind renders after `dump`.
    public var arguments: [String] {
        var args = ArgumentList()
        switch self {
        case .apc(let noValues, let verbose):
            args.append("apc")
            args.flag("--no-values", noValues)
            args.flag("-v", verbose)
        case .badging(let includeMetaData):
            args.append("badging")
            args.flag("--include-meta-data", includeMetaData)
        case .configurations:
            args.append("configurations")
        case .packageName:
            args.append("packagename")
        case .permissions:
            args.append("permissions")
        case .strings:
            args.append("strings")
        case .styleParents(let style):
            args.append(contentsOf: ["styleparents", "--style", style])
        case .resources(let noValues, let verbose):
            args.append("resources")
            args.flag("--no-values", noValues)
            args.flag("-v", verbose)
        case .chunks:
            args.append("chunks")
        case .xmlStrings(let file):
            args.append(contentsOf: ["xmlstrings", "--file", file])
        case .xmlTree(let file):
            args.append(contentsOf: ["xmltree", "--file", file])
        case .overlayable:
            args.append("overlayable")
        }
        return args.arguments
    }
}

/// A typed wrapper for the Android SDK's `aapt2`, limited to inspecting built APKs with `dump` and
/// printing the tool's version.
///
/// `aapt2` ships in `build-tools/<version>/`. Its `compile`, `link`, `optimize`, `convert`, and
/// `daemon` commands are internals of the Android Gradle plugin; reach them with ``custom(_:)``.
/// Selecting an operation replaces the previous one together with its ``trailingArguments(_:)``,
/// which go before the file.
///
/// ```swift
/// let badging = try await AAPT2(context: shell, buildToolsVersion: "37.0.0")
///     .dump(.badging(), path: "app-release.apk")
///     .run()
/// ```
public struct AAPT2: RunnableCommandFamily {
    private var spec: CommandSpec
    /// The files that end the selected operation, after its options and trailing arguments.
    private var paths: [String] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `aapt2` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `aapt2` executable. Any value other than the bare name `aapt2` (the
    ///     default) is used unchanged.
    ///   - buildToolsVersion: With the bare default name, looks up
    ///     `build-tools/<buildToolsVersion>/aapt2` in `ANDROID_HOME` or `ANDROID_SDK_ROOT` from the
    ///     shell context's environment. `nil`, or no such file, leaves `aapt2` to `PATH`. The wrapper
    ///     never picks a build-tools version itself.
    public init(context: ShellContext = ShellContext(), executablePath: String = "aapt2", buildToolsVersion: String? = nil) {
        self.spec = CommandSpec(
            executable: Self.resolveExecutable(executablePath, buildToolsVersion: buildToolsVersion, environment: context.environment),
            context: context
        )
    }

    /// Resolves `build-tools/<buildToolsVersion>/aapt2` under `ANDROID_HOME` / `ANDROID_SDK_ROOT`
    /// when `executablePath` is the bare tool name and a version is given, falling back to `aapt2`
    /// on `PATH`.
    static func resolveExecutable(
        _ executablePath: String = "aapt2",
        buildToolsVersion: String?,
        environment: [String: String],
        fileExists: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> String {
        AndroidSDK.resolve(
            executablePath,
            tool: "aapt2",
            relativePaths: buildToolsVersion.map { ["build-tools/\($0)/aapt2"] } ?? [],
            environment: environment,
            fileExists: fileExists
        )
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `aapt2` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `aapt2` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// `aapt2 dump <kind> [options] <path>`: print information from an APK or compiled resource.
    ///
    /// - Parameters:
    ///   - kind: What to print, with that subcommand's options.
    ///   - path: The APK (or, for ``AAPT2DumpKind/apc(noValues:verbose:)``, the compiled container)
    ///     to read. Further files go in ``trailingArguments(_:)``. `aapt2` reads any argument that
    ///     starts with `-` as an option and has no `--`, so write such a path as `./-app.apk`.
    public func dump(_ kind: AAPT2DumpKind, path: String) -> Self {
        select(["dump"] + kind.arguments, paths: [path])
    }

    /// `aapt2 version`: print the tool's version.
    public func version() -> Self {
        select(["version"], paths: [])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model (`compile`, `link`, `optimize`, `convert`,
    /// …). `arguments` replace the current operation and are passed as given.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments, paths: [])
    }

    /// Sets raw arguments placed after the selected operation's own options and before its file,
    /// replacing earlier ones, for a flag this wrapper does not model. Selecting another operation
    /// drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `aapt2` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(built.arguments)
            arguments.append(contentsOf: built.trailingArguments)
            arguments.append(contentsOf: paths)
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ arguments: [String], paths: [String]) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.paths = paths
        }
    }
}
