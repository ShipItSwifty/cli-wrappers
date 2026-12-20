import SwiftyShell
import Testing
import XcrunKit

@testable import LLDBDAPKit

@Suite("LLDBDAP")
struct LLDBDAPTests {
    private static func dap() -> LLDBDAP {
        LLDBDAP(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun lldb-dap",
        arguments: [
            ({ @Sendable in $0 }, []),
            ({ @Sendable in $0.stdio() }, []),
            ({ @Sendable in $0.listen(.listen(host: "localhost", port: 4711)) }, ["--connection", "listen://localhost:4711"]),
            ({ @Sendable in $0.listen(.accept(path: "/tmp/dap.sock")) }, ["--connection", "accept:///tmp/dap.sock"]),
            ({ @Sendable in $0.listProcesses() }, ["--list-processes"]),
            (
                { @Sendable in $0.listProcesses(platform: LLDBDAPPlatform(name: "remote-linux")) },
                ["--list-processes", "--platform", "remote-linux"]
            ),
            (
                { @Sendable in $0.listProcesses(platform: LLDBDAPPlatform(name: "remote-linux", url: "connect://192.0.2.1:1234")) },
                ["--list-processes", "--platform", "remote-linux", "--platform-url", "connect://192.0.2.1:1234"]
            ),
            ({ @Sendable in $0.version() }, ["--version"]),
        ] as [(@Sendable (LLDBDAP) -> LLDBDAP, [String])]
    )
    func operations(build: @Sendable (LLDBDAP) -> LLDBDAP, expected: [String]) {
        let command = build(Self.dap()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["lldb-dap"] + expected)
    }

    @Test("A direct launcher runs lldb-dap's own executable")
    func directLauncher() {
        let command = LLDBDAP(context: ShellContext(environment: [:]), launcher: .direct(path: "/usr/bin/lldb-dap")).version().command()
        #expect(command.executableName == "/usr/bin/lldb-dap")
        #expect(command.arguments == ["--version"])
    }

    @Test("Session options render for stdio and listen, in either call order")
    func sessionOptions() {
        let configured = Self.dap()
            .preInitCommands(["settings set target.x86-disassembly-flavor intel", "command script import helpers.py"])
            .replMode(.command)
            .waitForDebugger()
        let options = [
            "--pre-init-command", "settings set target.x86-disassembly-flavor intel", "--pre-init-command",
            "command script import helpers.py",
            "--repl-mode", "command", "--wait-for-debugger",
        ]
        #expect(configured.command().arguments == ["lldb-dap"] + options)
        #expect(
            configured.listen(.accept(path: "/tmp/dap.sock")).command().arguments == ["lldb-dap", "--connection", "accept:///tmp/dap.sock"]
                + options)
        #expect(
            Self.dap().listen(.listen(host: "localhost", port: 1)).replMode(.auto).command().arguments == [
                "lldb-dap", "--connection", "listen://localhost:1", "--repl-mode", "auto",
            ])
    }

    @Test("Session options never reach list-processes, version, or custom, and come back for a session")
    func sessionOptionsDoNotLeak() {
        let configured = Self.dap().preInitCommands(["a"]).replMode(.variable).waitForDebugger()
        #expect(configured.listProcesses().command().arguments == ["lldb-dap", "--list-processes"])
        #expect(configured.version().command().arguments == ["lldb-dap", "--version"])
        #expect(
            configured.custom(["--launch-target", "ExampleApp", "-flag"]).command().arguments == [
                "lldb-dap", "--launch-target", "ExampleApp", "-flag",
            ])
        #expect(
            configured.version().stdio().command().arguments == [
                "lldb-dap", "--pre-init-command", "a", "--repl-mode", "variable", "--wait-for-debugger",
            ])
    }

    @Test("Setters keep the last value, and empty or nil removes it")
    func settersAreIdempotent() {
        let twice = Self.dap().preInitCommands(["a"]).preInitCommands(["b"]).replMode(.command).replMode(.auto).waitForDebugger()
            .waitForDebugger()
        #expect(twice.command().arguments == ["lldb-dap", "--pre-init-command", "b", "--repl-mode", "auto", "--wait-for-debugger"])
        #expect(twice.preInitCommands([]).replMode(nil).waitForDebugger(false).command().arguments == ["lldb-dap"])
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationReplacement() {
        let listing = Self.dap().listProcesses(platform: LLDBDAPPlatform(name: "host")).trailingArguments(["--x"])
        #expect(listing.version().command().arguments == ["lldb-dap", "--version"])
        #expect(Self.dap().listen(.accept(path: "/tmp/a")).stdio().command().arguments == ["lldb-dap"])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(Self.dap().custom([]).command().arguments == ["lldb-dap"])
        let session = Self.dap().replMode(.command)
        #expect(session.trailingArguments(["--new", "v"]).command().arguments == ["lldb-dap", "--repl-mode", "command", "--new", "v"])
        #expect(
            session.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["lldb-dap", "--repl-mode", "command", "-b"])
        #expect(session.trailingArguments(["-a"]).trailingArguments([]).command().arguments == ["lldb-dap", "--repl-mode", "command"])
    }

    @Test("Values with spaces or a leading dash stay single arguments")
    func awkwardValues() {
        #expect(
            Self.dap().preInitCommands(["-c x", "settings set a b"]).listen(.accept(path: "/tmp/My Socket")).command().arguments == [
                "lldb-dap", "--connection", "accept:///tmp/My Socket", "--pre-init-command", "-c x", "--pre-init-command",
                "settings set a b",
            ])
    }

    @Test("Raw values match lldb-dap help")
    func rawValues() {
        #expect(LLDBDAPReplMode.allCases.map(\.rawValue) == ["variable", "command", "auto"])
    }

    @Test("decodeProcesses reads full and minimal entries")
    func decodeProcesses() throws {
        let output = """
            [{"executable":"/Applications/ExampleApp.app/Contents/MacOS/ExampleApp","name":"ExampleApp","pid":4242,"triple":"arm64-apple-macosx","user":501},{"pid":1}]
            """
        let processes = try LLDBDAP.decodeProcesses(output)
        #expect(
            processes == [
                LLDBDAPProcess(
                    pid: 4242,
                    name: "ExampleApp",
                    triple: "arm64-apple-macosx",
                    userID: 501,
                    executable: "/Applications/ExampleApp.app/Contents/MacOS/ExampleApp"
                ),
                LLDBDAPProcess(pid: 1),
            ])
        #expect(try LLDBDAP.decodeProcesses("[]\n").isEmpty)
        #expect(throws: DecodingError.self) { try LLDBDAP.decodeProcesses("{\"pid\":1}") }
    }
}
