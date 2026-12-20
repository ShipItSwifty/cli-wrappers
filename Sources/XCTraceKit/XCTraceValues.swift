internal import WrapperSupport

/// What `xctrace record` records.
public enum XCTraceRecordTarget: Sendable, Equatable, Hashable {
    /// `--all-processes`: every process on the system.
    case allProcesses
    /// `--attach <pid|name>`: a running process, by pid or name.
    case attach(String)
    /// `[--env <key>=<value>]… [--target-stdin <s>] [--target-stdout <s>] --launch -- <executable>
    /// <arguments…>`: launches a process and records it.
    ///
    /// It renders last in the command, because everything after `--launch --` is the launched
    /// process's own command line, including arguments that start with a dash.
    ///
    /// - Parameters:
    ///   - executable: The name or path of the process to launch, such as an `.app` bundle.
    ///   - arguments: The launched process's arguments.
    ///   - environment: Variables to set for the launched process, one `--env` each, sorted by key.
    ///   - stdin: Where the launched process reads standard input (`--target-stdin`): a file, or `-`
    ///     for `xctrace`'s own standard input. Only for a launch on the local Mac.
    ///   - stdout: Where the launched process writes standard output (`--target-stdout`): a file, or
    ///     `-` for `xctrace`'s own standard output.
    case launch(
        executable: String,
        arguments: [String] = [],
        environment: [String: String] = [:],
        stdin: String? = nil,
        stdout: String? = nil
    )

    /// The arguments this target renders.
    public var arguments: [String] {
        switch self {
        case .allProcesses:
            return ["--all-processes"]
        case .attach(let process):
            return ["--attach", process]
        case .launch(let executable, let arguments, let environment, let stdin, let stdout):
            var values = ArgumentList()
            for (key, value) in sortedByKey(environment) {
                values.option("--env", "\(key)=\(value)")
            }
            values.option("--target-stdin", stdin)
            values.option("--target-stdout", stdout)
            values.append(contentsOf: ["--launch", "--", executable])
            values.append(contentsOf: arguments)
            return values.arguments
        }
    }
}

/// What `xctrace export` exports. The three modes cannot be combined.
public enum XCTraceExportQuery: Sendable, Equatable, Hashable {
    /// `--toc`: the table of contents, listing the exportable entities.
    case toc
    /// `--xpath <expression>`: the entities an XPath query over the table of contents selects.
    case xpath(String)
    /// `--har`: an HTTP Archive, when the run has the HTTP Traffic instrument.
    case har

    /// The arguments this query renders.
    public var arguments: [String] {
        switch self {
        case .toc: ["--toc"]
        case .xpath(let expression): ["--xpath", expression]
        case .har: ["--har"]
        }
    }
}

/// The detail `xctrace show` prints. `toc` lists the details each track offers.
public enum XCTraceDetail: Sendable, Equatable, Hashable {
    /// `--calltree <name> [--top-functions]`: a call tree.
    ///
    /// - Parameters:
    ///   - name: The call tree detail's name.
    ///   - topFunctions: Show each function's total and self weight wherever it appears in the call
    ///     stack (`--top-functions`).
    case calltree(String, topFunctions: Bool = false)
    /// `--summary <name>`: a summary.
    case summary(String)
    /// `--list <name> [--include-backtraces]`: a list.
    ///
    /// - Parameters:
    ///   - name: The list detail's name.
    ///   - includeBacktraces: Print each backtrace's frames after the list (`--include-backtraces`).
    case list(String, includeBacktraces: Bool = false)
    /// `--object-graph <name> [--seed <id,…>] [--depth <count|none>]`: an object graph.
    ///
    /// - Parameters:
    ///   - name: The object graph detail's name.
    ///   - seeds: Node IDs to show with their neighbors, joined with commas after one `--seed`;
    ///     `["all"]` passes `--seed all`. Empty lists the graph's nodes instead.
    ///   - depth: How many edges to follow from a seed (`--depth`); `nil` leaves the default, 2.
    case objectGraph(String, seeds: [String] = [], depth: XCTraceLimit? = nil)

    /// The arguments this detail renders.
    public var arguments: [String] {
        var values = ArgumentList()
        switch self {
        case .calltree(let name, let topFunctions):
            values.option("--calltree", name)
            values.flag("--top-functions", topFunctions)
        case .summary(let name):
            values.option("--summary", name)
        case .list(let name, let includeBacktraces):
            values.option("--list", name)
            values.flag("--include-backtraces", includeBacktraces)
        case .objectGraph(let name, let seeds, let depth):
            values.option("--object-graph", name)
            if !seeds.isEmpty {
                values.option("--seed", seeds.joined(separator: ","))
            }
            values.option("--depth", depth?.argumentValue)
        }
        return values.arguments
    }
}

/// What `xctrace list` lists.
public enum XCTraceListSubject: Sendable, Equatable, Hashable {
    /// `devices`: the devices available for recording.
    case devices
    /// `templates [--verbose]`: the trace templates; `verbose` adds each one's description.
    case templates(verbose: Bool = false)
    /// `instruments [--verbose]`: the instruments; `verbose` adds each one's description.
    case instruments(verbose: Bool = false)
    /// `runs --input <trace> [--verbose]`: a trace's runs; `verbose` adds each run's instruments,
    /// settings, environment, and devices.
    case runs(input: String, verbose: Bool = false)
    /// `tracks --input <trace> --type <path>`: the tracks of a dynamic-track shape that `toc` lists,
    /// such as `Process/Thread`, as paths for `show --track`.
    case tracks(input: String, type: String)

    /// The arguments this subject renders after `list`.
    public var arguments: [String] {
        var values = ArgumentList()
        switch self {
        case .devices:
            values.append("devices")
        case .templates(let verbose):
            values.append("templates")
            values.flag("--verbose", verbose)
        case .instruments(let verbose):
            values.append("instruments")
            values.flag("--verbose", verbose)
        case .runs(let input, let verbose):
            values.append("runs")
            values.option("--input", input)
            values.flag("--verbose", verbose)
        case .tracks(let input, let type):
            values.append("tracks")
            values.option("--input", input)
            values.option("--type", type)
        }
        return values.arguments
    }
}

/// Renders `duration` as a whole number of milliseconds followed by `ms`, the one unit both
/// `xctrace record --time-limit` and `--window` accept. A sub-millisecond remainder rounds up, so a
/// positive duration never renders the `0ms` that xctrace rejects for both options, and a duration
/// too long for 64-bit milliseconds saturates instead of trapping.
func millisecondsArgument(_ duration: Duration) -> String {
    let attosecondsPerMillisecond: Int64 = 1_000_000_000_000_000
    let (seconds, attoseconds) = duration.components
    let saturated = "\(seconds < 0 ? Int64.min : Int64.max)ms"
    let (scaled, overflowed) = seconds.multipliedReportingOverflow(by: 1000)
    guard !overflowed else { return saturated }
    let (truncated, overflowedSum) = scaled.addingReportingOverflow(attoseconds / attosecondsPerMillisecond)
    guard !overflowedSum else { return saturated }
    let roundingUp: Int64 = attoseconds % attosecondsPerMillisecond > 0 ? 1 : 0
    let (milliseconds, overflowedRounding) = truncated.addingReportingOverflow(roundingUp)
    guard !overflowedRounding else { return saturated }
    return "\(milliseconds)ms"
}

/// A count limit for `xctrace triage --limit` and `show --depth`.
public enum XCTraceLimit: Sendable, Equatable, Hashable {
    /// At most this many.
    case count(Int)
    /// No limit, rendered `none`.
    case unlimited

    /// The value `xctrace` expects: the count, or `none`.
    public var argumentValue: String {
        switch self {
        case .count(let value): String(value)
        case .unlimited: "none"
        }
    }
}

/// The performance focus of `xctrace triage --style`.
public enum XCTraceTriageStyle: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Hangs.
    case hangs
}

/// An output format of `xctrace triage --format` and `toc --format`.
public enum XCTraceTextFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Plain text (the default).
    case text
    /// Markdown.
    case markdown
}

/// An output format of `xctrace show --format`.
public enum XCTraceShowFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Plain text (the default).
    case text
    /// Markdown; an object graph is drawn as a Mermaid diagram.
    case markdown
    /// JSON. `--overview`, `--resolve`, and `--hide-heaviest-stack` cannot be used with it.
    case json
}

/// The time range `xctrace show` restricts its data to. Times are a number followed by `ns`, `us`,
/// `ms`, or `s`, such as `1s` or `500ms`.
public enum XCTraceTimeRange: Sendable, Equatable, Hashable {
    /// `--time-start <start> [--time-end <end>]`: from `start` to `end`, or to the end of the run.
    case span(start: String, end: String?)
    /// `--time-start <start> --duration <length>`: `length` from `start`.
    case duration(start: String, length: String)

    /// The arguments this range renders.
    public var arguments: [String] {
        var values = ArgumentList()
        switch self {
        case .span(let start, let end):
            values.option("--time-start", start)
            values.option("--time-end", end)
        case .duration(let start, let length):
            values.option("--time-start", start)
            values.option("--duration", length)
        }
        return values.arguments
    }
}

/// The row order of `xctrace show --sort`.
public struct XCTraceSort: Sendable, Equatable, Hashable {
    /// The title of the column to order rows by.
    public var column: String
    /// `true` passes `--ascending`, `false` `--descending`; `nil` leaves the default, descending.
    public var ascending: Bool?

    /// Creates a sort order.
    ///
    /// - Parameters:
    ///   - column: The title of the column to order rows by.
    ///   - ascending: `true` for smallest first, `false` for largest first; `nil` leaves the
    ///     default, largest first.
    public init(_ column: String, ascending: Bool? = nil) {
        self.column = column
        self.ascending = ascending
    }

    /// `--sort <column> [--ascending|--descending]`.
    public var arguments: [String] {
        var values = ArgumentList()
        values.option("--sort", column)
        if let ascending {
            values.append(ascending ? "--ascending" : "--descending")
        }
        return values.arguments
    }
}
