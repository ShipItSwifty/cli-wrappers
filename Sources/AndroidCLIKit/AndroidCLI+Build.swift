import Foundation
internal import WrapperSupport

// MARK: - Build, preview, and artifact analysis commands

extension AndroidCLI {

    /// **Mutating**: `android build [<reference>] [-- <build_args>]` — Detect the workspace's build
    /// system and build a target with it.
    ///
    /// - Parameters:
    ///   - reference: The workspace and target to build. `nil` builds the default target of the
    ///     workspace in the current directory.
    ///   - buildArguments: Arguments passed verbatim to the build system after `--`, e.g.
    ///     `["--offline"]`.
    public func build(reference: AndroidCLIBuildReference? = nil, buildArguments: [String] = []) -> Self {
        operation(["build"] + (reference?.arguments ?? []), passthrough: buildArguments)
    }

    /// `android analyze [--analysis=<categories>] [--format=<format>] -- <path>…` — Report build,
    /// structure, and optimization details of AAB, APK, AAR, or JAR files.
    ///
    /// `--` keeps a path that starts with `-` from being read as an option.
    ///
    /// - Parameters:
    ///   - paths: The artifacts to analyze.
    ///   - analysis: Pass `--analysis` with these categories, joined with commas. Empty runs every
    ///     category.
    ///   - format: Pass `--format` for machine-readable output. `nil` prints a human-readable summary.
    public func analyze(
        paths: [String],
        analysis: [AndroidCLIAnalysisCategory] = [],
        format: AndroidCLIAnalyzeFormat? = nil
    ) -> Self {
        var args = ArgumentList(["analyze"])
        args.commaSeparated("--analysis", analysis.map(\.rawValue))
        args.equalsOption("--format", format?.rawValue)
        return operation(args.arguments, passthrough: paths)
    }

    /// **Mutating**: `android preview list [--all] [--format=<format>] [<reference>] [-- <build_args>]`
    /// — Compile a target and list its Jetpack Compose `@Preview` functions.
    ///
    /// - Parameters:
    ///   - reference: The workspace and target to inspect. `nil` uses the default target of the
    ///     workspace in the current directory.
    ///   - buildArguments: Arguments passed verbatim to the build system after `--`.
    ///   - all: Pass `--all` to include previews from the target's workspace dependencies.
    ///   - format: Pass `--format`. `nil` keeps the tool's default, `text`.
    public func previewList(
        reference: AndroidCLIBuildReference? = nil,
        buildArguments: [String] = [],
        all: Bool = false,
        format: AndroidCLIOutputFormat? = nil
    ) -> Self {
        var args = ArgumentList(["preview", "list"])
        args.flag("--all", all)
        args.equalsOption("--format", format?.rawValue)
        args.append(contentsOf: reference?.arguments ?? [])
        return operation(args.arguments, passthrough: buildArguments)
    }

    /// **Mutating**: `android preview render [options] [<reference>] [-- <build_args>]` — Build a
    /// target and render its Jetpack Compose `@Preview` functions offscreen, without a device or IDE.
    ///
    /// - Parameters:
    ///   - reference: The workspace and target to build. `nil` uses the default target of the
    ///     workspace in the current directory.
    ///   - buildArguments: Arguments passed verbatim to the build system after `--`.
    ///   - fqns: The fully qualified names of the previews to render, one `--fqn` each, e.g.
    ///     `com.example.app.HomeScreenKt.HomeScreenPreview`. The tool requires at least one.
    ///   - artifacts: What to write for each preview. The default, ``AndroidCLIPreviewArtifacts/image``,
    ///     passes nothing.
    ///   - output: Pass `--output` with the directory or file to write to. The tool defaults to a
    ///     temporary directory.
    ///   - daemon: Pass `--daemon` to keep the renderer running in the background, so later renders
    ///     are faster. It shuts down after 10 minutes of inactivity.
    ///   - format: Pass `--format`. `nil` keeps the tool's default, `text`.
    public func previewRender(
        reference: AndroidCLIBuildReference? = nil,
        buildArguments: [String] = [],
        fqns: [String],
        artifacts: AndroidCLIPreviewArtifacts = .image,
        output: String? = nil,
        daemon: Bool = false,
        format: AndroidCLIOutputFormat? = nil
    ) -> Self {
        var args = ArgumentList(["preview", "render"])
        args.repeatedEquals("--fqn", fqns)
        args.append(contentsOf: artifacts.arguments)
        args.equalsOption("--output", output)
        args.flag("--daemon", daemon)
        args.equalsOption("--format", format?.rawValue)
        args.append(contentsOf: reference?.arguments ?? [])
        return operation(args.arguments, passthrough: buildArguments)
    }
}

/// A build reference, `[system://][path]?[target]`: the workspace and target that `android build`,
/// `android install`, `android run`, and `android preview` build.
///
/// ```swift
/// // ":app" in the current workspace
/// let gradleTarget = AndroidCLIBuildReference(target: ":app")
///
/// // "bazel://?//app:app"
/// let bazelTarget = AndroidCLIBuildReference(system: .bazel, target: "//app:app")
///
/// // "/work/app?:app@debug"
/// let pathTarget = AndroidCLIBuildReference(path: "/work/app", target: ":app@debug")
/// ```
public struct AndroidCLIBuildReference: Sendable, Equatable, Hashable {
    /// The reference as passed to the tool.
    public let rawValue: String

    /// Creates a reference from its raw form, e.g. `gradle://./app?:app`.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Creates a reference from its parts. The `?` separator is added whenever `system` or `path`
    /// is set, because without it the tool reads the whole reference as a target. With no parts the
    /// reference is empty and renders no argument.
    ///
    /// - Parameters:
    ///   - system: The build system to use instead of the one detected from the workspace.
    ///   - path: A directory inside the workspace, absolute or relative to the current directory.
    ///     The tool defaults to the current directory.
    ///   - target: What to build, in the build system's own syntax: a Gradle project path such as
    ///     `:app` or `:app@debug`, or a Bazel label such as `//app:app`.
    public init(system: AndroidCLIBuildSystem? = nil, path: String? = nil, target: String? = nil) {
        if system == nil && path == nil {
            self.rawValue = target ?? ""
        } else {
            let scheme = system.map { "\($0.rawValue)://" } ?? ""
            self.rawValue = scheme + (path ?? "") + "?" + (target ?? "")
        }
    }

    /// The reference as an argument, or none when ``rawValue`` is empty, so the tool falls back to
    /// the workspace in the current directory instead of receiving an empty argument.
    public var arguments: [String] {
        rawValue.isEmpty ? [] : [rawValue]
    }
}

/// A build system an ``AndroidCLIBuildReference`` can force, rendered as its `system://` scheme.
public struct AndroidCLIBuildSystem: Sendable, Equatable, Hashable {
    /// The scheme name without `://`.
    public let rawValue: String

    /// Creates a build system the members below do not model, such as one declared in the
    /// Android CLI configuration.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `gradle`.
    public static let gradle = Self("gradle")
    /// `bazel`.
    public static let bazel = Self("bazel")
}

/// What `android install` and `android run` deploy.
public enum AndroidCLIDeploySource: Sendable, Equatable, Hashable {
    /// `--apks=<a,b>`: prebuilt APKs (a base APK and any splits), joined with commas.
    case apks([String])
    /// `[<reference>] [-- <build_args>]`: build the reference first and deploy its output. A `nil`
    /// reference builds the default target of the workspace in the current directory;
    /// `buildArguments` are passed verbatim to the build system after `--`.
    case build(AndroidCLIBuildReference? = nil, buildArguments: [String] = [])
}

/// An analysis category for ``AndroidCLI/analyze(paths:analysis:format:)``.
public enum AndroidCLIAnalysisCategory: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `basic`: package metadata such as the application id and version.
    case basic
    /// `optimization`: R8, DEX, and resource optimization details.
    case optimization
}

/// The machine-readable output formats of ``AndroidCLI/analyze(paths:analysis:format:)``.
public enum AndroidCLIAnalyzeFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `json`.
    case json
    /// `textproto`: Protocol Buffers text format.
    case textproto
}

/// The `--format` values of the `preview` and `signals` commands.
public enum AndroidCLIOutputFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text`: the tool's default.
    case text
    /// `json`.
    case json
}

/// What ``AndroidCLI/previewRender(reference:buildArguments:fqns:artifacts:output:daemon:format:)``
/// writes for each preview.
public enum AndroidCLIPreviewArtifacts: Sendable, Equatable, Hashable, CaseIterable {
    /// A PNG image only: the tool's default, passes nothing.
    case image
    /// `--component-tree`: the PNG image and a companion component tree JSON file.
    case imageAndComponentTree
    /// `--component-tree --no-image`: the component tree JSON file only.
    case componentTree

    /// The arguments these artifacts render.
    public var arguments: [String] {
        switch self {
        case .image: []
        case .imageAndComponentTree: ["--component-tree"]
        case .componentTree: ["--component-tree", "--no-image"]
        }
    }
}
