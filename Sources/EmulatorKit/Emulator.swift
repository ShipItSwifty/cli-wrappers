import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for the Android `emulator` command-line tool.
///
/// Starts Android Virtual Devices (AVDs) and lists them. Every start option defaults to the
/// emulator's own default and renders nothing at that default.
///
/// ## Usage
/// ```swift
/// // Start an emulator without a window. It never exits on its own, so spawn it instead of
/// // running it; `run()` would wait forever.
/// let emulator = Emulator(context: shell).start(avd: "Pixel_8", noWindow: true, noAudio: true)
/// let process = try await emulator.spawn()
///
/// // Stop the emulator when finished, keeping what it printed
/// let log = await process.teardownAndWait()
/// ```
public struct Emulator: RunnableCommandFamily {
    private var spec: CommandSpec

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
    public init(context: ShellContext = ShellContext(), executablePath: String = "emulator") {
        self.spec = CommandSpec(
            executable: Self.resolveExecutable(executablePath, environment: context.environment),
            context: context
        )
    }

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
            relativePaths: ["emulator/emulator"],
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

    /// Builds the raw `emulator` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model (`-memory`, `-netdelay`, `-feature`, …). Selecting another
    /// operation drops them.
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
    ///     `emulator-<n>`. The emulator takes an even number from 5554 to 5682.
    public func start(
        avd: String,
        noWindow: Bool = false,
        noAudio: Bool = false,
        noBootAnim: Bool = false,
        gpu: EmulatorGPU? = nil,
        snapshot: EmulatorSnapshot = .loadAndSave,
        wipeData: Bool = false,
        readOnly: Bool = false,
        port: Int? = nil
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
        return operation(args.arguments)
    }

    /// `emulator -list-avds` — List the available AVDs, one name per line.
    public func listAVDs() -> Self {
        operation(["-list-avds"])
    }

    /// `emulator -version` — Report the emulator version.
    public func version() -> Self {
        operation(["-version"])
    }

    // MARK: - Private

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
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
