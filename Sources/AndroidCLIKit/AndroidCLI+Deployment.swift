import Foundation
internal import WrapperSupport

// MARK: - Deployment and UI inspection commands

extension AndroidCLI {

    /// **Mutating**: `android install --apks=<a,b> [options]` — Install one or more APKs without
    /// launching anything.
    ///
    /// - Parameters:
    ///   - apks: APK paths (base plus any splits), joined with commas.
    ///   - device: Pass `--device` with the target serial. The tool uses the only connected device
    ///     without it.
    ///   - installOptions: Package manager install options, e.g. `["-g", "-d"]`, joined with commas.
    ///   - useDeltaInstall: Pass `--use-delta-install`.
    public func install(
        apks: [String],
        device: String? = nil,
        installOptions: [String] = [],
        useDeltaInstall: Bool = false
    ) -> Self {
        operation(
            deploymentArguments(
                command: "install", apks: apks, device: device, activity: nil, type: nil,
                installOptions: installOptions, useDeltaInstall: useDeltaInstall, debug: false
            ))
    }

    /// **Mutating**: `android run --apks=<a,b> [options]` — Install APKs and launch a component.
    ///
    /// - Parameters:
    ///   - apks: APK paths (base plus any splits), joined with commas.
    ///   - device: Pass `--device` with the target serial. The tool uses the only connected device
    ///     without it.
    ///   - activity: Pass `--activity` with the component to launch, e.g. `.MainActivity`.
    ///   - type: Pass `--type` with the component type (activity, Wear OS surfaces, …).
    ///   - installOptions: Package manager install options, e.g. `["-g"]`, joined with commas.
    ///   - useDeltaInstall: Pass `--use-delta-install`.
    ///   - debug: Pass `--debug` to run in debug mode.
    public func runApp(
        apks: [String],
        device: String? = nil,
        activity: String? = nil,
        type: AndroidComponentType? = nil,
        installOptions: [String] = [],
        useDeltaInstall: Bool = false,
        debug: Bool = false
    ) -> Self {
        operation(
            deploymentArguments(
                command: "run", apks: apks, device: device, activity: activity, type: type,
                installOptions: installOptions, useDeltaInstall: useDeltaInstall, debug: debug
            ))
    }

    /// `android layout [options]` — Dump the app's UI tree as JSON. Decode it with
    /// ``AndroidCLIOutputParser/layoutElements(from:)``.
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

    /// `android screen capture [--annotate] [--device=…] [--output=…]` — Capture a screenshot as a
    /// PNG, optionally labelling detected UI elements.
    ///
    /// - Parameters:
    ///   - device: Pass `--device` with the target serial.
    ///   - output: Pass `--output` to write the PNG to this file or directory.
    ///   - annotate: Pass `--annotate` to label detected UI elements `#1`, `#2`, … for
    ///     ``screenResolve(screenshot:string:)``.
    public func screenCapture(device: String? = nil, output: String? = nil, annotate: Bool = false) -> Self {
        var args = ArgumentList(["screen", "capture"])
        args.flag("--annotate", annotate)
        args.equalsOption("--device", device)
        args.equalsOption("--output", output)
        return operation(args.arguments)
    }

    /// `android screen resolve --screenshot=<path> --string=<text>` — Replace each `#N` in `string`
    /// with the center of the element labelled `N` in an annotated screenshot.
    public func screenResolve(screenshot: String, string: String) -> Self {
        operation(["screen", "resolve", "--screenshot=\(screenshot)", "--string=\(string)"])
    }

    private func deploymentArguments(
        command: String,
        apks: [String],
        device: String?,
        activity: String?,
        type: AndroidComponentType?,
        installOptions: [String],
        useDeltaInstall: Bool,
        debug: Bool
    ) -> [String] {
        var args = ArgumentList([command, "--apks=\(apks.joined(separator: ","))"])
        args.equalsOption("--device", device)
        args.equalsOption("--activity", activity)
        args.equalsOption("--type", type?.rawValue)
        if !installOptions.isEmpty {
            args.append("--install-options=\(installOptions.joined(separator: ","))")
        }
        args.flag("--use-delta-install", useDeltaInstall)
        args.flag("--debug", debug)
        return args.arguments
    }
}
