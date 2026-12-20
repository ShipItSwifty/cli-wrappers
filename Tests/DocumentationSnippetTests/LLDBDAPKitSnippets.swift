import LLDBDAPKit
import SwiftyShell

enum LLDBDAPKitSnippets {
    static func command(shell: ShellContext) {
        let server = LLDBDAP(context: shell)
            .replMode(.command)
            .listen(.listen(host: "localhost", port: 4711))
        _ = server
    }

    static func catalog(shell: ShellContext) {
        let server = LLDBDAP(context: shell)
            .preInitCommands(["command script import helpers.py"])
            .listen(.accept(path: "/tmp/ExampleApp-dap.sock"))
        _ = server
    }
}
