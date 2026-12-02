import Testing

@testable import XcodeBuildKit

struct XcodeSelectTests {
    @Test func printsTheDeveloperDirectory() {
        let command = XcodeSelect().printPath().command()
        #expect(command.executableName == "xcode-select")
        #expect(command.arguments == ["-p"])
    }

    @Test(
        "Selects or installs the developer tools",
        arguments: [
            ({ @Sendable in $0.install() }, ["--install"]),
            (
                { @Sendable in $0.switchPath("/Applications/Xcode.app/Contents/Developer") },
                [
                    "--switch", "/Applications/Xcode.app/Contents/Developer",
                ]
            ),
        ] as [(@Sendable (XcodeSelect) -> XcodeSelect, [String])]
    )
    func mutatingOperations(build: @Sendable (XcodeSelect) -> XcodeSelect, expected: [String]) {
        #expect(build(XcodeSelect(context: .init(environment: [:]), executablePath: "xcode-select")).command().arguments == expected)
    }

    @Test func honoursExecutablePath() {
        #expect(XcodeSelect(executablePath: "/usr/bin/xcode-select").printPath().command().executableName == "/usr/bin/xcode-select")
    }
}
