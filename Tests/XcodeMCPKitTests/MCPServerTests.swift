import SwiftyShell
import Testing
import XcrunKit

@testable import XcodeMCPKit

@Suite("MCPServer")
struct MCPServerTests {
    private static func server(_ launcher: XcrunLauncher = .xcrun()) -> MCPServer {
        MCPServer(context: ShellContext(environment: [:]), launcher: launcher)
    }

    @Test(
        "Every operation emits its full argv under both launchers",
        arguments: [
            ({ @Sendable in $0.open(["/tmp/ExampleApp/ExampleApp.xcodeproj"]) }, ["open", "/tmp/ExampleApp/ExampleApp.xcodeproj"]),
            (
                { @Sendable in $0.open(["/tmp/A.xcodeproj", "/tmp/B.xcworkspace"]) },
                ["open", "/tmp/A.xcodeproj", "/tmp/B.xcworkspace"]
            ),
            ({ @Sendable in $0.open([]) }, ["open"]),
            ({ @Sendable in $0.stop() }, ["stop"]),
            ({ @Sendable in $0.status() }, ["status"]),
            ({ @Sendable in $0.showLogs() }, ["show-logs"]),
            ({ @Sendable in $0.enable() }, ["enable"]),
            ({ @Sendable in $0.enable(unsafeAlwaysAllowAllAgents: true) }, ["enable", "--unsafe-always-allow-all-agents"]),
            ({ @Sendable in $0.disable() }, ["disable"]),
            ({ @Sendable in $0.approve("id-1", timeframe: .always) }, ["approve", "id-1", "--always"]),
            ({ @Sendable in $0.approve("id-1", timeframe: .for24Hours) }, ["approve", "id-1", "--for-24-hours"]),
            ({ @Sendable in $0.allowFolder("/tmp/Projects", timeframe: .always) }, ["allow-folder", "/tmp/Projects", "--always"]),
            (
                { @Sendable in $0.allowFolder("/tmp/Projects", timeframe: .for24Hours) },
                ["allow-folder", "/tmp/Projects", "--for-24-hours"]
            ),
            ({ @Sendable in $0.clearPermissions() }, ["clear-permissions"]),
            ({ @Sendable in $0.resetAll() }, ["reset-all"]),
            ({ @Sendable in $0.deny("id-2") }, ["deny", "id-2"]),
        ] as [(@Sendable (MCPServer) -> MCPServer, [String])]
    )
    func operations(build: @Sendable (MCPServer) -> MCPServer, expected: [String]) {
        let viaXcrun = build(Self.server()).command()
        #expect(viaXcrun.executableName == "xcrun")
        #expect(viaXcrun.arguments == ["mcp-server"] + expected)

        let direct = build(Self.server(.direct(path: "/opt/xcode/mcp-server"))).command()
        #expect(direct.executableName == "/opt/xcode/mcp-server")
        #expect(direct.arguments == expected)
    }

    @Test("format renders after the operation, persists across operations, and nil removes it")
    func formatOption() {
        #expect(
            Self.server().format(.json).approve("id-1", timeframe: .always).command().arguments == [
                "mcp-server", "approve", "id-1", "--always", "--format", "json",
            ])
        #expect(Self.server().status().format(.text).command().arguments == ["mcp-server", "status", "--format", "text"])
        #expect(Self.server().format(.json).status().stop().command().arguments == ["mcp-server", "stop", "--format", "json"])
        #expect(Self.server().format(.text).format(.json).status().command().arguments == ["mcp-server", "status", "--format", "json"])
        #expect(Self.server().format(.json).format(nil).status().command().arguments == ["mcp-server", "status"])
    }

    @Test(
        "requiresSudo follows the tool's help",
        arguments: [
            ({ @Sendable in $0.open(["/tmp/A.xcodeproj"]) }, false),
            ({ @Sendable in $0.stop() }, false),
            ({ @Sendable in $0.status() }, false),
            ({ @Sendable in $0.showLogs() }, false),
            ({ @Sendable in $0.enable() }, true),
            ({ @Sendable in $0.disable() }, true),
            ({ @Sendable in $0.approve("id", timeframe: .always) }, true),
            ({ @Sendable in $0.allowFolder("/tmp", timeframe: .for24Hours) }, true),
            ({ @Sendable in $0.clearPermissions() }, true),
            ({ @Sendable in $0.resetAll() }, true),
            ({ @Sendable in $0.deny("id") }, true),
            ({ @Sendable in $0.custom(["enable"]) }, false),
            ({ @Sendable in $0 }, false),
            ({ @Sendable in $0.enable().status() }, false),
        ] as [(@Sendable (MCPServer) -> MCPServer, Bool)]
    )
    func requiresSudo(build: @Sendable (MCPServer) -> MCPServer, expected: Bool) {
        #expect(build(Self.server()).requiresSudo == expected)
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        let deny = Self.server().deny("id-1").trailingArguments(["--extra"])
        #expect(deny.command().arguments == ["mcp-server", "deny", "id-1", "--extra"])
        #expect(deny.status().command().arguments == ["mcp-server", "status"])
    }

    @Test("custom and trailingArguments are the escape hatches; format stays between them")
    func escapeHatches() {
        #expect(Self.server().custom(["future-command", "x"]).command().arguments == ["mcp-server", "future-command", "x"])
        #expect(Self.server().custom([]).command().arguments == ["mcp-server"])
        let status = Self.server().format(.json).status()
        #expect(status.trailingArguments(["--extra"]).command().arguments == ["mcp-server", "status", "--format", "json", "--extra"])
        #expect(
            status.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "mcp-server", "status", "--format", "json", "-b",
            ])
        #expect(status.trailingArguments(["-a"]).trailingArguments([]).command().arguments == ["mcp-server", "status", "--format", "json"])
    }

    @Test("Ids and paths with spaces or a leading dash stay single positionals")
    func awkwardValues() {
        #expect(Self.server().approve("-id", timeframe: .always).command().arguments == ["mcp-server", "approve", "-id", "--always"])
        #expect(Self.server().deny("-id 2").command().arguments == ["mcp-server", "deny", "-id 2"])
        #expect(
            Self.server().open(["/tmp/My App/App.xcodeproj"]).command().arguments == ["mcp-server", "open", "/tmp/My App/App.xcodeproj"])
    }

    @Test("Raw values match the tool's help")
    func rawValues() {
        #expect(MCPServerOutputFormat.allCases.map(\.rawValue) == ["text", "json"])
        #expect(MCPServerTimeframe.allCases.map(\.rawValue) == ["--always", "--for-24-hours"])
        #expect(MCPServerTimeframe.always.arguments == ["--always"])
    }
}
