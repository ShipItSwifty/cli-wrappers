import Foundation
internal import WrapperSupport

/// How ``Adb/device(selector:)`` picks the target device.
public enum AdbDeviceSelector: Sendable, Equatable, Hashable {
    /// `-s <serial>`: the device with this serial (overrides `$ANDROID_SERIAL`).
    case serial(String)
    /// `-t <id>`: the device with this transport id, as `adb devices -l` reports it.
    case transportID(Int)
    /// `-d`: the only USB device; `adb` fails when several are connected.
    case usb
    /// `-e`: the only TCP/IP device; `adb` fails when several are available.
    case tcpip

    /// The global option this selector renders.
    public var arguments: [String] {
        switch self {
        case .serial(let serial): ["-s", serial]
        case .transportID(let id): ["-t", String(id)]
        case .usb: ["-d"]
        case .tcpip: ["-e"]
        }
    }
}

/// The side ``Adb/reconnect(_:)`` kicks the connection from.
public enum AdbReconnectTarget: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `device`: kick the connection from the device side.
    case device
    /// `offline`: reset offline or unauthorized devices.
    case offline
}

/// What ``Adb/pair(_:)`` pairs with.
public enum AdbPairTarget: Sendable, Equatable, Hashable {
    /// `--qr`: show a QR code to scan from the device's wireless debugging screen.
    case qrCode
    /// `<host>[:<port>] [<code>]`: the device's pairing address and, optionally, its six-digit
    /// pairing code. `nil` makes `adb` prompt for the code.
    case host(String, pairingCode: String? = nil)

    /// The arguments this target renders after `pair`.
    public var arguments: [String] {
        switch self {
        case .qrCode: ["--qr"]
        case .host(let host, let code): [host] + (code.map { [$0] } ?? [])
        }
    }
}

/// A socket specification for ``Adb/forward(local:remote:noRebind:)`` and
/// ``Adb/reverse(remote:local:noRebind:)``.
///
/// `forward` accepts every kind; `reverse` accepts `tcp`, `localabstract`, `localreserved`, and
/// `localfilesystem`.
public struct AdbSocket: Sendable, Equatable, Hashable {
    /// The socket as `adb` takes it, e.g. `tcp:8080`.
    public let rawValue: String

    /// Creates a socket specification the factories below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `tcp:<port>`; port `0` on the listening side picks any open port.
    public static func tcp(_ port: Int) -> Self { Self("tcp:\(port)") }
    /// `localabstract:<name>`: a Unix domain socket in the abstract namespace.
    public static func localAbstract(_ name: String) -> Self { Self("localabstract:\(name)") }
    /// `localreserved:<name>`: a reserved Unix domain socket.
    public static func localReserved(_ name: String) -> Self { Self("localreserved:\(name)") }
    /// `localfilesystem:<name>`: a Unix domain socket on the file system.
    public static func localFilesystem(_ name: String) -> Self { Self("localfilesystem:\(name)") }
    /// `dev:<name>`: a character device.
    public static func dev(_ name: String) -> Self { Self("dev:\(name)") }
    /// `dev-raw:<name>`: a character device opened in raw mode.
    public static func devRaw(_ name: String) -> Self { Self("dev-raw:\(name)") }
    /// `jdwp:<pid>`: the JDWP transport of a process (remote side only).
    public static func jdwp(pid: Int) -> Self { Self("jdwp:\(pid)") }
    /// `vsock:<cid>:<port>`: a virtio socket (remote side only).
    public static func vsock(cid: Int, port: Int) -> Self { Self("vsock:\(cid):\(port)") }
    /// `acceptfd:<fd>`: an already listening file descriptor (listening side only).
    public static func acceptFD(_ fd: Int) -> Self { Self("acceptfd:\(fd)") }
}

/// The compression ``Adb/push(local:remote:sync:dryRun:quiet:compression:)``,
/// ``Adb/pull(remote:local:preserveAttributes:quiet:compression:)``, and ``Adb/sync(_:listOnly:dryRun:quiet:compression:)``
/// use.
public enum AdbCompression: Sendable, Equatable, Hashable, CaseIterable {
    /// `-z any`: any algorithm both sides support.
    case any
    /// `-z brotli`.
    case brotli
    /// `-z lz4`.
    case lz4
    /// `-z zstd`.
    case zstd
    /// `-Z`: no compression, the same as `-z none`.
    case disabled

    /// The arguments this choice renders.
    public var arguments: [String] {
        switch self {
        case .any: ["-z", "any"]
        case .brotli: ["-z", "brotli"]
        case .lz4: ["-z", "lz4"]
        case .zstd: ["-z", "zstd"]
        case .disabled: ["-Z"]
        }
    }
}

/// A partition ``Adb/sync(_:listOnly:dryRun:quiet:compression:)`` copies.
public enum AdbSyncPartition: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `all`, `adb`'s default.
    case all
    /// `data`.
    case data
    /// `odm`.
    case odm
    /// `odm_dlkm`.
    case odmDLKM = "odm_dlkm"
    /// `oem`.
    case oem
    /// `product`.
    case product
    /// `system`.
    case system
    /// `system_dlkm`.
    case systemDLKM = "system_dlkm"
    /// `system_ext`.
    case systemExt = "system_ext"
    /// `vendor`.
    case vendor
    /// `vendor_dlkm`.
    case vendorDLKM = "vendor_dlkm"
}

/// What ``Adb/shell(_:escapeCharacter:noStdin:pty:disableExitCodes:)`` runs on the device.
///
/// `adb` joins its arguments after `shell` with spaces and hands the result to the device shell,
/// which splits it into words again and expands it.
///
/// ```swift
/// let clear = adb.shell(.arguments(["pm", "clear", "com.example.app"]))
/// let remove = adb.shell(.arguments(["rm", "-f", "--", "/sdcard/Download/my file.txt"]))
/// let pipeline = adb.shell(.line("dumpsys window | grep mCurrentFocus"))
/// ```
public enum AdbShellCommand: Sendable, Equatable, Hashable {
    /// A command line sent as-is. The device shell interprets it, so pipes, redirections, `;`, and
    /// variables work, and any value in it must already be quoted for the device shell.
    case line(String)
    /// A command and its arguments. Each element is quoted for the device shell, so it arrives as
    /// one word with no expansion. An empty list runs an interactive shell.
    case arguments([String])

    /// The arguments this command renders after `adb shell` and its options.
    public var arguments: [String] {
        switch self {
        case .line(let line): [line]
        case .arguments(let values): values.map(quoteShellArgument)
        }
    }
}

/// Pseudo-terminal allocation for ``Adb/shell(_:escapeCharacter:noStdin:pty:disableExitCodes:)``.
public enum AdbShellPTY: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `-T`: never allocate a pty.
    case disabled = "-T"
    /// `-t`: allocate a pty when stdin is a terminal.
    case automatic = "-t"
    /// `-tt`: always allocate a pty.
    case forced = "-tt"
}

/// A device state ``Adb/waitFor(_:transport:)`` waits for.
public enum AdbWaitState: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `device`: booted far enough for adb.
    case device
    /// `recovery`.
    case recovery
    /// `rescue`.
    case rescue
    /// `sideload`.
    case sideload
    /// `bootloader`.
    case bootloader
    /// `disconnect`: the device is gone.
    case disconnect
}

/// The transport ``Adb/waitFor(_:transport:)`` waits on.
public enum AdbWaitTransport: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `usb`.
    case usb
    /// `local`: TCP/IP and emulators.
    case local
    /// `any`, `adb`'s default.
    case any
}

/// The mode ``Adb/reboot(_:)`` reboots into.
public enum AdbRebootTarget: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `bootloader`.
    case bootloader
    /// `recovery`.
    case recovery
    /// `sideload`: recovery, then sideload mode.
    case sideload
    /// `sideload-auto-reboot`: like `sideload`, then reboot after sideloading.
    case sideloadAutoReboot = "sideload-auto-reboot"
}
