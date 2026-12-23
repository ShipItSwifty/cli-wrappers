import JavaCLIKit
import SwiftyShell
import Testing

@Suite("JavaCLI argv")
struct JavaCLITests {
    private let java = JavaCLI(context: ShellContext(environment: [:]), executablePath: "java")

    @Test("Version and the escape hatches render the whole argv")
    func operations() {
        #expect(java.version().command().arguments == ["-version"])
        #expect(java.custom(["-jar", "my app.jar"]).command().arguments == ["-jar", "my app.jar"])
        #expect(java.custom(["-help"]).trailingArguments(["-X"]).version().command().arguments == ["-version"])
        #expect(java.version().trailingArguments(["-d64"]).command().arguments == ["-version", "-d64"])
    }
}
