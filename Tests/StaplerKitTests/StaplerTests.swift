import SwiftyShell
import Testing
import XcrunKit

@testable import StaplerKit

@Suite("Stapler")
struct StaplerTests {
    private static func stapler() -> Stapler {
        Stapler(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun stapler",
        arguments: [
            ({ @Sendable in $0.staple("ExampleApp.dmg") }, ["staple", "--", "ExampleApp.dmg"]),
            ({ @Sendable in $0.validate("ExampleApp.app") }, ["validate", "--", "ExampleApp.app"]),
            ({ @Sendable in $0.quiet().staple("ExampleApp.pkg") }, ["staple", "-q", "--", "ExampleApp.pkg"]),
            ({ @Sendable in $0.validate("ExampleApp.app").verbose() }, ["validate", "-v", "--", "ExampleApp.app"]),
            ({ @Sendable in $0.quiet().verbose().staple("ExampleApp.dmg") }, ["staple", "-q", "-v", "--", "ExampleApp.dmg"]),
        ] as [(@Sendable (Stapler) -> Stapler, [String])]
    )
    func operations(build: @Sendable (Stapler) -> Stapler, expected: [String]) {
        let command = build(Self.stapler()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["stapler"] + expected)
    }

    @Test("A direct launcher runs stapler's own executable")
    func directLauncher() {
        let command = Stapler(context: ShellContext(environment: [:]), launcher: .direct(path: "/usr/bin/stapler")).validate("A.app")
            .command()
        #expect(command.executableName == "/usr/bin/stapler")
        #expect(command.arguments == ["validate", "--", "A.app"])
    }

    @Test("Options persist across operations and setters keep the last value")
    func optionsPersist() {
        let configured = Self.stapler().verbose().verbose().quiet(true).quiet(false)
        #expect(configured.staple("A.dmg").validate("B.dmg").command().arguments == ["stapler", "validate", "-v", "--", "B.dmg"])
        #expect(configured.verbose(false).staple("A.dmg").command().arguments == ["stapler", "staple", "--", "A.dmg"])
    }

    @Test("Selecting another operation drops the previous path and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.stapler().staple("A.dmg").trailingArguments(["-x"]).validate("B.dmg").command().arguments == [
                "stapler", "validate", "--", "B.dmg",
            ])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(Self.stapler().quiet().custom(["future", "A.dmg"]).command().arguments == ["stapler", "future", "A.dmg", "-q"])
        #expect(Self.stapler().custom([]).command().arguments == ["stapler"])
        let staple = Self.stapler().staple("A.dmg")
        #expect(staple.trailingArguments(["--new"]).command().arguments == ["stapler", "staple", "--new", "--", "A.dmg"])
        #expect(
            staple.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["stapler", "staple", "-b", "--", "A.dmg"])
        #expect(staple.trailingArguments(["-a"]).trailingArguments([]).command().arguments == ["stapler", "staple", "--", "A.dmg"])
    }

    @Test("Paths with spaces or a leading dash stay paths")
    func awkwardValues() {
        #expect(Self.stapler().staple("-My App.dmg").command().arguments == ["stapler", "staple", "--", "-My App.dmg"])
        #expect(Self.stapler().verbose().validate("-weird.dmg").command().arguments == ["stapler", "validate", "-v", "--", "-weird.dmg"])
    }
}
