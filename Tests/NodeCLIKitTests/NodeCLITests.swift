import NodeCLIKit
import SwiftyShell
import Testing

@Suite("NodeCLI argv")
struct NodeCLITests {
    private let shell = ShellContext(environment: [:])

    @Test("node renders its version and escape hatches")
    func node() {
        let node = NodeCLI(context: shell, executablePath: "node")
        #expect(node.version().command().arguments == ["--version"])
        #expect(node.custom(["my script.js"]).command().arguments == ["my script.js"])
        #expect(node.version().trailingArguments(["--trace-warnings"]).command().arguments == ["--version", "--trace-warnings"])
    }

    @Test("npx renders its version and escape hatches")
    func npx() {
        let npx = NpxCLI(context: shell, executablePath: "npx")
        #expect(npx.version().command().arguments == ["--version"])
        #expect(npx.custom(["expo"]).trailingArguments(["--help"]).command().arguments == ["expo", "--help"])
    }
}
