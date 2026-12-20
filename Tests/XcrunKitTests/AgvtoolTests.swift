import SwiftyShell
import Testing

@testable import XcrunKit

@Suite("Agvtool")
struct AgvtoolTests {
    private static func agvtool() -> Agvtool {
        Agvtool(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun agvtool",
        arguments: [
            ({ @Sendable in $0.whatVersion() }, ["what-version"]),
            ({ @Sendable in $0.whatVersion(terse: true) }, ["what-version", "-terse"]),
            ({ @Sendable in $0.whatMarketingVersion() }, ["what-marketing-version"]),
            ({ @Sendable in $0.whatMarketingVersion(terse: .terse) }, ["what-marketing-version", "-terse"]),
            ({ @Sendable in $0.whatMarketingVersion(terse: .firstOnly) }, ["what-marketing-version", "-terse1"]),
            ({ @Sendable in $0.nextVersion() }, ["next-version"]),
            ({ @Sendable in $0.nextVersion(all: true) }, ["next-version", "-all"]),
            ({ @Sendable in $0.newVersion("42") }, ["new-version", "42"]),
            ({ @Sendable in $0.newVersion("42", all: true) }, ["new-version", "-all", "42"]),
            ({ @Sendable in $0.newMarketingVersion("1.2.0") }, ["new-marketing-version", "1.2.0"]),
            ({ @Sendable in $0.tag() }, ["tag"]),
            ({ @Sendable in $0.tag(force: true, noUpdateCheck: true) }, ["tag", "-force", "-noupdatecheck"]),
            ({ @Sendable in $0.scm(.disabled).nextVersion(all: true) }, ["-noscm", "next-version", "-all"]),
            ({ @Sendable in $0.scm(.cvs).newVersion("42") }, ["-usecvs", "new-version", "42"]),
            ({ @Sendable in $0.scm(.subversion).newMarketingVersion("1.2.0") }, ["-usesvn", "new-marketing-version", "1.2.0"]),
            ({ @Sendable in $0.scm(.subversion).tag(force: true) }, ["-usesvn", "tag", "-force"]),
        ] as [(@Sendable (Agvtool) -> Agvtool, [String])]
    )
    func operations(build: @Sendable (Agvtool) -> Agvtool, expected: [String]) {
        let command = build(Self.agvtool()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["agvtool"] + expected)
    }

    @Test("A direct launcher runs agvtool's own executable")
    func directLauncher() {
        let command = Agvtool(context: ShellContext(environment: [:]), launcher: .direct(path: "/usr/bin/agvtool")).whatVersion().command()
        #expect(command.executableName == "/usr/bin/agvtool")
        #expect(command.arguments == ["what-version"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(Self.agvtool().newVersion("42").trailingArguments(["-x"]).whatVersion().command().arguments == ["agvtool", "what-version"])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(
            Self.agvtool().custom(["-noscm", "next-version", "-all"]).command().arguments == ["agvtool", "-noscm", "next-version", "-all"])
        #expect(Self.agvtool().custom([]).command().arguments == ["agvtool"])
        let what = Self.agvtool().whatVersion()
        #expect(what.trailingArguments(["-terse"]).command().arguments == ["agvtool", "what-version", "-terse"])
        #expect(what.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["agvtool", "what-version", "-b"])
        #expect(what.trailingArguments(["-a"]).trailingArguments([]).command().arguments == ["agvtool", "what-version"])
    }

    @Test("Versions with spaces or a leading dash stay single arguments")
    func awkwardValues() {
        #expect(Self.agvtool().newMarketingVersion("1.0 beta").command().arguments == ["agvtool", "new-marketing-version", "1.0 beta"])
        #expect(Self.agvtool().newVersion("-1").command().arguments == ["agvtool", "new-version", "-1"])
    }

    @Test("Raw values match agvtool help")
    func rawValues() {
        #expect(AgvtoolTerseness.allCases.map(\.rawValue) == ["-terse", "-terse1"])
        #expect(AgvtoolSCM.allCases.map(\.rawValue) == ["-noscm", "-usecvs", "-usesvn"])
    }

    @Test("The SCM mode persists in either call order and renders once")
    func scmPersists() {
        let before = Self.agvtool().scm(.cvs).scm(.disabled).nextVersion().command().arguments
        let after = Self.agvtool().nextVersion().scm(.cvs).scm(.disabled).command().arguments
        #expect(before == ["agvtool", "-noscm", "next-version"])
        #expect(after == before)
        let configured = Self.agvtool().scm(.disabled)
        #expect(configured.newVersion("1").tag().command().arguments == ["agvtool", "-noscm", "tag"])
        #expect(configured.tag().scm(nil).command().arguments == ["agvtool", "tag"])
        #expect(
            configured.tag().trailingArguments(["-baseurlfortag", "https://svn.example.test/tags"]).command().arguments == [
                "agvtool", "-noscm", "tag", "-baseurlfortag", "https://svn.example.test/tags",
            ])
    }

    @Test(
        "The SCM mode never reaches an operation that does not take it",
        arguments: [
            ({ @Sendable in $0.whatVersion() }, ["what-version"]),
            ({ @Sendable in $0.whatMarketingVersion(terse: .terse) }, ["what-marketing-version", "-terse"]),
            ({ @Sendable in $0.custom(["submit", "-bytag", "Example"]) }, ["submit", "-bytag", "Example"]),
        ] as [(@Sendable (Agvtool) -> Agvtool, [String])]
    )
    func scmSkipsOtherOperations(build: @Sendable (Agvtool) -> Agvtool, expected: [String]) {
        #expect(build(Self.agvtool().scm(.disabled)).command().arguments == ["agvtool"] + expected)
    }
}
