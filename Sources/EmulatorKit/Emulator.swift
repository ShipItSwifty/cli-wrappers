import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for the Android `emulator` command-line tool.
///
/// Starts Android Virtual Devices (AVDs), lists them and their snapshots, and prints the emulator's
/// help. Every start option defaults to the emulator's own default and renders nothing at that
/// default.
///
/// The common start flags are parameters of ``start(avd:noWindow:noAudio:noBootAnim:gpu:snapshot:wipeData:readOnly:port:qemuArguments:)``;
/// every other documented flag is an ``EmulatorOption`` added with ``option(_:)`` or
/// ``options(_:)``. Options persist when another operation is selected and render only for the
/// operations that run against an AVD (``start(avd:noWindow:noAudio:noBootAnim:gpu:snapshot:wipeData:readOnly:port:qemuArguments:)``,
/// ``listSnapshots(avd:)``, ``listWebcams(avd:)``, ``checkSnapshotLoadable(avd:snapshot:)``).
///
/// ## Usage
/// ```swift
/// // Start an emulator without a window. It never exits on its own, so spawn it instead of
/// // running it; `run()` would wait forever.
/// let emulator = Emulator(context: shell)
///     .options([.memory(megabytes: 4096), .netspeed(.lte), .prop("persist.example.flag", "1")])
///     .start(avd: "Pixel_8", noWindow: true, noAudio: true)
/// let process = try await emulator.spawn()
///
/// // Stop the emulator when finished, keeping what it printed
/// let log = await process.teardownAndWait()
/// ```
public struct Emulator: RunnableCommandFamily {
    private var spec: CommandSpec
    private var startOptions: [EmulatorOption] = []
    private var operationTakesOptions = false
    private var qemuArguments: [String] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    // MARK: - Init

    /// Creates an `Emulator` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `emulator` executable. The bare name `emulator` (the default) is
    ///     looked up as `$ANDROID_HOME/emulator/emulator` (or `$ANDROID_SDK_ROOT/…`) from the shell
    ///     context's environment, because the SDK does not put `emulator/` on `PATH`, and is
    ///     otherwise left to `PATH`; any other value is used unchanged.
    ///   - searchesAndroidSDK: `true` (the default) resolves the bare name `emulator` through the SDK
    ///     directories as described above. `false` skips that lookup, so `executablePath` is used
    ///     unchanged and a bare name is left to `PATH` even when the SDK contains the file.
    public init(
        context: ShellContext = ShellContext(),
        executablePath: String = "emulator",
        searchesAndroidSDK: Bool = true
    ) {
        self.spec = CommandSpec(
            executable: searchesAndroidSDK ? Self.resolveExecutable(executablePath, environment: context.environment) : executablePath,
            context: context
        )
    }

    /// Candidate locations under the SDK root.
    static let sdkRelativePaths = ["emulator/emulator"]

    /// Resolves the SDK's `emulator` binary from `ANDROID_HOME` / `ANDROID_SDK_ROOT` when
    /// `executablePath` is the bare tool name, falling back to `emulator` on `PATH`.
    static func resolveExecutable(
        _ executablePath: String = "emulator",
        environment: [String: String],
        fileExists: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> String {
        AndroidSDK.resolve(
            executablePath,
            tool: "emulator",
            relativePaths: sdkRelativePaths,
            environment: environment,
            fileExists: fileExists
        )
    }

    // MARK: - RunnableCommandFamily

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `emulator` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `emulator` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    /// Builds the raw `emulator` command: the operation, then the configured options when the
    /// operation runs against an AVD, then ``trailingArguments(_:)``, then `-qemu` and its
    /// arguments. Pure: launches nothing.
    public func command() -> Command {
        var rendered = spec
        if operationTakesOptions {
            rendered.arguments += startOptions.flatMap(\.arguments)
        }
        if !qemuArguments.isEmpty {
            rendered.trailingArguments += ["-qemu"] + qemuArguments
        }
        return rendered.command()
    }

    // MARK: - Options

    /// Appends an option. Options render in the order they were added, after the operation's own
    /// arguments; one added twice renders twice, as the emulator's repeatable flags (`-prop`,
    /// `-feature`, `-unix-pipe`) need. They render only for operations that run against an AVD.
    public func option(_ option: EmulatorOption) -> Self {
        modified(self) { $0.startOptions.append(option) }
    }

    /// Appends several options, in order.
    public func options(_ values: [EmulatorOption]) -> Self {
        modified(self) { $0.startOptions += values }
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own and the configured options,
    /// replacing earlier ones, for a flag this wrapper does not model. They render before `-qemu`.
    /// Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    // MARK: - Operations

    /// **Mutating**: `emulator -avd <name> [options]` — Start an AVD.
    ///
    /// The emulator runs until it is shut down, so spawn the command instead of awaiting `run()`.
    ///
    /// - Parameters:
    ///   - avd: AVD name (as listed by ``listAVDs()`` or `avdmanager list avd`).
    ///   - noWindow: Pass `-no-window` to run without a display window. Needed on machines without
    ///     a display, where a windowed emulator exits at once.
    ///   - noAudio: Pass `-no-audio` to disable audio support.
    ///   - noBootAnim: Pass `-no-boot-anim` to skip the boot animation.
    ///   - gpu: Pass `-gpu <mode>` to override the AVD's GPU emulation mode.
    ///   - snapshot: Quick-boot snapshot handling. The default, ``EmulatorSnapshot/loadAndSave``,
    ///     passes nothing.
    ///   - wipeData: Pass `-wipe-data` to reset user data to factory state.
    ///   - readOnly: Pass `-read-only` so several emulators can run from the same AVD concurrently.
    ///   - port: Pass `-port <n>` to pin the console port, which fixes the serial to
    ///     `emulator-<n>`. The port must be even; `emulator -help-port` gives the accepted range.
    ///   - qemuArguments: Arguments passed to QEMU after `-qemu`, rendered last. Empty passes no
    ///     `-qemu`.
    public func start(
        avd: String,
        noWindow: Bool = false,
        noAudio: Bool = false,
        noBootAnim: Bool = false,
        gpu: EmulatorGPU? = nil,
        snapshot: EmulatorSnapshot = .loadAndSave,
        wipeData: Bool = false,
        readOnly: Bool = false,
        port: Int? = nil,
        qemuArguments: [String] = []
    ) -> Self {
        var args = ArgumentList(["-avd", avd])
        args.flag("-no-window", noWindow)
        args.flag("-no-audio", noAudio)
        args.flag("-no-boot-anim", noBootAnim)
        args.option("-gpu", gpu?.rawValue)
        args.append(contentsOf: snapshot.arguments)
        args.flag("-wipe-data", wipeData)
        args.flag("-read-only", readOnly)
        args.option("-port", port)
        return modified(avdOperation(args.arguments)) { $0.qemuArguments = qemuArguments }
    }

    /// `emulator -list-avds` — List the available AVDs, one name per line.
    public func listAVDs() -> Self {
        operation(["-list-avds"])
    }

    /// `emulator -avd <name> -snapshot-list` — Print the AVD's snapshots and exit.
    ///
    /// The `ID` and `TAG` columns are the names ``EmulatorOption/snapshot(_:)`` accepts.
    public func listSnapshots(avd: String) -> Self {
        avdOperation(["-avd", avd, "-snapshot-list"])
    }

    /// `emulator -avd <name> -webcam-list` — List the host web cameras the AVD can use for
    /// ``EmulatorOption/cameraBack(_:)`` and ``EmulatorOption/cameraFront(_:)``.
    public func listWebcams(avd: String) -> Self {
        avdOperation(["-avd", avd, "-webcam-list"])
    }

    /// `emulator -avd <name> -check-snapshot-loadable <snapshot>` — Check whether a snapshot can
    /// be loaded.
    ///
    /// - Parameters:
    ///   - avd: AVD name.
    ///   - snapshot: A snapshot name or the path of an exported snapshot TAR file.
    public func checkSnapshotLoadable(avd: String, snapshot: String) -> Self {
        avdOperation(["-avd", avd, "-check-snapshot-loadable", snapshot])
    }

    /// `emulator -version` — Report the emulator version.
    public func version() -> Self {
        operation(["-version"])
    }

    /// `emulator -help` or `emulator -help-<topic>` — Print the emulator's help.
    ///
    /// - Parameter topic: A help topic or a single option's help; `nil` prints the option list.
    public func help(_ topic: EmulatorHelpTopic? = nil) -> Self {
        operation([topic.map { "-help-\($0.rawValue)" } ?? "-help"])
    }

    /// `emulator -qemu -h` — Print the help of the bundled QEMU.
    public func qemuHelp() -> Self {
        operation(["-qemu", "-h"])
    }

    // MARK: - Private

    private func operation(_ values: [String]) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.operationTakesOptions = false
            $0.qemuArguments = []
        }
    }

    /// Selects an operation that runs against an AVD, so the configured options render with it.
    private func avdOperation(_ values: [String]) -> Self {
        modified(operation(values)) { $0.operationTakesOptions = true }
    }
}

/// How the emulator uses its quick-boot snapshot.
public enum EmulatorSnapshot: Sendable, Equatable, Hashable, CaseIterable {
    /// Load the snapshot at boot and save it on exit (the emulator's default; passes nothing).
    case loadAndSave
    /// Load the snapshot for a fast boot but never save, so state does not accumulate (`-no-snapshot-save`).
    case loadOnly
    /// Cold boot, but save on exit (`-no-snapshot-load`).
    case saveOnly
    /// Cold boot and never save (`-no-snapshot`).
    case disabled

    /// The arguments this mode renders.
    public var arguments: [String] {
        switch self {
        case .loadAndSave: []
        case .loadOnly: ["-no-snapshot-save"]
        case .saveOnly: ["-no-snapshot-load"]
        case .disabled: ["-no-snapshot"]
        }
    }
}

/// A GPU emulation mode for `emulator -gpu`.
///
/// The accepted modes change between emulator releases; `emulator -help-gpu` lists the installed
/// emulator's. Older releases also take modes such as `swiftshader_indirect`, which
/// ``init(_:)`` passes through.
public struct EmulatorGPU: Sendable, Equatable, Hashable {
    /// The mode name passed to `-gpu`.
    public let rawValue: String

    /// Creates a mode the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `auto`: let the emulator choose a renderer.
    public static let auto = Self("auto")
    /// `host`: use the host's GPU drivers.
    public static let host = Self("host")
    /// `software`: the default software renderer.
    public static let software = Self("software")
    /// `lavapipe`: Lavapipe for Vulkan with a software GLES backend.
    public static let lavapipe = Self("lavapipe")
    /// `swiftshader`: SwiftShader for GLES and Vulkan.
    public static let swiftshader = Self("swiftshader")
    /// `swangle`: ANGLE on SwiftShader for GLES, SwiftShader for Vulkan.
    public static let swangle = Self("swangle")
}
