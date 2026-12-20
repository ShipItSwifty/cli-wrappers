import SwiftyShell
import XcodeMCPKit

/// Compiles the Swift samples in XcodeMCPKit's DocC catalog and doc comments. Never called.
enum XcodeMCPKitSnippets {
    /// A sample in `Sources/XcodeMCPKit/LLDBMCP.swift`.
    static func xcodeMCPSample1(shell: ShellContext) {
        let command = LLDBMCP(context: shell)
            .lldbExecutablePath("/usr/bin/lldb")
            .command()
        // command.arguments == ["lldb-mcp"], command.environmentOverrides == ["LLDB_EXE_PATH": "/usr/bin/lldb"]
        _ = command
    }

    /// A sample in `Sources/XcodeMCPKit/MCPBridge.swift`.
    static func xcodeMCPSample2(shell: ShellContext) {
        let bridge = MCPBridge(context: shell)
            .xcodePID(12345)
            .command()
        // bridge.arguments == ["mcpbridge"], bridge.environmentOverrides == ["MCP_XCODE_PID": "12345"]

        let dryRun = MCPBridge(context: shell)
            .runAgent(.claude, dryRun: true, agentArguments: ["--model", "opus"])
            .command()
        // dryRun.arguments == ["mcpbridge", "run-agent", "--dry-run", "claude", "--model", "opus"]
        _ = bridge
        _ = dryRun
    }

    /// A sample in `Sources/XcodeMCPKit/MCPServer.swift`.
    static func xcodeMCPSample3(shell: ShellContext) {
        let status = MCPServer(context: shell)
            .format(.json)
            .status()
            .command()
        // status.arguments == ["mcp-server", "status", "--format", "json"]
        _ = status
    }

    /// A sample in `Sources/XcodeMCPKit/XcodeMCPKit.docc/XcodeMCPKit.md`.
    static func xcodeMCPKitCatalogSample1(shell: ShellContext) {
        let bridge = MCPBridge(context: shell)
            .xcodePID(12345)
            .command()

        let approve = MCPServer(context: shell)
            .format(.json)
            .approve("request-1", timeframe: .for24Hours)
        // approve.requiresSudo == true
        _ = bridge
        _ = approve
    }
}
