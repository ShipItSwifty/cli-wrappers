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
/// `argumentsAfterOptions`, the build settings, and then `buildActions`.
struct XcodeBuildOperation: Sendable, Equatable {
    /// The operation's flag and its values, placed before the container (`-exportArchive …`).
    var prefixArguments: [String] = []
    /// Arguments placed after the options (`-list -json`, `-archivePath <path>`).
    var argumentsAfterOptions: [String] = []
    /// Arguments placed after the build settings: build actions, an info item, or a custom operation.
    var buildActions: [String] = []

    /// Build actions, in order.
    static func actions(_ actions: [XcodeBuildAction]) -> Self {
        Self(buildActions: actions.map(\.rawValue))
    }

    /// An operation that is a flag and its values, placed before the container.
    static func prefix(_ arguments: [String]) -> Self {
        Self(prefixArguments: arguments)
    }

    /// An operation that inspects the container, placed after the options.
    static func inspection(_ arguments: [String]) -> Self {
        Self(argumentsAfterOptions: arguments)
    }
}
