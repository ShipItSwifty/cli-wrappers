import Foundation
import SwiftyShell

/// An output format accepted by `log show --style` and `log stream --style`.
public enum SimctlLogStyle: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `default`: the human-readable multi-column format.
    case `default`
    /// `compact`: a shorter human-readable format.
    case compact
    /// `json`: one JSON array of events.
    case json
    /// `ndjson`: one JSON event per line.
    case ndjson
    /// `syslog`: the classic syslog line format.
    case syslog
}

/// How far back `log show --last` reaches.
public enum SimctlLogDuration: Sendable, Equatable, Hashable {
    /// `<n>s`.
    case seconds(Int)
    /// `<n>m`.
    case minutes(Int)
    /// `<n>h`.
    case hours(Int)
    /// `<n>d`.
    case days(Int)
    /// `boot`: everything since the device last booted.
    case sinceBoot

    var argument: String {
        switch self {
        case .seconds(let value): "\(value)s"
        case .minutes(let value): "\(value)m"
        case .hours(let value): "\(value)h"
        case .days(let value): "\(value)d"
        case .sinceBoot: "boot"
        }
    }
}

/// The minimum level `log stream --level` includes.
public enum SimctlLogLevel: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `default`: default-level events only.
    case `default`
    /// `info`: default and info events.
    case info
    /// `debug`: default, info, and debug events.
    case debug
}

/// The event type `log stream --type` limits streaming to.
public enum SimctlLogEventType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `activity`.
    case activity
    /// `log`.
    case log
    /// `trace`.
    case trace
}

/// Options for `log show` run inside a simulator.
///
/// A `nil` option is omitted, leaving the `log` tool's own default. The three level toggles render
/// `--info`/`--no-info`, `--debug`/`--no-debug`, and `--signpost`/`--no-signpost`; without them `log show`
/// prints default-level events only.
public struct SimctlLogShowOptions: Sendable, Equatable, Hashable {
    /// `--last <duration>`.
    public var last: SimctlLogDuration?
    /// `--start <date>`, rendered as `@<unix seconds>` so the value does not depend on a time zone.
    /// Fractional seconds are dropped.
    public var start: Date?
    /// `--end <date>`, rendered like ``start``.
    public var end: Date?
    /// `--style <style>`.
    public var style: SimctlLogStyle?
    /// `--predicate <predicate>`: an `NSPredicate` format string, passed as one argument.
    public var predicate: String?
    /// `--process <pid|name>`.
    public var process: String?
    /// Whether info-level events are included (`--info`).
    public var info: Bool?
    /// Whether debug-level events are included (`--debug`).
    public var debug: Bool?
    /// Whether signposts are included (`--signpost`).
    public var signpost: Bool?

    /// Creates `log show` options.
    public init(
        last: SimctlLogDuration? = nil,
        start: Date? = nil,
        end: Date? = nil,
        style: SimctlLogStyle? = nil,
        predicate: String? = nil,
        process: String? = nil,
        info: Bool? = nil,
        debug: Bool? = nil,
        signpost: Bool? = nil
    ) {
        self.last = last
        self.start = start
        self.end = end
        self.style = style
        self.predicate = predicate
        self.process = process
        self.info = info
        self.debug = debug
        self.signpost = signpost
    }

    /// The arguments after `log show`, in a fixed order.
    var arguments: [String] {
        var values: [String] = []
        if let last { values += ["--last", last.argument] }
        if let start { values += ["--start", Self.unixTime(start)] }
        if let end { values += ["--end", Self.unixTime(end)] }
        if let style { values += ["--style", style.rawValue] }
        if let predicate { values += ["--predicate", predicate] }
        if let process { values += ["--process", process] }
        values += Self.toggle("info", info)
        values += Self.toggle("debug", debug)
        values += Self.toggle("signpost", signpost)
        return values
    }

    private static func unixTime(_ date: Date) -> String {
        "@\(Int(date.timeIntervalSince1970.rounded(.down)))"
    }

    private static func toggle(_ name: String, _ value: Bool?) -> [String] {
        guard let value else { return [] }
        return [value ? "--\(name)" : "--no-\(name)"]
    }
}

/// Options for `log stream` run inside a simulator.
///
/// `log stream` never ends on its own, so run it with `.timeout(_:)` or spawn it and tear it down.
public struct SimctlLogStreamOptions: Sendable, Equatable, Hashable {
    /// `--level <level>`.
    public var level: SimctlLogLevel?
    /// `--style <style>`.
    public var style: SimctlLogStyle?
    /// `--predicate <predicate>`: an `NSPredicate` format string, passed as one argument.
    public var predicate: String?
    /// `--process <pid|name>`.
    public var process: String?
    /// `--type <type>`.
    public var eventType: SimctlLogEventType?
    /// Whether signposts are included (`--signpost`).
    public var signpost: Bool?

    /// Creates `log stream` options.
    public init(
        level: SimctlLogLevel? = nil,
        style: SimctlLogStyle? = nil,
        predicate: String? = nil,
        process: String? = nil,
        eventType: SimctlLogEventType? = nil,
        signpost: Bool? = nil
    ) {
        self.level = level
        self.style = style
        self.predicate = predicate
        self.process = process
        self.eventType = eventType
        self.signpost = signpost
    }

    /// The arguments after `log stream`, in a fixed order.
    var arguments: [String] {
        var values: [String] = []
        if let level { values += ["--level", level.rawValue] }
        if let style { values += ["--style", style.rawValue] }
        if let predicate { values += ["--predicate", predicate] }
        if let process { values += ["--process", process] }
        if let eventType { values += ["--type", eventType.rawValue] }
        if let signpost { values.append(signpost ? "--signpost" : "--no-signpost") }
        return values
    }
}

/// One event from `log show --style json` or `--style ndjson`.
///
/// Every field is optional and unknown fields are ignored, so the tool can add or omit fields
/// without breaking decoding.
public struct SimctlLogEntry: Sendable, Equatable, Decodable {
    /// The event time as `log` prints it, e.g. `2026-12-19 10:15:30.123456+0000`.
    public let timestamp: String?
    /// The formatted log message.
    public let eventMessage: String?
    /// The message level, e.g. `Default`, `Info`, `Debug`, `Error`, `Fault`.
    public let messageType: String?
    /// The event kind, e.g. `logEvent`, `signpostEvent`.
    public let eventType: String?
    /// The logging subsystem.
    public let subsystem: String?
    /// The logging category within the subsystem.
    public let category: String?
    /// The path of the emitting process's executable.
    public let processImagePath: String?
    /// The emitting process's pid.
    public let processID: Int?
    /// The path of the image that called the logging API.
    public let senderImagePath: String?

    /// Creates a log entry.
    public init(
        timestamp: String? = nil,
        eventMessage: String? = nil,
        messageType: String? = nil,
        eventType: String? = nil,
        subsystem: String? = nil,
        category: String? = nil,
        processImagePath: String? = nil,
        processID: Int? = nil,
        senderImagePath: String? = nil
    ) {
        self.timestamp = timestamp
        self.eventMessage = eventMessage
        self.messageType = messageType
        self.eventType = eventType
        self.subsystem = subsystem
        self.category = category
        self.processImagePath = processImagePath
        self.processID = processID
        self.senderImagePath = senderImagePath
    }
}

/// Why ``SimctlLogResult/entries()`` could not produce entries.
public enum SimctlLogParseError: Error, Sendable, Equatable {
    /// The output was not requested as `json` or `ndjson`, so it holds no structured events.
    case unstructuredStyle(SimctlLogStyle?)
    /// A `json` document was not an array of events.
    case malformedDocument
    /// An `ndjson` line (1-based) was not an event object.
    case malformedLine(Int)
}

/// The output of `log show` run inside a simulator.
public struct SimctlLogResult: Sendable, Equatable {
    /// The style the output was requested in; `nil` when `--style` was not passed.
    public let style: SimctlLogStyle?
    /// Raw standard output.
    public let text: String

    /// Creates a result from raw output and the style it was requested in.
    public init(style: SimctlLogStyle?, text: String) {
        self.style = style
        self.text = text
    }

    /// The non-empty output lines.
    public var lines: [String] {
        text.split(whereSeparator: \.isNewline).map(String.init)
    }

    /// Decodes the events of a `json` or `ndjson` result. Empty output is an empty list.
    ///
    /// - Throws: ``SimctlLogParseError``.
    public func entries() throws -> [SimctlLogEntry] {
        let decoder = JSONDecoder()
        switch style {
        case .json:
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { return [] }
            guard let entries = try? decoder.decode([SimctlLogEntry].self, from: Data(trimmed.utf8)) else {
                throw SimctlLogParseError.malformedDocument
            }
            return entries
        case .ndjson:
            var entries: [SimctlLogEntry] = []
            for (index, line) in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).enumerated() {
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                if trimmed.isEmpty { continue }
                guard let entry = try? decoder.decode(SimctlLogEntry.self, from: Data(trimmed.utf8)) else {
                    throw SimctlLogParseError.malformedLine(index + 1)
                }
                entries.append(entry)
            }
            return entries
        default:
            throw SimctlLogParseError.unstructuredStyle(style)
        }
    }
}

extension SimctlCommand {
    /// Builds `simctl spawn <device> log show [options]`: reads the simulator's unified log.
    ///
    /// - Parameter options: `log show` options; none reads the default-level events the tool chooses.
    public static func logShow(_ device: String, options: SimctlLogShowOptions = .init()) -> Self {
        spawn(device, executable: "log", arguments: ["show"] + options.arguments)
    }

    /// Builds `simctl spawn <device> log stream [options]`: follows the simulator's unified log.
    ///
    /// The command runs until it is interrupted, so run it with a timeout or spawn and terminate it.
    public static func logStream(_ device: String, options: SimctlLogStreamOptions = .init()) -> Self {
        spawn(device, executable: "log", arguments: ["stream"] + options.arguments)
    }
}

extension Simctl {
    /// Uses `simctl spawn <device> log show`; see ``SimctlCommand/logShow(_:options:)``.
    public func logShow(_ device: String, options: SimctlLogShowOptions = .init()) -> Self {
        command(.logShow(device, options: options))
    }

    /// Uses `simctl spawn <device> log stream`; see ``SimctlCommand/logStream(_:options:)``.
    public func logStream(_ device: String, options: SimctlLogStreamOptions = .init()) -> Self {
        command(.logStream(device, options: options))
    }

    /// Runs `log show` in the simulator and returns its output as a typed result.
    ///
    /// Chain `.timeout(_:)` before calling to bound the run; a timeout or a non-zero exit throws the
    /// `ShellError` unchanged.
    public func readLog(_ device: String, options: SimctlLogShowOptions = .init()) async throws -> SimctlLogResult {
        let output = try await logShow(device, options: options).run()
        return SimctlLogResult(style: options.style, text: output.stdout)
    }
}
