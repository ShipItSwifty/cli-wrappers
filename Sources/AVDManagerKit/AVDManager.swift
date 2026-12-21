import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the Android SDK's `avdmanager`, which creates and lists Android Virtual
/// Devices. Booting an AVD is `EmulatorKit`'s job.
///
/// Global options (``silent(_:)``, ``verbose(_:)``, ``clearCache(_:)``) render before the action
/// and persist when another action is selected; selecting an action replaces the previous one.
///
/// ```swift
/// let output = try await AVDManager(context: shell)
///     .createAVD(name: "Pixel_8", package: "system-images;android-35;google_apis;arm64-v8a", device: "pixel_8")
///     .run()
/// ```
public struct AVDManager: RunnableCommandFamily {
    private var spec: CommandSpec
    private var isSilent = false
    private var isVerbose = false
    private var clearsCache = false

    /// Candidate locations under the SDK root, newest layout first.
    static let sdkRelativePaths = ["cmdline-tools/latest/bin/avdmanager", "tools/bin/avdmanager"]

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `avdmanager` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `avdmanager` executable. The bare name `avdmanager` (the default) is
    ///     looked up as `cmdline-tools/latest/bin/avdmanager`, then `tools/bin/avdmanager`, under
    ///     `ANDROID_HOME` or `ANDROID_SDK_ROOT` from the shell context's environment and otherwise
    ///     left to `PATH`; any other value is used unchanged.
    ///   - searchesAndroidSDK: `true` (the default) resolves the bare name `avdmanager` through the SDK
    ///     directories as described above. `false` skips that lookup, so `executablePath` is used
    ///     unchanged and a bare name is left to `PATH` even when the SDK contains the file.
    public init(
        context: ShellContext = ShellContext(),
        executablePath: String = "avdmanager",
        searchesAndroidSDK: Bool = true
    ) {
        self.spec = CommandSpec(
            executable: searchesAndroidSDK ? Self.resolveExecutable(executablePath, environment: context.environment) : executablePath,
            context: context
        )
    }

    /// Resolves the SDK's `avdmanager` from `ANDROID_HOME` / `ANDROID_SDK_ROOT` when
    /// `executablePath` is the bare tool name, falling back to `avdmanager` on `PATH`.
    static func resolveExecutable(
        _ executablePath: String = "avdmanager",
        environment: [String: String],
        fileExists: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> String {
        AndroidSDK.resolve(
            executablePath,
            tool: "avdmanager",
            relativePaths: sdkRelativePaths,
            environment: environment,
            fileExists: fileExists
        )
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `avdmanager` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `avdmanager` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--silent`: show errors only.
    public func silent(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isSilent = enabled }
    }

    /// `--verbose`: show errors, warnings, and all messages.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    /// `--clear-cache`: clear the SDK Manager repository manifest cache.
    public func clearCache(_ enabled: Bool = true) -> Self {
        modified(self) { $0.clearsCache = enabled }
    }

    // MARK: - Operations

    /// `avdmanager list` — List the installed targets, the AVDs, and the hardware profiles.
    public func list() -> Self {
        operation(["list"])
    }

    /// `avdmanager list avd [--compact] [--null]` — List the existing AVDs.
    ///
    /// - Parameters:
    ///   - compact: Pass `--compact` to print one name per line.
    ///   - null: Pass `--null` to end each compact line with `\0` instead of a newline, for
    ///     `xargs -0`. `avdmanager` uses it only with `compact`.
    public func listAVDs(compact: Bool = false, null: Bool = false) -> Self {
        listOperation("avd", compact: compact, null: null)
    }

    /// `avdmanager list device [--compact] [--null]` — List the hardware profiles.
    ///
    /// - Parameters:
    ///   - compact: Pass `--compact` to print one id per line.
    ///   - null: Pass `--null` to end each compact line with `\0` instead of a newline.
    ///     `avdmanager` uses it only with `compact`.
    public func listDeviceProfiles(compact: Bool = false, null: Bool = false) -> Self {
        listOperation("device", compact: compact, null: null)
    }

    /// `avdmanager list target [--compact] [--null]` — List the installed targets.
    ///
    /// - Parameters:
    ///   - compact: Pass `--compact` to print one target per line.
    ///   - null: Pass `--null` to end each compact line with `\0` instead of a newline.
    ///     `avdmanager` uses it only with `compact`.
    public func listTargets(compact: Bool = false, null: Bool = false) -> Self {
        listOperation("target", compact: compact, null: null)
    }

    /// **Mutating**: `avdmanager create avd --name <name> --package <package> [options]` — Create an AVD.
    ///
    /// `avdmanager` asks whether to create a custom hardware profile; answer on stdin (for example
    /// `no`) when running without a terminal.
    ///
    /// - Parameters:
    ///   - name: Name of the new AVD.
    ///   - package: SDK package of the system image, e.g. `system-images;android-35;google_apis;arm64-v8a`.
    ///   - device: Pass `--device` with a hardware profile id or index, e.g. `pixel_8`.
    ///   - tag: Pass `--tag` to choose the system image tag when the platform has several.
    ///   - abi: Pass `--abi` to choose the ABI when the platform has several.
    ///   - skin: Pass `--skin` with a skin name.
    ///   - sdcard: Pass `--sdcard` with the path of an SD card image or the size of a new one.
    ///   - path: Pass `--path` with the directory to create the AVD in.
    ///   - force: Pass `--force` to overwrite an AVD with the same name.
    public func createAVD(
        name: String,
        package: String,
        device: String? = nil,
        tag: String? = nil,
        abi: String? = nil,
        skin: String? = nil,
        sdcard: String? = nil,
        path: String? = nil,
        force: Bool = false
    ) -> Self {
        var args = ArgumentList(["create", "avd", "--name", name, "--package", package])
        args.option("--device", device)
        args.option("--tag", tag)
        args.option("--abi", abi)
        args.option("--skin", skin)
        args.option("--sdcard", sdcard)
        args.option("--path", path)
        args.flag("--force", force)
        return operation(args.arguments)
    }

    /// **Mutating**: `avdmanager delete avd --name <name>` — Delete an AVD.
    public func deleteAVD(name: String) -> Self {
        operation(["delete", "avd", "--name", name])
    }

    /// **Mutating**: `avdmanager move avd --name <name> [--rename <new>] [--path <dir>]` — Rename or
    /// relocate an AVD.
    ///
    /// - Parameters:
    ///   - name: Name of the AVD to move or rename.
    ///   - rename: Pass `--rename` with the AVD's new name.
    ///   - path: Pass `--path` with the AVD's new directory.
    public func moveAVD(name: String, rename: String? = nil, path: String? = nil) -> Self {
        var args = ArgumentList(["move", "avd", "--name", name])
        args.option("--rename", rename)
        args.option("--path", path)
        return operation(args.arguments)
    }

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// configured global options are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `avdmanager` command, global options first. Pure: launches nothing.
    public func command() -> Command {
        var options = ArgumentList()
        options.flag("--silent", isSilent)
        options.flag("--verbose", isVerbose)
        options.flag("--clear-cache", clearsCache)
        return modified(spec) { $0.globalArguments = options.arguments }.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }

    private func listOperation(_ object: String, compact: Bool, null: Bool) -> Self {
        var args = ArgumentList(["list", object])
        args.flag("--compact", compact)
        args.flag("--null", null)
        return operation(args.arguments)
    }
}
