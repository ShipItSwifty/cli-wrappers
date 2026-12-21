import Foundation
import SwiftyShell
internal import WrapperSupport

/// What `apkanalyzer manifest` prints: one verb of the `manifest` subject.
public enum ApkManifestQuery: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `print`: the whole manifest as XML.
    case print
    /// `application-id`: the application id.
    case applicationID = "application-id"
    /// `version-name`: the version name.
    case versionName = "version-name"
    /// `version-code`: the version code.
    case versionCode = "version-code"
    /// `min-sdk`: the minimum SDK level.
    case minSDK = "min-sdk"
    /// `target-sdk`: the target SDK level.
    case targetSDK = "target-sdk"
    /// `permissions`: the permissions the app uses.
    case permissions
    /// `debuggable`: whether the app is debuggable.
    case debuggable
}

/// A typed wrapper for the Android SDK's `apkanalyzer`, which inspects a built APK: sizes, files,
/// manifest values, DEX contents, and resources.
///
/// `apkanalyzer` is a Java program: it needs a JDK, found through `JAVA_HOME` or `PATH` in the
/// shell context's environment.
///
/// Every operation renders `apkanalyzer [--human-readable] <subject> <verb> [options] [--] <apk>`,
/// with `--` before the APKs when one of their paths starts with `-`, so `apkanalyzer` does not
/// read it as an option. The global ``humanReadable(_:)`` option persists across operations;
/// selecting an operation replaces the previous one together with its ``trailingArguments(_:)``,
/// which go before the APK.
///
/// ```swift
/// let output = try await ApkAnalyzer(context: shell)
///     .manifest("app/build/outputs/apk/release/app-release.apk", query: .versionName)
///     .run()
/// ```
public struct ApkAnalyzer: RunnableCommandFamily {
    private var spec: CommandSpec
    /// The APKs that end the selected operation, after its options and trailing arguments.
    private var paths: [String] = []
    private var isHumanReadable = false

    /// Candidate locations under the SDK root, newest layout first.
    static let sdkRelativePaths = ["cmdline-tools/latest/bin/apkanalyzer", "tools/bin/apkanalyzer"]

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `apkanalyzer` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `apkanalyzer` executable. The bare name `apkanalyzer` (the default)
    ///     is looked up as `cmdline-tools/latest/bin/apkanalyzer`, then `tools/bin/apkanalyzer`,
    ///     under `ANDROID_HOME` or `ANDROID_SDK_ROOT` from the shell context's environment and
    ///     otherwise left to `PATH`; any other value is used unchanged.
    ///   - searchesAndroidSDK: `true` (the default) resolves the bare name `apkanalyzer` through the SDK
    ///     directories as described above. `false` skips that lookup, so `executablePath` is used
    ///     unchanged and a bare name is left to `PATH` even when the SDK contains the file.
    public init(
        context: ShellContext = ShellContext(),
        executablePath: String = "apkanalyzer",
        searchesAndroidSDK: Bool = true
    ) {
        self.spec = CommandSpec(
            executable: searchesAndroidSDK ? Self.resolveExecutable(executablePath, environment: context.environment) : executablePath,
            context: context
        )
    }

    /// Resolves the SDK's `apkanalyzer` from `ANDROID_HOME` / `ANDROID_SDK_ROOT` when
    /// `executablePath` is the bare tool name, falling back to `apkanalyzer` on `PATH`.
    static func resolveExecutable(
        _ executablePath: String = "apkanalyzer",
        environment: [String: String],
        fileExists: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }
    ) -> String {
        AndroidSDK.resolve(
            executablePath,
            tool: "apkanalyzer",
            relativePaths: sdkRelativePaths,
            environment: environment,
            fileExists: fileExists
        )
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `apkanalyzer` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `apkanalyzer` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--human-readable`: print sizes in a human-readable format. A global option, rendered before
    /// the subject.
    public func humanReadable(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isHumanReadable = enabled }
    }

    // MARK: - apk

    /// `apkanalyzer apk summary <apk>`: the application id, version code, and version name.
    public func apkSummary(_ path: String) -> Self {
        select(["apk", "summary"], paths: [path])
    }

    /// `apkanalyzer apk file-size <apk>`: the APK's file size.
    public func apkFileSize(_ path: String) -> Self {
        select(["apk", "file-size"], paths: [path])
    }

    /// `apkanalyzer apk download-size <apk>`: an estimate of the APK's download size.
    public func apkDownloadSize(_ path: String) -> Self {
        select(["apk", "download-size"], paths: [path])
    }

    /// `apkanalyzer apk features [--not-required] <apk>`: the features the APK uses.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - notRequired: Pass `--not-required` to include features marked as not required.
    public func apkFeatures(_ path: String, notRequired: Bool = false) -> Self {
        var args = ArgumentList(["apk", "features"])
        args.flag("--not-required", notRequired)
        return select(args.arguments, paths: [path])
    }

    /// `apkanalyzer apk compare [--different-only] [--files-only] [--patch-size] <old> <new>`:
    /// compare the sizes of two APKs.
    ///
    /// - Parameters:
    ///   - oldPath: The APK to compare from.
    ///   - newPath: The APK to compare to.
    ///   - differentOnly: Pass `--different-only` to print only directories and files that differ.
    ///   - filesOnly: Pass `--files-only` to leave directory entries out.
    ///   - patchSize: Pass `--patch-size` to show an estimate of the file-by-file patch instead of
    ///     the raw difference.
    public func apkCompare(
        _ oldPath: String,
        to newPath: String,
        differentOnly: Bool = false,
        filesOnly: Bool = false,
        patchSize: Bool = false
    ) -> Self {
        var args = ArgumentList(["apk", "compare"])
        args.flag("--different-only", differentOnly)
        args.flag("--files-only", filesOnly)
        args.flag("--patch-size", patchSize)
        return select(args.arguments, paths: [oldPath, newPath])
    }

    // MARK: - files

    /// `apkanalyzer files list [--raw-size] [--download-size] [--files-only] <apk>`: the files in
    /// the APK.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - rawSize: Pass `--raw-size` to show the raw size of each file.
    ///   - downloadSize: Pass `--download-size` to show the estimated download size of each file.
    ///   - filesOnly: Pass `--files-only` to leave directory entries out.
    public func filesList(_ path: String, rawSize: Bool = false, downloadSize: Bool = false, filesOnly: Bool = false) -> Self {
        var args = ArgumentList(["files", "list"])
        args.flag("--raw-size", rawSize)
        args.flag("--download-size", downloadSize)
        args.flag("--files-only", filesOnly)
        return select(args.arguments, paths: [path])
    }

    /// `apkanalyzer files cat --file <file> <apk>`: print one file from the APK to stdout.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - file: The file's path inside the APK, e.g. `/AndroidManifest.xml`.
    public func filesCat(_ path: String, file: String) -> Self {
        select(["files", "cat", "--file", file], paths: [path])
    }

    // MARK: - manifest

    /// `apkanalyzer manifest <query> <apk>`: one value from the APK's manifest, or the whole
    /// manifest with ``ApkManifestQuery/print``.
    public func manifest(_ path: String, query: ApkManifestQuery) -> Self {
        select(["manifest", query.rawValue], paths: [path])
    }

    // MARK: - dex

    /// `apkanalyzer dex list <apk>`: the DEX files in the APK.
    public func dexList(_ path: String) -> Self {
        select(["dex", "list"], paths: [path])
    }

    /// `apkanalyzer dex references [--files <dex>]… <apk>`: the number of references in the DEX
    /// files.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - files: DEX file names to include, one `--files` per name. Empty includes every DEX file.
    public func dexReferences(_ path: String, files: [String] = []) -> Self {
        var args = ArgumentList(["dex", "references"])
        args.repeated("--files", files)
        return select(args.arguments, paths: [path])
    }

    /// `apkanalyzer dex packages [options] <apk>`: the class tree from the DEX files.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - definedOnly: Pass `--defined-only` to include only classes defined in the APK.
    ///   - showRemoved: Pass `--show-removed` to show classes and members ProGuard removed.
    ///   - files: DEX file names to include, one `--files` per name. Empty includes every DEX file.
    ///   - proguardFolder: Pass `--proguard-folder` with the ProGuard output folder to search for
    ///     mappings.
    ///   - proguardMappings: Pass `--proguard-mappings` with the ProGuard mappings file.
    ///   - proguardSeeds: Pass `--proguard-seeds` with the ProGuard seeds file.
    ///   - proguardUsages: Pass `--proguard-usages` with the ProGuard usages file.
    public func dexPackages(
        _ path: String,
        definedOnly: Bool = false,
        showRemoved: Bool = false,
        files: [String] = [],
        proguardFolder: String? = nil,
        proguardMappings: String? = nil,
        proguardSeeds: String? = nil,
        proguardUsages: String? = nil
    ) -> Self {
        var args = ArgumentList(["dex", "packages"])
        args.flag("--defined-only", definedOnly)
        args.flag("--show-removed", showRemoved)
        args.repeated("--files", files)
        args.option("--proguard-folder", proguardFolder)
        args.option("--proguard-mappings", proguardMappings)
        args.option("--proguard-seeds", proguardSeeds)
        args.option("--proguard-usages", proguardUsages)
        return select(args.arguments, paths: [path])
    }

    /// `apkanalyzer dex code --class <class> [--method <method>] [options] <apk>`: the bytecode of a
    /// class or method, in smali format.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - className: The fully qualified class name to decompile.
    ///   - method: Pass `--method` with the method to decompile, written `name(params)returnType`,
    ///     e.g. `someMethod(Ljava/lang/String;I)V`.
    ///   - proguardFolder: Pass `--proguard-folder` with the ProGuard output folder to search for
    ///     mappings.
    ///   - proguardMappings: Pass `--proguard-mappings` with the ProGuard mappings file.
    public func dexCode(
        _ path: String,
        class className: String,
        method: String? = nil,
        proguardFolder: String? = nil,
        proguardMappings: String? = nil
    ) -> Self {
        var args = ArgumentList(["dex", "code", "--class", className])
        args.option("--method", method)
        args.option("--proguard-folder", proguardFolder)
        args.option("--proguard-mappings", proguardMappings)
        return select(args.arguments, paths: [path])
    }

    // MARK: - resources

    /// `apkanalyzer resources packages <apk>`: the packages in the resource table.
    public func resourcesPackages(_ path: String) -> Self {
        select(["resources", "packages"], paths: [path])
    }

    /// `apkanalyzer resources configs --type <type> [--package <package>] <apk>`: the configurations
    /// of a resource type.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - type: The resource type, e.g. `string`.
    ///   - package: Pass `--package` with the resource table package name.
    public func resourcesConfigs(_ path: String, type: String, package: String? = nil) -> Self {
        var args = ArgumentList(["resources", "configs", "--type", type])
        args.option("--package", package)
        return select(args.arguments, paths: [path])
    }

    /// `apkanalyzer resources value --type <type> --name <name> --config <config> [--package
    /// <package>] <apk>`: one resource's value.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - type: The resource type, e.g. `string`.
    ///   - name: The resource name.
    ///   - config: The resource configuration, e.g. `default`.
    ///   - package: Pass `--package` with the resource table package name.
    public func resourcesValue(_ path: String, type: String, name: String, config: String, package: String? = nil) -> Self {
        var args = ArgumentList(["resources", "value", "--type", type, "--name", name, "--config", config])
        args.option("--package", package)
        return select(args.arguments, paths: [path])
    }

    /// `apkanalyzer resources names --type <type> --config <config> [--package <package>] <apk>`:
    /// the resource names of a type.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - type: The resource type, e.g. `string`.
    ///   - config: The resource configuration, e.g. `default`.
    ///   - package: Pass `--package` with the resource table package name.
    public func resourcesNames(_ path: String, type: String, config: String, package: String? = nil) -> Self {
        var args = ArgumentList(["resources", "names", "--type", type, "--config", config])
        args.option("--package", package)
        return select(args.arguments, paths: [path])
    }

    /// `apkanalyzer resources xml --file <file> <apk>`: the human-readable form of a binary XML file.
    ///
    /// - Parameters:
    ///   - path: The APK to inspect.
    ///   - file: The XML file's path inside the APK, e.g. `/res/layout/activity_main.xml`.
    public func resourcesXML(_ path: String, file: String) -> Self {
        select(["resources", "xml", "--file", file], paths: [path])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model (`dex reference-tree`, …). `arguments`
    /// replace the current operation and are passed as given; ``humanReadable(_:)`` is kept.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments, paths: [])
    }

    /// Sets raw arguments placed after the selected operation's own options and before its APK,
    /// replacing earlier ones, for a flag this wrapper does not model. Selecting another operation
    /// drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `apkanalyzer` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            built.globalArguments = flag("--human-readable", isHumanReadable)
            var arguments = ArgumentList(built.arguments)
            arguments.append(contentsOf: built.trailingArguments)
            arguments.flag("--", paths.contains { $0.hasPrefix("-") })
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
