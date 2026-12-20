import SwiftyShell
import Testing
import XcrunKit

@testable import XcodeMCPKit

@Suite("LLDBMCP")
struct LLDBMCPTests {
    private static func lldbMCP(_ launcher: XcrunLauncher = .xcrun()) -> LLDBMCP {
        LLDBMCP(context: ShellContext(environment: [:]), launcher: launcher)
    }

    @Test("The bridge takes no arguments under either launcher")
    func bridge() {
        let viaXcrun = Self.lldbMCP().bridge().command()
        #expect(viaXcrun.executableName == "xcrun")
        #expect(viaXcrun.arguments == ["lldb-mcp"])
        #expect(viaXcrun.environmentOverrides.isEmpty)

        let direct = Self.lldbMCP(.direct(path: "/opt/xcode/lldb-mcp")).command()
        #expect(direct.executableName == "/opt/xcode/lldb-mcp")
        #expect(direct.arguments.isEmpty)
    }

    @Test("lldbExecutablePath is an environment override that persists, keeps the last value, and nil removes")
    func lldbExecutablePath() {
        let set = Self.lldbMCP().lldbExecutablePath("/opt/example/lldb")
        #expect(set.command().arguments == ["lldb-mcp"])
        #expect(set.command().environmentOverrides == ["LLDB_EXE_PATH": "/opt/example/lldb"])
        #expect(set.lldbExecutablePath("/opt/other lldb").command().environmentOverrides == ["LLDB_EXE_PATH": "/opt/other lldb"])
        #expect(set.lldbExecutablePath(nil).command().environmentOverrides.isEmpty)
        #expect(set.custom(["--x"]).bridge().command().environmentOverrides == ["LLDB_EXE_PATH": "/opt/example/lldb"])
    }

    @Test("custom and trailingArguments are the escape hatches; bridge drops them")
    func escapeHatches() {
        #expect(Self.lldbMCP().custom(["--version"]).command().arguments == ["lldb-mcp", "--version"])
        #expect(Self.lldbMCP().trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["lldb-mcp", "-b"])
        #expect(Self.lldbMCP().custom(["--x"]).trailingArguments(["-a"]).bridge().command().arguments == ["lldb-mcp"])
    }
}
