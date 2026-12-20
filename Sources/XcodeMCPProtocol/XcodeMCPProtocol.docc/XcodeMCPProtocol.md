# ``XcodeMCPProtocol``

Transport-free JSON-RPC 2.0 and Model Context Protocol value types, with typed calls for the tools
Xcode's MCP server offers.

## Overview

This module has no dependencies and starts no process. It builds the messages an MCP client sends,
decodes the ones it receives, and frames exactly one message per line. Everything around that is the
caller's: starting the server (`xcrun mcpbridge`), writing to its stdin and reading its stdout,
buffering lines, allocating request ids, matching responses to requests, timeouts, and cancellation.

```swift
var lines: [Data] = []
lines.append(
    try JSONRPCMessage.request(
        MCPMessages.initialize(
            id: 1,
            protocolVersion: .v20250618,
            clientInfo: MCPImplementation(name: "ExampleClient", version: "1.0.0")
        )
    ).encodedLine())
lines.append(try JSONRPCMessage.notification(MCPMessages.initialized()).encodedLine())

let preview = XcodeMCPTools.RenderPreview(
    scope: .workspace("workspace-1"),
    sourceFilePath: "/tmp/ExampleApp/ExampleApp/ContentView.swift"
)
lines.append(try JSONRPCMessage.request(MCPMessages.callTool(id: 2, preview)).encodedLine())

// Later, for each line read from the server's stdout:
let message = try JSONRPCMessage.decode(line: line)
let result = try MCPMessages.decodeResult(MCPCallToolResult.self, from: message)
let output = try XcodeMCPTools.RenderPreview.decodeOutput(from: result)
// output.snapshot?.path is the PNG Xcode wrote.
```

### Typed Xcode tools

Each type in ``XcodeMCPTools`` models one tool's arguments and `structuredContent` (key for key for the
51 verified tools; see below) and names the tool in ``XcodeMCPToolName``. Target-scoped tools take an ``XcodeMCPScope``: a window tab
identifier from ``XcodeMCPTools/XcodeListWindows`` when Xcode runs with its UI, or a workspace
identifier from ``XcodeMCPTools/XcodeOpenWorkspace`` when it runs headless. Optional fields are
omitted from the arguments when `nil`.

> Important: 51 of the 62 typed tools are **verified** against a saved Xcode 27.3 `tools/list`
> capture; 11 are **unverified**.
>
> The capture came from a headless Xcode, so it lists `workspaceIdentifier` and never
> `tabIdentifier`: ``XcodeMCPScope/tab(_:)`` is unverified. It also holds schemas only, with no
> defaults or units. It includes the four headless-only tools (``XcodeMCPTools/XcodeNewProject``,
> ``XcodeMCPTools/XcodeListWorkspaces``, ``XcodeMCPTools/XcodeOpenWorkspace``,
> ``XcodeMCPTools/XcodeCloseWorkspace``).
>
> These 11 tools were not in the capture, so their schemas are unverified: `XcodeGetCurrentFile`,
> `XcodeGlob`, `XcodeGrep`, `XcodeLS`, `XcodeListNavigatorIssues`, `XcodeListWindows`, `XcodeMV`,
> `XcodeMakeDir`, `XcodeRead`, `XcodeUpdate`, and `XcodeWrite`. They are probably offered only by
> Xcode with UI. A later Xcode can add, rename, or remove fields.
>
> To re-check against a live server, save a `tools/list` result to a file, point
> `XCODE_MCP_TOOLS_LIST` at it, and run `swift test --filter XcodeMCPSchema`. Tools absent from the
> file are skipped and their names printed.

Any tool, typed here or not, can be called by name with
``MCPMessages/callTool(id:name:arguments:progressToken:)``, and its result read with
``MCPCallToolResult/structured(_:)``.

### Decoding rules

``MCPJSONValue`` decodes `null`, `Bool`, `Int`, `Double`, `String`, array, and object in that order.
``JSONRPCMessage/decode(line:)`` classifies a message by its members: an `id` and a `method` make a
request, a `method` alone a notification, and a `result` or `error` a response. A tool result with
`isError: true` throws ``MCPToolExecutionError``; a JSON-RPC error response throws ``JSONRPCError``.

## Topics

### JSON and JSON-RPC

- ``MCPJSONValue``
- ``JSONRPCID``
- ``JSONRPCRequest``
- ``JSONRPCNotification``
- ``JSONRPCError``
- ``JSONRPCMessage``

### MCP messages

- ``MCPMessages``
- ``MCPProtocolVersion``
- ``MCPImplementation``
- ``MCPInitializeResult``
- ``MCPTool``
- ``MCPListToolsResult``
- ``MCPContent``
- ``MCPCallToolResult``
- ``MCPToolExecutionError``
- ``MCPProgress``

### Xcode tools

- ``XcodeMCPToolCall``
- ``XcodeMCPToolName``
- ``XcodeMCPScope``
- ``XcodeMCPTools``
