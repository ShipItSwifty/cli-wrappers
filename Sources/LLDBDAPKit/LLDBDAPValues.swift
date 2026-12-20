/// Where `lldb-dap --connection` waits for a client.
public enum LLDBDAPConnection: Sendable, Equatable, Hashable {
    /// `listen://<host>:<port>`: a TCP socket.
    ///
    /// - Parameters:
    ///   - host: The host name or address to listen on, such as `localhost`.
    ///   - port: The TCP port.
    case listen(host: String, port: Int)

    /// `accept://<path>`: a Unix domain socket. An absolute path gives `accept:///path`, the form
    /// `lldb-dap --help` shows.
    ///
    /// - Parameter path: The socket path.
    case accept(path: String)

    /// The value `lldb-dap` expects after `--connection`.
    public var argumentValue: String {
        switch self {
        case .listen(let host, let port): "listen://\(host):\(port)"
        case .accept(let path): "accept://\(path)"
        }
    }
}

/// How `lldb-dap --repl-mode` handles REPL evaluation requests.
public enum LLDBDAPReplMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `variable`: evaluates input as variable expressions.
    case variable
    /// `command`: runs input as LLDB commands.
    case command
    /// `auto`: infers which of the two each input is.
    case auto
}

/// A non-host LLDB platform for ``LLDBDAP/listProcesses(platform:)``.
public struct LLDBDAPPlatform: Sendable, Equatable, Hashable {
    /// The LLDB platform name (`--platform`), such as `remote-linux`.
    public var name: String
    /// A URL to connect the platform to first (`--platform-url`).
    public var url: String?

    /// Creates a platform selection.
    ///
    /// - Parameters:
    ///   - name: The LLDB platform name, such as `remote-linux`.
    ///   - url: A URL to connect the platform to first; `nil` passes none.
    public init(name: String, url: String? = nil) {
        self.name = name
        self.url = url
    }

    /// `--platform <name> [--platform-url <url>]`.
    public var arguments: [String] {
        ["--platform", name] + (url.map { ["--platform-url", $0] } ?? [])
    }
}

/// One process in the JSON array `lldb-dap --list-processes` prints. Every field but ``pid`` is
/// omitted by `lldb-dap` when the platform does not report it.
public struct LLDBDAPProcess: Decodable, Sendable, Equatable, Hashable {
    /// The process identifier (`pid`).
    public var pid: Int
    /// The process name (`name`).
    public var name: String?
    /// The target triple (`triple`).
    public var triple: String?
    /// The numeric user ID that owns the process (`user`).
    public var userID: Int?
    /// The path of the process's executable (`executable`).
    public var executable: String?

    /// Creates a process entry.
    ///
    /// - Parameters:
    ///   - pid: The process identifier.
    ///   - name: The process name.
    ///   - triple: The target triple.
    ///   - userID: The numeric user ID that owns the process.
    ///   - executable: The path of the process's executable.
    public init(pid: Int, name: String? = nil, triple: String? = nil, userID: Int? = nil, executable: String? = nil) {
        self.pid = pid
        self.name = name
        self.triple = triple
        self.userID = userID
        self.executable = executable
    }

    private enum CodingKeys: String, CodingKey {
        case pid
        case name
        case triple
        case userID = "user"
        case executable
    }
}
