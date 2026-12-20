import Foundation
import SwiftyShell
import Testing
import XcrunKit

@testable import XcodeMCPKit

@Suite("MCPBridge")
struct MCPBridgeTests {
    private static let sessionID = UUID(uuidString: "00000000-0000-4000-8000-000000000001") ?? UUID()

    private static func bridge(_ launcher: XcrunLauncher = .xcrun()) -> MCPBridge {
        MCPBridge(context: ShellContext(environment: [:]), launcher: launcher)
    }

    @Test(
        "Every operation emits its full argv under both launchers",
        arguments: [
            ({ @Sendable in $0.bridge() }, []),
            ({ @Sendable in $0.runAgent(.claude) }, ["run-agent", "claude"]),
            ({ @Sendable in $0.runAgent(.claude, dryRun: true) }, ["run-agent", "--dry-run", "claude"]),
            ({ @Sendable in $0.runAgent(.claude, xcodeTools: false) }, ["run-agent", "--no-xcode-tools", "claude"]),
            (
                { @Sendable in
                    $0.runAgent(.claude, dryRun: true, xcodeTools: false, agentArguments: ["--model", "opus", "-p", "fix the bug"])
                },
                ["run-agent", "--dry-run", "--no-xcode-tools", "claude", "--model", "opus", "-p", "fix the bug"]
            ),
            ({ @Sendable in $0.runAgent(XcodeAgentName("example-agent")) }, ["run-agent", "example-agent"]),
            ({ @Sendable in $0.exportSkills() }, ["run-agent", "skills", "export"]),
            (
                { @Sendable in $0.exportSkills(outputDir: "/tmp/Example Skills", replaceExisting: true) },
                ["run-agent", "skills", "export", "--output-dir", "/tmp/Example Skills", "--replace-existing"]
            ),
            (
                { @Sendable in $0.pluginPath(pluginFormat: XcodeAgentPluginFormat("example")) },
                ["run-agent", "plugin", "path", "--plugin-format", "example"]
            ),
        ] as [(@Sendable (MCPBridge) -> MCPBridge, [String])]
    )
    func operations(build: @Sendable (MCPBridge) -> MCPBridge, expected: [String]) {
        let viaXcrun = build(Self.bridge()).command()
        #expect(viaXcrun.executableName == "xcrun")
        #expect(viaXcrun.arguments == ["mcpbridge"] + expected)
        #expect(viaXcrun.environmentOverrides.isEmpty)

        let direct = build(Self.bridge(.direct(path: "/opt/xcode/mcpbridge"))).command()
        #expect(direct.executableName == "/opt/xcode/mcpbridge")
        #expect(direct.arguments == expected)
    }

    @Test("The default operation is the bridge with no arguments")
    func defaultOperation() {
        #expect(Self.bridge().command().arguments == ["mcpbridge"])
        #expect(Self.bridge(.direct(path: "mcpbridge")).command().arguments.isEmpty)
    }

    @Test("Environment options render only as environment overrides")
    func environmentOptions() {
        let command = Self.bridge().xcodePID(12_345).sessionID(Self.sessionID).command()
        #expect(command.arguments == ["mcpbridge"])
        #expect(
            command.environmentOverrides == [
                "MCP_XCODE_PID": "12345",
                "MCP_XCODE_SESSION_ID": "00000000-0000-4000-8000-000000000001",
            ])
    }

    @Test("Setting an environment option twice keeps the last value and nil removes it")
    func environmentSetters() {
        #expect(Self.bridge().xcodePID(1).xcodePID(2).command().environmentOverrides == ["MCP_XCODE_PID": "2"])
        #expect(Self.bridge().xcodePID(1).xcodePID(nil).command().environmentOverrides.isEmpty)
        #expect(Self.bridge().sessionID(Self.sessionID).sessionID(nil).command().environmentOverrides.isEmpty)
    }

    @Test("Environment options persist across operations in either order")
    func environmentPersists() {
        let before = Self.bridge().xcodePID(7).runAgent(.claude, dryRun: true).command()
        let after = Self.bridge().runAgent(.claude, dryRun: true).xcodePID(7).command()
        #expect(before.arguments == ["mcpbridge", "run-agent", "--dry-run", "claude"])
        #expect(before.arguments == after.arguments)
        #expect(before.environmentOverrides == ["MCP_XCODE_PID": "7"])
        #expect(after.environmentOverrides == ["MCP_XCODE_PID": "7"])
    }

    @Test("The typed environment option wins over a family env override of the same name")
    func typedEnvironmentWins() {
        let command = Self.bridge().env("MCP_XCODE_PID", "1").xcodePID(2).env("OTHER", "x").command()
        #expect(command.environmentOverrides == ["MCP_XCODE_PID": "2", "OTHER": "x"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        let agent = Self.bridge().runAgent(.claude, agentArguments: ["--model", "opus"]).trailingArguments(["--verbose"])
        #expect(agent.command().arguments == ["mcpbridge", "run-agent", "claude", "--model", "opus", "--verbose"])
        #expect(agent.bridge().command().arguments == ["mcpbridge"])
        #expect(agent.exportSkills().command().arguments == ["mcpbridge", "run-agent", "skills", "export"])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(Self.bridge().custom(["run-agent", "--help"]).command().arguments == ["mcpbridge", "run-agent", "--help"])
        #expect(Self.bridge().custom([]).command().arguments == ["mcpbridge"])
        let skills = Self.bridge().exportSkills()
        #expect(
            skills.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "mcpbridge", "run-agent", "skills", "export", "-b",
            ])
        #expect(
            skills.trailingArguments(["-a"]).trailingArguments([]).command().arguments == ["mcpbridge", "run-agent", "skills", "export"])
        #expect(Self.bridge().xcodePID(3).custom(["x"]).command().environmentOverrides == ["MCP_XCODE_PID": "3"])
    }

    @Test("Agent arguments with spaces or a leading dash stay single arguments, in order")
    func awkwardValues() {
        #expect(
            Self.bridge().runAgent(XcodeAgentName("-agent"), agentArguments: ["-p", "a b", "--", "-c"]).command().arguments == [
                "mcpbridge", "run-agent", "-agent", "-p", "a b", "--", "-c",
            ])
        #expect(
            Self.bridge().exportSkills(outputDir: "-My Skills").command().arguments == [
                "mcpbridge", "run-agent", "skills", "export", "--output-dir", "-My Skills",
            ])
    }

    @Test("Raw values match the tool's help")
    func rawValues() {
        #expect(XcodeAgentName.claude.rawValue == "claude")
        #expect(XcodeAgentPluginFormat("example").rawValue == "example")
    }
}
