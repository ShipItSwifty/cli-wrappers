import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `xctrace`, the command-line interface to Instruments: record a trace, import
/// other formats into one, and read a trace back as XML, a call tree, a summary, a list, an object
/// graph, or a hang report.
///
/// ``quiet(_:)`` is configuration: it stays in place when another operation is selected and renders
/// after the operation's own arguments. `xctrace list` and `xctrace version` reject it, so
/// ``list(_:)`` and ``version()`` never receive it.
///
/// Every operation that reads a trace passes it as `--input <path>`. `command()` renders the
/// operation, `--quiet`, the ``trailingArguments(_:)``, and then the recording target of
/// ``record(_:template:output:device:instruments:timeLimit:window:runName:appendRun:packages:noPrompt:notifyTracingStarted:recordingOptions:)``,
/// whose `--launch --` form must come last.
///
/// ```swift
/// let record = XCTrace(context: shell)
///     .record(.allProcesses, template: "Time Profiler", output: "build/profile.trace", timeLimit: .seconds(5))
///
/// let hangs = XCTrace(context: shell)
///     .triage("build/profile.trace", style: .hangs, format: .markdown)
/// ```
public struct XCTrace: RunnableCommandFamily {
    private var spec: CommandSpec
    private var quietEnabled = false
    /// Whether the selected operation accepts `--quiet`.
    private var acceptsQuiet = true
    /// The recording target, rendered after every other argument.
    private var recordTarget: [String] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `xctrace` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `xctrace` is started; by default `xcrun xctrace`. `.direct(path:)` runs the
    ///     executable that `xcrun --find xctrace` reports.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "xctrace"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `xctrace` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `xctrace` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--quiet`: less verbose terminal output. `xctrace list` and `xctrace version` reject it, so it
    /// is not rendered for ``list(_:)`` or ``version()``.
    public func quiet(_ enabled: Bool = true) -> Self {
        modified(self) { $0.quietEnabled = enabled }
    }

    // MARK: - Recording

    /// `xctrace record [<options>] <target>`: records a new trace on the host or on `device`,
    /// attaching to or launching the target process.
    ///
    /// Long-running: the recording lasts until `timeLimit` passes, the launched process exits, or
    /// `xctrace` receives SIGINT. Start it with `spawn()` or bound it with a timeout.
    ///
    /// - Parameters:
    ///   - target: What to record: every process, an attached process, or a launched one.
    ///   - template: A trace template name or path (`--template`).
    ///   - output: Where to save the trace (`--output`): a `.trace` path or a directory. `nil` creates
    ///     a uniquely named file in the working directory.
    ///   - device: The device name or UDID to record on (`--device`); `nil` records on the host.
    ///   - instruments: Instruments to add to the recording, one `--instrument` each.
    ///   - timeLimit: Stop recording after this long (`--time-limit`), rendered in whole
    ///     milliseconds (`5000ms`). A sub-millisecond remainder rounds up, so a positive duration
    ///     under 1 ms renders `1ms`; `xctrace` rejects `0ms`, so `.zero` fails.
    ///   - window: Keep only the events of this trailing window (`--window`), as a ring buffer,
    ///     rendered in whole milliseconds like `timeLimit`. `xctrace` rejects `0ms` here too.
    ///   - runName: The name of the run (`--run-name`).
    ///   - appendRun: Add a new run to the existing trace at `output` (`--append-run`); the trace's
    ///     own template is used then.
    ///   - packages: Instruments packages to load for this command, one `--package` each.
    ///   - noPrompt: Skip prompts such as privacy warnings (`--no-prompt`).
    ///   - notifyTracingStarted: Post a Darwin notification with this name once recording starts
    ///     (`--notify-tracing-started`).
    ///   - recordingOptions: A JSON file of recording options, in the format
    ///     ``showRecordingOptions(template:instruments:packages:)`` prints (`--recording-options`).
    public func record(
        _ target: XCTraceRecordTarget,
        template: String? = nil,
        output: String? = nil,
        device: String? = nil,
        instruments: [String] = [],
        timeLimit: Duration? = nil,
        window: Duration? = nil,
        runName: String? = nil,
        appendRun: Bool = false,
        packages: [String] = [],
        noPrompt: Bool = false,
        notifyTracingStarted: String? = nil,
        recordingOptions: String? = nil
    ) -> Self {
        var values = ArgumentList(["record"])
        values.option("--template", template)
        values.option("--output", output)
        values.option("--device", device)
        values.repeated("--instrument", instruments)
        values.option("--time-limit", timeLimit.map(millisecondsArgument))
        values.option("--window", window.map(millisecondsArgument))
        values.option("--run-name", runName)
        values.flag("--append-run", appendRun)
        values.repeated("--package", packages)
        values.flag("--no-prompt", noPrompt)
        values.option("--notify-tracing-started", notifyTracingStarted)
        values.option("--recording-options", recordingOptions)
        return select(values.arguments, recordTarget: target.arguments)
    }

    /// `xctrace record --show-recording-options [--template <t>] [--instrument <i>]… [--package <f>]…`:
    /// prints the configurable recording options of a template and instruments as JSON, without
    /// recording.
    ///
    /// - Parameters:
    ///   - template: A trace template name or path (`--template`).
    ///   - instruments: Instruments to include, one `--instrument` each.
    ///   - packages: Instruments packages to load for this command, one `--package` each.
    public func showRecordingOptions(template: String? = nil, instruments: [String] = [], packages: [String] = []) -> Self {
        var values = ArgumentList(["record", "--show-recording-options"])
        values.option("--template", template)
        values.repeated("--instrument", instruments)
        values.repeated("--package", packages)
        return select(values.arguments)
    }

    // MARK: - Trace files

    /// `xctrace import --input <path> [<options>]`: converts a supported file (such as a
    /// `.logarchive` or `.ktrace`) into a `.trace`.
    ///
    /// - Parameters:
    ///   - path: The file to import (`--input`).
    ///   - output: Where to save the trace (`--output`); `nil` creates a uniquely named file in the
    ///     working directory.
    ///   - template: The template to import with (`--template`); some formats have a default.
    ///   - instruments: Instruments to add to the import, one `--instrument` each.
    ///   - runName: The name of the run (`--run-name`).
    ///   - packages: Instruments packages to load for this command, one `--package` each.
    ///   - appendRun: Add a new run to the existing trace at `output` (`--append-run`).
    public func importFile(
        _ path: String,
        output: String? = nil,
        template: String? = nil,
        instruments: [String] = [],
        runName: String? = nil,
        packages: [String] = [],
        appendRun: Bool = false
    ) -> Self {
        var values = ArgumentList(["import"])
        values.option("--input", path)
        values.option("--output", output)
        values.option("--template", template)
        values.repeated("--instrument", instruments)
        values.option("--run-name", runName)
        values.repeated("--package", packages)
        values.flag("--append-run", appendRun)
        return select(values.arguments)
    }

    /// `xctrace export --input <trace> --toc|--xpath <expression>|--har [<options>]`: exports trace
    /// content as XML (or an HTTP Archive). The XML is not decoded by this wrapper.
    ///
    /// - Parameters:
    ///   - trace: The `.trace` to read (`--input`); another supported format is imported in memory first.
    ///   - query: What to export.
    ///   - output: Where to write the export (`--output`); `nil` writes it to stdout.
    ///   - template: The template for an implicit import (`--template`).
    ///   - instruments: Instruments to add to an implicit import, one `--instrument` each.
    ///   - packages: Instruments packages to load for this command, one `--package` each.
    public func export(
        _ trace: String,
        query: XCTraceExportQuery,
        output: String? = nil,
        template: String? = nil,
        instruments: [String] = [],
        packages: [String] = []
    ) -> Self {
        var values = ArgumentList(["export"])
        values.option("--input", trace)
        values.append(contentsOf: query.arguments)
        values.option("--output", output)
        values.option("--template", template)
        values.repeated("--instrument", instruments)
        values.repeated("--package", packages)
        return select(values.arguments)
    }

    /// `xctrace symbolicate --input <trace> [--output <path>] [--dsym <path>]`: adds symbols to a
    /// trace's addresses. **Mutating** without `output`: the trace is rewritten in place.
    ///
    /// - Parameters:
    ///   - trace: The `.trace` to symbolicate (`--input`).
    ///   - output: Where to save the result (`--output`); `nil` overwrites `trace`.
    ///   - dsym: A dSYM, or a directory searched recursively for dSYMs (`--dsym`); `nil` lets
    ///     `xctrace` look for them on the system.
    public func symbolicate(_ trace: String, output: String? = nil, dsym: String? = nil) -> Self {
        var values = ArgumentList(["symbolicate"])
        values.option("--input", trace)
        values.option("--output", output)
        values.option("--dsym", dsym)
        return select(values.arguments)
    }

    // MARK: - Reading traces

    /// `xctrace triage --input <trace> [<options>]`: reports the hangs of one process, with what its
    /// main thread was doing. The trace needs the Hangs and Time Profiler instruments.
    ///
    /// - Parameters:
    ///   - trace: The `.trace` or `.atrc` to read (`--input`).
    ///   - process: The process pid or name (`--process`); `nil` uses the trace's target process.
    ///   - run: The run number or label (`--run`); needed only when the trace has several.
    ///   - style: The performance focus (`--style`).
    ///   - limit: How many hangs to report, longest first (`--limit`); `nil` leaves the default, 10.
    ///   - format: The report format (`--format`); `nil` leaves the default, text.
    public func triage(
        _ trace: String,
        process: String? = nil,
        run: String? = nil,
        style: XCTraceTriageStyle? = nil,
        limit: XCTraceLimit? = nil,
        format: XCTraceTextFormat? = nil
    ) -> Self {
        var values = ArgumentList(["triage"])
        values.option("--input", trace)
        values.option("--process", process)
        values.option("--run", run)
        values.option("--style", style?.rawValue)
        values.option("--limit", limit?.argumentValue)
        values.option("--format", format?.rawValue)
        return select(values.arguments)
    }

    /// `xctrace show --input <trace> --track <path> <detail> [<options>]`: prints one detail of a
    /// track.
    ///
    /// Focus, function, resolve, source, and column-arrangement options (`--focus`, `--function`,
    /// `--resolve`, `--source`, `--arrange-columns`, …) apply to the detail named before them, so
    /// their order matters. Pass them with ``trailingArguments(_:)``, which renders after every
    /// option here.
    ///
    /// - Parameters:
    ///   - trace: The `.trace` or `.atrc` to read (`--input`).
    ///   - track: The `/`-separated path of displayed track titles (`--track`); `toc` lists them.
    ///   - detail: The detail to show.
    ///   - run: The run number or label (`--run`); needed only when the trace has several.
    ///   - timeRange: Restrict the data to a time range; `nil` shows the whole run.
    ///   - format: The output format (`--format`); `nil` leaves the default, text.
    ///   - sort: The column to order rows by (`--sort`), and the direction.
    ///   - hideIDs: Leave out the leading ID or Row ID column (`--hide-ids`).
    ///   - includeSourceInfo: Include the source file and line of call tree symbols
    ///     (`--include-source-info`).
    public func show(
        _ trace: String,
        track: String,
        detail: XCTraceDetail,
        run: String? = nil,
        timeRange: XCTraceTimeRange? = nil,
        format: XCTraceShowFormat? = nil,
        sort: XCTraceSort? = nil,
        hideIDs: Bool = false,
        includeSourceInfo: Bool = false
    ) -> Self {
        var values = ArgumentList(["show"])
        values.option("--input", trace)
        values.option("--track", track)
        values.append(contentsOf: detail.arguments)
        values.option("--run", run)
        values.append(contentsOf: timeRange?.arguments ?? [])
        values.option("--format", format?.rawValue)
        values.append(contentsOf: sort?.arguments ?? [])
        values.flag("--hide-ids", hideIDs)
        values.flag("--include-source-info", includeSourceInfo)
        return select(values.arguments)
    }

    /// `xctrace toc --input <trace> [--run <run>] [--format <format>]`: prints a trace's tracks and
    /// the details each one offers.
    ///
    /// - Parameters:
    ///   - trace: The `.trace` or `.atrc` to read (`--input`).
    ///   - run: The run number or label (`--run`); needed only when the trace has several.
    ///   - format: The output format (`--format`); `nil` leaves the default, text.
    public func toc(_ trace: String, run: String? = nil, format: XCTraceTextFormat? = nil) -> Self {
        var values = ArgumentList(["toc"])
        values.option("--input", trace)
        values.option("--run", run)
        values.option("--format", format?.rawValue)
        return select(values.arguments)
    }

    /// `xctrace list <subject>`: lists devices, templates, instruments, or a trace's runs or tracks.
    /// ``quiet(_:)`` is not rendered: `xctrace list` rejects `--quiet`.
    ///
    /// - Parameter subject: What to list.
    public func list(_ subject: XCTraceListSubject) -> Self {
        select(["list"] + subject.arguments, acceptsQuiet: false)
    }

    /// `xctrace version`. ``quiet(_:)`` is not rendered: `xctrace version` rejects `--quiet`.
    public func version() -> Self {
        select(["version"], acceptsQuiet: false)
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// ``quiet(_:)`` follows them.
    public func custom(_ arguments: [String]) -> Self {
        select(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own and `--quiet`, replacing earlier
    /// ones, for a flag this wrapper does not model. Selecting another operation drops them.
    ///
    /// For ``record(_:template:output:device:instruments:timeLimit:window:runName:appendRun:packages:noPrompt:notifyTracingStarted:recordingOptions:)``
    /// they go before the recording target, so they never reach a launched process.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `xctrace` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(built.arguments)
            arguments.flag("--quiet", quietEnabled && acceptsQuiet)
            arguments.append(contentsOf: built.trailingArguments)
            arguments.append(contentsOf: recordTarget)
            built.arguments = arguments.arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ arguments: [String], recordTarget: [String] = [], acceptsQuiet: Bool = true) -> Self {
        modified(self) {
            $0.spec.select(arguments)
            $0.recordTarget = recordTarget
            $0.acceptsQuiet = acceptsQuiet
        }
    }
}
