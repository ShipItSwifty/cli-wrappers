import LLVMProfdataKit
import SwiftyShell

enum LLVMProfdataKitSnippets {
    static func command(shell: ShellContext) {
        let merge = LLVMProfdata(context: shell)
            .merge(["default.profraw"], output: "coverage.profdata", options: [.sparse])
        _ = merge
    }

    static func catalog(shell: ShellContext) {
        let merge = LLVMProfdata(context: shell)
            .merge(["default.profraw"], output: "coverage.profdata", options: [.sparse, .numThreads(4)])
        _ = merge
    }
}
