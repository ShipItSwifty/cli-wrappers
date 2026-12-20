# ``XcodeMCPKit``

Typed command builders for Xcode's Model Context Protocol entry points: `mcpbridge` (and the `agent`
script that runs `mcpbridge run-agent`), `mcp-server`, and `lldb-mcp`.

## Overview

``MCPBridge`` builds the stdio bridge to Xcode's MCP tools and its `run-agent` subcommands, which
launch a coding agent with Xcode's configuration, export Xcode's skills, and print the path of its
packaged agent plugin. ``MCPServer`` manages the MCP service: headless mode, the workspaces it serves,
and the permissions granted to agents and folders. ``LLDBMCP`` builds the stdio bridge to LLDB's MCP
server.

Each type takes an `XcrunLauncher` from `XcrunKit`: by default it runs `xcrun <tool> …`, and
`.direct(path:)` runs the tool's own executable.

```swift
let bridge = MCPBridge(context: shell)
    .xcodePID(12345)
    .command()

let approve = MCPServer(context: shell)
    .format(.json)
    .approve("request-1", timeframe: .for24Hours)
// approve.requiresSudo == true
```

### Environment, not arguments

``MCPBridge/xcodePID(_:)``, ``MCPBridge/sessionID(_:)``, and ``LLDBMCP/lldbExecutablePath(_:)`` set
environment variables (`MCP_XCODE_PID`, `MCP_XCODE_SESSION_ID`, `LLDB_EXE_PATH`). They appear in
`command().environmentOverrides`, never in the arguments, and persist across operations.

### Starting a stdio server

`mcpbridge` and `lldb-mcp` read JSON-RPC 2.0 messages from stdin and write responses to stdout until
stdin closes. These wrappers only build the command. To hold a session, start it with a transport
that writes to the child's stdin (Foundation `Process` with pipes, `swift-subprocess`, or an MCP SDK
stdio transport), passing `command().executable`, `command().arguments`, and
`command().environmentOverrides`.

### Failure modes

`mcpbridge` fails when MCP access is off in Xcode (Settings > Intelligence > Model Context Protocol,
or `sudo xcrun mcp-server enable` for headless mode), when no workspace is open, and when
`MCP_XCODE_PID` does not name a running Xcode. `lldb-mcp` fails when more than one LLDB MCP server is
running. The `mcp-server` operations that ``MCPServer/requiresSudo`` reports must run through `sudo`;
the wrapper never adds it.

Operations that change the machine are marked **Mutating** in their documentation.

## Topics

### Bridges

- ``MCPBridge``
- ``XcodeAgentName``
- ``XcodeAgentPluginFormat``
- ``LLDBMCP``

### Managing the MCP service

- ``MCPServer``
- ``MCPServerOutputFormat``
- ``MCPServerTimeframe``
