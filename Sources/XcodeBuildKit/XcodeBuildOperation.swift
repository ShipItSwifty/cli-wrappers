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

enum XcodeBuildOperation: Sendable, Equatable {
    case build(clean: Bool)
    case test
    case buildForTesting
    case testWithoutBuilding
    case archive(path: String?)
    case exportArchive(archivePath: String, exportPath: String?, exportOptionsPlist: String)
    case showBuildSettings(json: Bool)
    case showDestinations
    case clean
    case analyze
    case docbuild
    case resolvePackageDependencies
    case list(json: Bool)
    case version
    case showSDKs(json: Bool)
    case custom([String])
    case createXCFramework(inputs: [XcodeBuildXCFrameworkInput], output: String, allowInternalDistribution: Bool)

    var prefixArguments: [String] {
        switch self {
        case .exportArchive(let archivePath, let exportPath, let exportOptionsPlist):
            var arguments = ["-exportArchive", "-archivePath", archivePath]
            if let exportPath {
                arguments += ["-exportPath", exportPath]
            }
            arguments += ["-exportOptionsPlist", exportOptionsPlist]
            return arguments
        case .version:
            return ["-version"]
        case .createXCFramework(let inputs, let output, let allowInternalDistribution):
            var arguments = ["-create-xcframework"]
            arguments += inputs.flatMap(\.arguments)
            arguments += ["-output", output]
            if allowInternalDistribution {
                arguments.append("-allow-internal-distribution")
            }
            return arguments
        default:
            return []
        }
    }

    var argumentsAfterOptions: [String] {
        switch self {
        case .archive(let path):
            path.map { ["-archivePath", $0] } ?? []
        case .showBuildSettings(let json):
            json ? ["-showBuildSettings", "-json"] : ["-showBuildSettings"]
        case .showDestinations:
            ["-showdestinations"]
        case .resolvePackageDependencies:
            ["-resolvePackageDependencies"]
        case .list(let json):
            json ? ["-list", "-json"] : ["-list"]
        case .showSDKs(let json):
            json ? ["-showsdks", "-json"] : ["-showsdks"]
        default:
            []
        }
    }

    var buildActions: [String] {
        switch self {
        case .build(let clean):
            clean ? ["clean", "build"] : ["build"]
        case .test:
            ["test"]
        case .buildForTesting:
            ["build-for-testing"]
        case .testWithoutBuilding:
            ["test-without-building"]
        case .archive:
            ["archive"]
        case .clean:
            ["clean"]
        case .analyze:
            ["analyze"]
        case .docbuild:
            ["docbuild"]
        case .custom(let arguments):
            arguments
        default:
            []
        }
    }
}
