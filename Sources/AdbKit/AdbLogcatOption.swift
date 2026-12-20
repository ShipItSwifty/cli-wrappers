import Foundation

/// A typed `logcat` option for ``Adb/logcat(clear:dump:filters:options:)`` and its raw arguments.
///
/// Options that read or change logd's settings (``printBufferSize``, ``bufferSize(_:)``,
/// ``printPruneRules``, ``pruneRules(_:)``, ``statistics``) make `logcat` exit after replying;
/// so do the dump options (``recentAndExit(_:)``, ``recentAndExit(since:)``, ``last``).
public struct AdbLogcatOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    // MARK: General

    /// `-b <buffer>`: read `buffer` instead of the default set; add one per buffer.
    public static func buffer(_ buffer: AdbLogBuffer) -> Self { Self("-b", buffer.rawValue) }
    /// `-L`: dump the logs from before the last reboot (pstore).
    public static let last = Self("-L")
    /// `--pid=<pid>`: only print logs from this process.
    public static func pid(_ pid: Int) -> Self { Self("--pid=\(pid)") }
    /// `--wrap`: sleep for two hours or until the buffer is about to wrap, whichever is first.
    public static let wrap = Self("--wrap")

    // MARK: Formatting

    /// `-v <format>`: a print format verb or adverb; add one per format.
    public static func format(_ format: AdbLogFormat) -> Self { Self("-v", format.rawValue) }
    /// `-D`: print dividers between log buffers.
    public static let dividers = Self("-D")
    /// `-B`: output the log in binary.
    public static let binary = Self("-B")
    /// `--proto`: output the log in protobuf.
    public static let proto = Self("--proto")

    // MARK: Output files

    /// `-f <path>`: log to a file on the device instead of stdout.
    public static func file(_ path: String) -> Self { Self("-f", path) }
    /// `-r <kbytes>`: rotate the ``file(_:)`` every `kilobytes` KiB.
    public static func rotateKilobytes(_ kilobytes: Int) -> Self { Self("-r", String(kilobytes)) }
    /// `-n <count>`: keep at most `count` rotated logs (`logcat` defaults to 4).
    public static func rotateCount(_ count: Int) -> Self { Self("-n", String(count)) }
    /// `--id=<id>`: clear the ``file(_:)`` and its rotations when this signature changes.
    public static func id(_ id: String) -> Self { Self("--id=\(id)") }

    // MARK: Logd control

    /// `-g`: print the size of logd's ring buffers.
    public static let printBufferSize = Self("-g")
    /// `-G <size>`: set the size of logd's ring buffers, e.g. `"16M"`; combine with
    /// ``buffer(_:)`` for one buffer.
    public static func bufferSize(_ size: String) -> Self { Self("-G", size) }
    /// `-p`: print logd's prune rules.
    public static let printPruneRules = Self("-p")
    /// `-P <rules>`: set logd's prune rules, e.g. `"~1000/!"`.
    public static func pruneRules(_ rules: String) -> Self { Self("-P", rules) }
    /// `-S`: print logd statistics; with ``pid(_:)``, for that process.
    public static let statistics = Self("-S")

    // MARK: Filtering

    /// `-s`: set the default filter to silent, like the filter spec `*:S`.
    public static let silent = Self("-s")
    /// `-e <expression>`: only print lines matching this ECMAScript regular expression.
    public static func regex(_ expression: String) -> Self { Self("-e", expression) }
    /// `-m <count>`: exit after printing `count` lines.
    public static func maxCount(_ count: Int) -> Self { Self("-m", String(count)) }
    /// `--print`: with ``regex(_:)`` and ``maxCount(_:)``, print every line but exit after
    /// `count` matching ones.
    public static let print = Self("--print")
    /// `-t <count>`: print the most recent `count` lines, then exit.
    public static func recentAndExit(_ count: Int) -> Self { Self("-t", String(count)) }
    /// `-t <time>`: print the lines since `time`, then exit. `time` is `MM-DD hh:mm:ss.mmm`,
    /// `YYYY-MM-DD hh:mm:ss.mmm`, or `sssss.mmm`.
    public static func recentAndExit(since time: String) -> Self { Self("-t", time) }
    /// `-T <count>`: print the most recent `count` lines, then keep streaming.
    public static func recent(_ count: Int) -> Self { Self("-T", String(count)) }
    /// `-T <time>`: print the lines since `time`, then keep streaming. Same time formats as
    /// ``recentAndExit(since:)``.
    public static func recent(since time: String) -> Self { Self("-T", time) }
    /// `--uid=<uids>`: only print logs from these numeric UIDs.
    public static func uids(_ uids: [Int]) -> Self { Self("--uid=\(uids.map(String.init).joined(separator: ","))") }
}

/// A logcat ring buffer for ``AdbLogcatOption/buffer(_:)``.
public struct AdbLogBuffer: Sendable, Equatable, Hashable {
    /// The buffer name `logcat -b` takes.
    public let rawValue: String

    /// Creates a buffer name the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `main`.
    public static let main = Self("main")
    /// `system`.
    public static let system = Self("system")
    /// `radio`.
    public static let radio = Self("radio")
    /// `events`.
    public static let events = Self("events")
    /// `crash`.
    public static let crash = Self("crash")
    /// `default`: `main`, `system`, and `crash`.
    public static let `default` = Self("default")
    /// `all`.
    public static let all = Self("all")
    /// `kernel`: userdebug and eng builds only.
    public static let kernel = Self("kernel")
    /// `security`: Device Owner installations only.
    public static let security = Self("security")
}

/// A logcat print format verb or adverb for ``AdbLogcatOption/format(_:)``.
public struct AdbLogFormat: Sendable, Equatable, Hashable {
    /// The value `logcat -v` takes.
    public let rawValue: String

    /// Creates a format the members below do not model, such as a time zone name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `brief`: priority, tag, and PID.
    public static let brief = Self("brief")
    /// `long`: every metadata field, messages separated by blank lines.
    public static let long = Self("long")
    /// `process`: PID only.
    public static let process = Self("process")
    /// `raw`: the message only.
    public static let raw = Self("raw")
    /// `tag`: priority and tag only.
    public static let tag = Self("tag")
    /// `thread`: priority, PID, and TID.
    public static let thread = Self("thread")
    /// `threadtime`: date, time, priority, tag, PID, and TID; `logcat`'s default.
    public static let threadtime = Self("threadtime")
    /// `time`: date, time, priority, tag, and PID.
    public static let time = Self("time")
    /// `color`: a different color per priority.
    public static let color = Self("color")
    /// `descriptive`: event descriptions from the event-log-tags database.
    public static let descriptive = Self("descriptive")
    /// `epoch`: time as seconds since 1970-01-01.
    public static let epoch = Self("epoch")
    /// `monotonic`: time as CPU seconds since boot.
    public static let monotonic = Self("monotonic")
    /// `printable`: escape binary logging content.
    public static let printable = Self("printable")
    /// `uid`: the UID or Android ID of the logging process.
    public static let uid = Self("uid")
    /// `usec`: microsecond precision.
    public static let usec = Self("usec")
    /// `UTC`: time as UTC.
    public static let utc = Self("UTC")
    /// `year`: add the year.
    public static let year = Self("year")
    /// `zone`: add the local time zone.
    public static let zone = Self("zone")
}
