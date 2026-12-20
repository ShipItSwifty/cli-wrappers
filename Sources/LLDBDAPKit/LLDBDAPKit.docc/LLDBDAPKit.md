# ``LLDBDAPKit``

Typed argv builders for `lldb-dap`, LLDB's Debug Adapter Protocol server.

## Overview

``LLDBDAP`` builds the launch command for a debug session over stdio or a socket, lists the
processes an LLDB platform can see, and prints the version. The session options
(``LLDBDAP/preInitCommands(_:)``, ``LLDBDAP/replMode(_:)``, ``LLDBDAP/waitForDebugger(_:)``) persist
across operations and render only for a session.

`LLDBDAP(context:launcher:)` runs `xcrun lldb-dap` by default. On Linux, where swift.org toolchains
ship `lldb-dap`, pass `launcher: .direct(path:)`.

```swift
let server = LLDBDAP(context: shell)
    .preInitCommands(["command script import helpers.py"])
    .listen(.accept(path: "/tmp/ExampleApp-dap.sock"))
// server.command().arguments == ["lldb-dap", "--connection", "accept:///tmp/ExampleApp-dap.sock",
//     "--pre-init-command", "command script import helpers.py"]
```

### Starting a session

A session is long-running and speaks DAP over stdin and stdout, or over the socket. These wrappers
only build the command; start it with a transport that owns the child's pipes and pass it
`command().executable` and `command().arguments`. The DAP messages are out of scope.

### Listing processes

``LLDBDAP/listProcesses(platform:)`` prints a JSON array, which ``LLDBDAP/decodeProcesses(_:)``
decodes into ``LLDBDAPProcess`` values.

## Topics

### Command family

- ``LLDBDAP``

### Values

- ``LLDBDAPConnection``
- ``LLDBDAPReplMode``
- ``LLDBDAPPlatform``
- ``LLDBDAPProcess``
