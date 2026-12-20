import Foundation
import SwiftyShell
internal import WrapperSupport

/// A page size `zipalign -P` aligns uncompressed `.so` files to, in kilobytes.
public enum ZipalignPageSize: Int, Sendable, Equatable, Hashable, CaseIterable {
    /// 4 KB pages.
    case kb4 = 4
    /// 16 KB pages.
    case kb16 = 16
    /// 64 KB pages.
    case kb64 = 64
}

/// How `zipalign` page-aligns uncompressed shared libraries (`.so` files). `-p` and `-P` cannot be
/// combined, so this is one value.
public enum ZipalignPageAlignment: Sendable, Equatable, Hashable {
    /// `-p`: align uncompressed `.so` files to 4 KB pages.
    case sharedLibraries4KB
    /// `-P <kb>`: align uncompressed `.so` files to the given page size.
    case sharedLibraries(ZipalignPageSize)

    /// The arguments this alignment renders.
    public var arguments: [String] {
        switch self {
        case .sharedLibraries4KB: ["-p"]
        case .sharedLibraries(let size): ["-P", String(size.rawValue)]
        }
    }
}

/// A typed wrapper for the Android SDK's `zipalign`, which aligns the uncompressed entries of a ZIP
/// archive such as an APK, or checks that they are aligned.
///
/// `zipalign` ships in `build-tools/<version>/`. It reads options only before its first operand, so
/// every operation renders its own flags, then ``verbose(_:)``'s `-v`, then
/// ``trailingArguments(_:)``, and the alignment and files last. ``verbose(_:)`` persists across operations.
///
/// When a file's path starts with `-`, `--` goes before the alignment so `zipalign` does not read
/// the path as an option. `zipalign` accepts `--` from build-tools 33.0.0; older releases reject
/// it, so `--` is left out for every other path.
///
/// ```swift
/// let aligned = try await Zipalign(context: shell, buildToolsVersion: "37.0.0")
///     .align("app-unaligned.apk", output: "app-aligned.apk", alignment: 4, pageAlignment: .sharedLibraries(.kb16))
///     .run()
/// ```
public struct Zipalign: RunnableCommandFamily {
    private var spec: CommandSpec
    private var selection: Selection?
    private var isVerbose = false

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `zipalign` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `zipalign` executable. Any value other than the bare name `zipalign`
    ///     (the default) is used unchanged.
    ///   - buildToolsVersion: With the bare default name, looks up
    ///     `build-tools/<buildToolsVersion>/zipalign` in `ANDROID_HOME` or `ANDROID_SDK_ROOT` from
    ///     the shell context's environment. `nil`, or no such file, leaves `zipalign` to `PATH`. The
    ///     wrapper never picks a build-tools version itself.
    public init(context: ShellContext = ShellContext(), executablePath: String = "zipalign", buildToolsVersion: String? = nil) {
        self.spec = CommandSpec(
            executable: Self.resolveExecutable(executablePath, buildToolsVersion: buildToolsVersion, environment: context.environment),
            context: context
        )
    }

    /// Resolves `build-tools/<buildToolsVersion>/zipalign` under `ANDROID_HOME` /
    /// `ANDROID_SDK_ROOT` when `executablePath` is the bare tool name and a version is given,
    /// falling back to `zipalign` on `PATH`.
    static func resolveExecutable(
        _ executablePath: String = "zipalign",
        buildToolsVersion: String?,
        environment: [String: String],
        fileExists: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> String {
        AndroidSDK.resolve(
            executablePath,
            tool: "zipalign",
            relativePaths: buildToolsVersion.map { ["build-tools/\($0)/zipalign"] } ?? [],
            environment: environment,
            fileExists: fileExists
        )
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `zipalign` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `zipalign` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `-v`: verbose output. Rendered after the operation's flags and before its operands; with
    /// ``custom(_:)`` it comes first.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    // MARK: - Operations

    /// **Mutating**: `zipalign [-f] [-p|-P <kb>] [-z] [-v] <alignment> <input> <output>`: write an
    /// aligned copy of `input` to `output`.
    ///
    /// - Parameters:
    ///   - path: The archive to align.
    ///   - output: Where to write the aligned archive.
    ///   - alignment: The alignment in bytes; `4` gives 32-bit alignment.
    ///   - pageAlignment: Page-align uncompressed `.so` files, with `-p` or `-P <kb>`.
    ///   - overwrite: Pass `-f` to overwrite an existing `output`.
    ///   - zopfli: Pass `-z` to recompress with Zopfli.
    public func align(
        _ path: String,
        output: String,
        alignment: Int,
        pageAlignment: ZipalignPageAlignment? = nil,
        overwrite: Bool = false,
        zopfli: Bool = false
    ) -> Self {
        var flags = ArgumentList()
        flags.flag("-f", overwrite)
        flags.append(contentsOf: pageAlignment?.arguments ?? [])
        flags.flag("-z", zopfli)
        return select(Selection(flags: flags.arguments, operands: [String(alignment), path, output]))
    }

    /// `zipalign -c [-p|-P <kb>] [-v] <alignment> <input>`: check that `input` is aligned without
    /// changing it. Exits non-zero when it is not.
    ///
    /// - Parameters:
    ///   - path: The archive to check.
    ///   - alignment: The alignment in bytes; `4` gives 32-bit alignment.
    ///   - pageAlignment: Also check the page alignment of uncompressed `.so` files, with `-p` or
    ///     `-P <kb>`.
    public func check(_ path: String, alignment: Int, pageAlignment: ZipalignPageAlignment? = nil) -> Self {
        var flags = ArgumentList(["-c"])
        flags.append(contentsOf: pageAlignment?.arguments ?? [])
        return select(Selection(flags: flags.arguments, operands: [String(alignment), path]))
    }

    // MARK: - Escape hatches

    /// Selects an invocation this wrapper does not model. `arguments` replace the current operation
    /// and follow ``verbose(_:)``'s `-v`, when set.
    public func custom(_ arguments: [String]) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.selection = nil
        }
    }

    /// Sets raw arguments placed after the selected operation's flags and before its operands,
    /// replacing earlier ones, for a flag this wrapper does not model. Selecting another operation
    /// drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `zipalign` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            guard let selection else {
                built.globalArguments = flag("-v", isVerbose)
                return
            }
            var arguments = ArgumentList(selection.flags)
            arguments.flag("-v", isVerbose)
            arguments.append(contentsOf: built.trailingArguments)
            arguments.flag("--", selection.operands.contains { $0.hasPrefix("-") })
            arguments.append(contentsOf: selection.operands)
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ selection: Selection) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.selection = selection
        }
    }

    /// A modelled `zipalign` invocation: its flags and its operands.
    private struct Selection: Sendable {
        var flags: [String]
        var operands: [String]
    }
}
