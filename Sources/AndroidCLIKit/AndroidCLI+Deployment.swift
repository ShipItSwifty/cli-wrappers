import Foundation
internal import WrapperSupport

// MARK: - Deployment and UI inspection commands

extension AndroidCLI {

    /// **Mutating**: `android install [options] [<apks_or_reference>] [-- <build_args>]` — Install
    /// an app without launching anything.
    ///
    /// ```swift
    /// // Prebuilt APKs
    /// let prebuilt = cli.install(.apks(["base.apk", "split.apk"]), device: "emulator-5554")
    ///
    /// // Build ":app" first, passing "--offline" to Gradle
    /// let built = cli.install(.build(AndroidCLIBuildReference(target: ":app"), buildArguments: ["--offline"]))
    /// ```
    ///
    /// - Parameters:
    ///   - source: The APKs to install, or the build reference to build and install.
    ///   - device: Pass `--device` with the target serial. The tool uses the only connected device
    ///     without it.
    ///   - installOptions: Package manager install options, e.g. `["-g", "-d"]`, joined with commas.
    ///   - useDeltaInstall: `true` passes `--use-delta-install` and `false` passes
    ///     `--use-delta-install=false` for a full install. `nil` keeps the tool's default, delta
    ///     install on.
    public func install(
        _ source: AndroidCLIDeploySource,
        device: String? = nil,
        installOptions: [String] = [],
        useDeltaInstall: Bool? = nil
    ) -> Self {
        deployment(
            command: "install", source: source, device: device, activity: nil, type: nil,
            installOptions: installOptions, useDeltaInstall: useDeltaInstall, debug: false
        )
    }

    /// **Mutating**: `android run [options] [<apks_or_reference>] [-- <build_args>]` — Install an
    /// app and launch a component.
    ///
    /// - Parameters:
    ///   - source: The APKs to deploy, or the build reference to build and deploy.
    ///   - device: Pass `--device` with the target serial. The tool uses the only connected device
    ///     without it.
    ///   - activity: Pass `--activity` with the component to launch, e.g. `.MainActivity`. The tool
    ///     launches the manifest's main activity without it.
    ///   - type: Pass `--type` with the component type (activity, Wear OS surfaces, …).
    ///   - installOptions: Package manager install options, e.g. `["-g"]`, joined with commas.
    ///   - useDeltaInstall: `true` passes `--use-delta-install` and `false` passes
    ///     `--use-delta-install=false` for a full install. `nil` keeps the tool's default, delta
    ///     install on.
    ///   - debug: Pass `--debug` to launch in debug mode and wait for a debugger.
    public func runApp(
        _ source: AndroidCLIDeploySource,
        device: String? = nil,
        activity: String? = nil,
        type: AndroidComponentType? = nil,
        installOptions: [String] = [],
        useDeltaInstall: Bool? = nil,
        debug: Bool = false
    ) -> Self {
        deployment(
            command: "run", source: source, device: device, activity: activity, type: type,
            installOptions: installOptions, useDeltaInstall: useDeltaInstall, debug: debug
        )
    }

    /// `android layout [options]` — Dump the on-screen windows and their UI trees as JSON. Decode
    /// it with ``AndroidCLIOutputParser/layoutWindows(from:)``.
    ///
    /// **Mutating** on a device that lacks the tool's instrumentation server app: `android layout`
    /// installs and starts it there first.
    ///
    /// The deprecated no-op `--diff` flag is not modelled.
    ///
    /// - Parameters:
    ///   - device: Pass `--device` with the target serial.
    ///   - output: Pass `--output` to write the JSON to this file or directory instead of stdout.
    ///   - pretty: Pass `--pretty` to pretty-print the JSON.
    ///   - flat: Pass `--flat` for a flat list instead of a tree.
    ///   - full: Pass `--full` to include non-interactive and hidden elements.
    ///   - noIdle: Pass `--no-idle` to skip waiting for the layout to settle.
    public func layout(
        device: String? = nil,
        output: String? = nil,
        pretty: Bool = false,
        flat: Bool = false,
        full: Bool = false,
        noIdle: Bool = false
    ) -> Self {
        var args = ArgumentList(["layout"])
        args.flag("--pretty", pretty)
        args.flag("--flat", flat)
        args.flag("--full", full)
        args.flag("--no-idle", noIdle)
        args.equalsOption("--device", device)
        args.equalsOption("--output", output)
        return operation(args.arguments)
    }

    /// `android screen capture [options]` — Capture a screenshot as a PNG, optionally labelling
    /// detected UI elements.
    ///
    /// ```swift
    /// // Label elements with the tool's default detection settings
    /// let annotated = cli.screenCapture(output: "screen.png", annotate: .defaults)
    ///
    /// // Tune the detection
    /// let tuned = cli.screenCapture(annotate: AndroidCLIScreenAnnotation(features: .greedy, threshold: 20))
    /// ```
    ///
    /// - Parameters:
    ///   - device: Pass `--device` with the target serial.
    ///   - output: Pass `--output` to write the PNG to this file or directory.
    ///   - annotate: Pass `--annotate` with these detection settings to label detected UI elements
    ///     `#1`, `#2`, … for ``screenResolve(screenshot:string:)``. `nil` captures a plain screenshot.
    ///   - debug: Pass `--debug` to also write the intermediate feature detection steps, for tuning
    ///     the detection settings.
    public func screenCapture(
        device: String? = nil,
        output: String? = nil,
        annotate: AndroidCLIScreenAnnotation? = nil,
        debug: Bool = false
    ) -> Self {
        var args = ArgumentList(["screen", "capture"])
        if let annotate {
            args.append(contentsOf: annotate.arguments)
        }
        args.flag("--debug", debug)
        args.equalsOption("--device", device)
        args.equalsOption("--output", output)
        return operation(args.arguments)
    }

    /// `android screen resolve --screenshot=<path> --string=<text>` — Replace each `#N` in `string`
    /// with the center of the element labelled `N` in an annotated screenshot.
    public func screenResolve(screenshot: String, string: String) -> Self {
        operation(["screen", "resolve", "--screenshot=\(screenshot)", "--string=\(string)"])
    }

    private func deployment(
        command: String,
        source: AndroidCLIDeploySource,
        device: String?,
        activity: String?,
        type: AndroidComponentType?,
        installOptions: [String],
        useDeltaInstall: Bool?,
        debug: Bool
    ) -> Self {
        var args = ArgumentList([command])
        if case .apks(let apks) = source {
            args.append("--apks=\(apks.joined(separator: ","))")
        }
        args.equalsOption("--device", device)
        args.equalsOption("--activity", activity)
        args.equalsOption("--type", type?.rawValue)
        args.commaSeparated("--install-options", installOptions)
        args.explicitBool("--use-delta-install", useDeltaInstall)
        args.flag("--debug", debug)
        guard case .build(let reference, let buildArguments) = source else {
            return operation(args.arguments)
        }
        if let reference {
            args.append(reference.rawValue)
        }
        return operation(args.arguments, passthrough: buildArguments)
    }
}

/// The UI element detection settings of `android screen capture --annotate`.
///
/// Every setting defaults to `nil`, which passes nothing and keeps the tool's default.
public struct AndroidCLIScreenAnnotation: Sendable, Equatable, Hashable {
    /// `--distance`: the metric for combining detected shapes into UI features. The tool defaults
    /// to ``AndroidCLIAnnotationDistance/minEuclidean``.
    public var distance: AndroidCLIAnnotationDistance?
    /// `--edge-thresh-strong`: the strong edge detection threshold, `0` to `1`. The tool defaults
    /// to `0.1`.
    public var edgeThreshStrong: Double?
    /// `--edge-thresh-weak`: the weak edge detection threshold, `0` to `1`. The tool defaults to
    /// `0.05`.
    public var edgeThreshWeak: Double?
    /// `--features`: the algorithm that groups shapes into UI features. The tool defaults to
    /// ``AndroidCLIAnnotationFeatures/fh``.
    public var features: AndroidCLIAnnotationFeatures?
    /// `--min-area`: the minimum shape area in dp² before feature detection. The tool defaults to
    /// `5.0`.
    public var minArea: Double?
    /// `--min-nested-area`: the minimum parent feature area in dp² that keeps nested child
    /// features. The tool defaults to `3600.0`.
    public var minNestedArea: Double?
    /// `--min-rect`: the minimum ratio of a shape's area to its bounding box area. Shapes below
    /// both this and ``minRound`` are ignored. The tool defaults to `0.2`.
    public var minRect: Double?
    /// `--min-round`: the minimum shape roundness, where `1.0` is a perfect circle. Shapes below
    /// both this and ``minRect`` are ignored. The tool defaults to `0.2`.
    public var minRound: Double?
    /// `--threshold`: the grouping threshold passed to ``features``. The tool defaults to `15`.
    public var threshold: Double?

    /// `--annotate` with every detection setting at the tool's default.
    public static let defaults = Self()

    /// Creates detection settings. Every setting is optional.
    public init(
        distance: AndroidCLIAnnotationDistance? = nil,
        edgeThreshStrong: Double? = nil,
        edgeThreshWeak: Double? = nil,
        features: AndroidCLIAnnotationFeatures? = nil,
        minArea: Double? = nil,
        minNestedArea: Double? = nil,
        minRect: Double? = nil,
        minRound: Double? = nil,
        threshold: Double? = nil
    ) {
        self.distance = distance
        self.edgeThreshStrong = edgeThreshStrong
        self.edgeThreshWeak = edgeThreshWeak
        self.features = features
        self.minArea = minArea
        self.minNestedArea = minNestedArea
        self.minRect = minRect
        self.minRound = minRound
        self.threshold = threshold
    }

    /// The arguments these settings render, starting with `--annotate`. Numbers are rendered
    /// without an exponent.
    public var arguments: [String] {
        var args = ArgumentList(["--annotate"])
        args.equalsOption("--distance", distance?.rawValue)
        args.equalsOption("--edge-thresh-strong", edgeThreshStrong)
        args.equalsOption("--edge-thresh-weak", edgeThreshWeak)
        args.equalsOption("--features", features?.rawValue)
        args.equalsOption("--min-area", minArea)
        args.equalsOption("--min-nested-area", minNestedArea)
        args.equalsOption("--min-rect", minRect)
        args.equalsOption("--min-round", minRound)
        args.equalsOption("--threshold", threshold)
        return args.arguments
    }
}

/// The `--distance` metric of ``AndroidCLIScreenAnnotation``.
public enum AndroidCLIAnnotationDistance: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `MIN_EUCLIDEAN`: the tool's default.
    case minEuclidean = "MIN_EUCLIDEAN"
    /// `MIN_ANISOTROPIC`: weighs vertical separation more heavily than horizontal separation.
    case minAnisotropic = "MIN_ANISOTROPIC"
}

/// The `--features` grouping algorithm of ``AndroidCLIScreenAnnotation``.
public enum AndroidCLIAnnotationFeatures: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `GREEDY`: combines shapes closer than the threshold distance into one feature.
    case greedy = "GREEDY"
    /// `FH`: the tool's default; uses the threshold as the segmentation scale, where higher values
    /// produce fewer, larger features.
    case fh = "FH"
}
