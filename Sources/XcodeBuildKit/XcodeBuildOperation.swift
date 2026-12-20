/// The Xcode container selected for an `xcodebuild` operation.
///
/// Pass one to ``XcodeBuild/container(_:)`` when the container is chosen dynamically. A command has
/// at most one container.
public enum XcodeBuildContainer: Sendable, Equatable, Hashable {
    /// An `.xcodeproj` container.
    case project(String)
    /// An `.xcworkspace` container.
    case workspace(String)

    /// The arguments this container renders: `-project <path>` or `-workspace <path>`.
    public var arguments: [String] {
        switch self {
        case .project(let path):
            ["-project", path]
        case .workspace(let path):
            ["-workspace", path]
        }
    }
}

/// One framework or library supplied to ``XcodeBuild/createXCFramework(inputs:output:allowInternalDistribution:)``.
public enum XcodeBuildXCFrameworkInput: Sendable, Equatable, Hashable {
    /// A framework input, optionally selected from an archive and followed by its debug symbols.
    case framework(path: String, archivePath: String? = nil, debugSymbols: [String] = [])
    /// A library input, optionally selected from an archive, with associated headers and debug symbols.
    case library(
        path: String,
        headersPath: String? = nil,
        archivePath: String? = nil,
        debugSymbols: [String] = []
    )

    /// The arguments this input renders, with its headers and debug symbols grouped after it.
    public var arguments: [String] {
        switch self {
        case .framework(let path, let archivePath, let debugSymbols):
            var arguments = archivePath.map { ["-archive", $0] } ?? []
            arguments += ["-framework", path]
            arguments += debugSymbols.flatMap { ["-debug-symbols", $0] }
            return arguments
        case .library(let path, let headersPath, let archivePath, let debugSymbols):
            var arguments = archivePath.map { ["-archive", $0] } ?? []
            arguments += ["-library", path]
            if let headersPath {
                arguments += ["-headers", headersPath]
            }
            arguments += debugSymbols.flatMap { ["-debug-symbols", $0] }
            return arguments
        }
    }
}

/// The selected `xcodebuild` operation, split by where its arguments render.
///
/// `XcodeBuild.command()` renders `prefixArguments`, the container, the options,
/// `argumentsAfterOptions`, the build settings, and then `buildActions`. A standalone operation
/// renders no container and no build settings, and only the options whose flag it accepts.
struct XcodeBuildOperation: Sendable, Equatable {
    /// The operation's flag and its values, placed before the container (`-exportArchive …`).
    var prefixArguments: [String] = []
    /// Arguments placed after the options (`-list -json`, `-archivePath <path>`).
    var argumentsAfterOptions: [String] = []
    /// Arguments placed after the build settings: build actions, an info item, or a custom operation.
    var buildActions: [String] = []
    /// For a usage form that reads no project, such as `-exportArchive` or `-version`, the option
    /// flags it accepts; `nil` for an operation on the container, which renders every option.
    var standaloneOptionFlags: Set<String>?

    /// Whether the operation reads no project, so the container and build settings are left out.
    var isStandalone: Bool { standaloneOptionFlags != nil }

    /// Build actions, in order.
    static func actions(_ actions: [XcodeBuildAction]) -> Self {
        Self(buildActions: actions.map(\.rawValue))
    }

    /// An operation that is a flag and its values, placed before the container.
    static func prefix(_ arguments: [String]) -> Self {
        Self(prefixArguments: arguments)
    }

    /// A usage form that reads no project: rendered without the container and build settings, and
    /// with only the options whose flag is in `optionFlags`.
    static func standalone(_ arguments: [String], optionFlags: Set<String> = []) -> Self {
        Self(prefixArguments: arguments, standaloneOptionFlags: optionFlags)
    }

    /// An operation that inspects the container, placed after the options.
    static func inspection(_ arguments: [String]) -> Self {
        Self(argumentsAfterOptions: arguments)
    }

    /// Whether `option` renders for this operation.
    func accepts(_ option: XcodeBuildOption) -> Bool {
        guard let standaloneOptionFlags else { return true }
        return option.arguments.first.map(standaloneOptionFlags.contains) ?? false
    }

    /// The options `-version` takes: the SDK whose version to report.
    static let versionOptionFlags: Set<String> = ["-sdk"]
    /// The options `-find-executable` and `-find-library` take: the SDK and toolchain to search.
    static let findOptionFlags: Set<String> = ["-sdk", "-toolchain"]
    /// The options `-exportArchive` takes: provisioning updates and App Store Connect API key
    /// authentication.
    static let exportArchiveOptionFlags: Set<String> = [
        "-allowProvisioningUpdates", "-allowProvisioningDeviceRegistration", "-authenticationKeyPath",
        "-authenticationKeyID", "-authenticationKeyIssuerID",
    ]
}
