import SwiftyShell
import Testing

@testable import XcodeBuildKit

@Suite("XcodeSelect")
struct XcodeSelectTests {
    private func xcodeSelect() -> XcodeSelect {
        XcodeSelect(context: ShellContext(environment: [:]), executablePath: "xcode-select")
    }

    @Test func printsTheDeveloperDirectory() {
        let command = XcodeSelect(context: ShellContext(environment: [:])).printPath().command()
        #expect(command.executableName == "xcode-select")
        #expect(command.arguments == ["-p"])
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.install() }, ["--install"]),
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.reset() }, ["--reset"]),
            (
                { @Sendable in $0.switchPath("/Applications/Xcode.app/Contents/Developer") },
                ["--switch", "/Applications/Xcode.app/Contents/Developer"]
            ),
            ({ @Sendable in $0.switchPath("/Applications/Xcode beta.app") }, ["--switch", "/Applications/Xcode beta.app"]),
            ({ @Sendable in $0.help() }, ["--help"]),
            ({ @Sendable in $0.custom(["--print-path"]) }, ["--print-path"]),
            ({ @Sendable in $0.custom([]) }, []),
        ] as [(@Sendable (XcodeSelect) -> XcodeSelect, [String])]
    )
    func operations(build: @Sendable (XcodeSelect) -> XcodeSelect, expected: [String]) {
        #expect(build(xcodeSelect()).command().arguments == expected)
    }

    @Test func selectingAnotherOperationReplacesThePreviousOneAndItsTrailingArguments() {
        #expect(xcodeSelect().switchPath("/A").printPath().command().arguments == ["-p"])
        #expect(xcodeSelect().printPath().trailingArguments(["--raw"]).version().command().arguments == ["--version"])
    }

    @Test func trailingArgumentsAreReplacedNotAppended() {
        let arguments = xcodeSelect().printPath().trailingArguments(["-a"]).trailingArguments(["-b", "two words"]).command().arguments
        #expect(arguments == ["-p", "-b", "two words"])
    }

    @Test func honoursExecutablePath() {
        let select = XcodeSelect(context: ShellContext(environment: [:]), executablePath: "/usr/bin/xcode-select")
        #expect(select.printPath().command().executableName == "/usr/bin/xcode-select")
    }
}
