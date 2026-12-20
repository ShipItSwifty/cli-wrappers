import SwiftyShell
import Testing

@testable import CodesignKit

typealias CodesignBuilder = @Sendable (Codesign) -> Codesign

@Suite("Codesign")
struct CodesignTests {
    private static func codesign() -> Codesign {
        Codesign(context: ShellContext(environment: [:]), executablePath: "codesign")
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.sign("A.app", identity: "-") }, ["--sign", "-", "--", "A.app"]),
            (
                { @Sendable in $0.sign("A.app", identity: "-", force: true, timestamp: false) },
                ["--force", "--sign", "-", "--timestamp=none", "--", "A.app"]
            ),
            (
                {
                    @Sendable in
                    $0.sign(
                        "A.app", identity: "Apple Distribution", force: true, entitlements: "e.plist", options: [.runtime, .library],
                        timestamp: true, keychain: "ci.keychain", deep: true, preserveMetadata: [.identifier, .launchConstraints])
                },
                [
                    "--force", "--sign", "Apple Distribution", "--entitlements", "e.plist", "--options", "runtime,library", "--timestamp",
                    "--keychain", "ci.keychain", "--deep", "--preserve-metadata=identifier,launch-constraints", "--", "A.app",
                ]
            ),
            ({ @Sendable in $0.verify("A.app") }, ["--verify", "--", "A.app"]),
            (
                { @Sendable in $0.verify("A.app", deep: true, strict: true, verbose: 2) },
                ["--verify", "--verbose=2", "--deep", "--strict", "--", "A.app"]
            ),
            ({ @Sendable in $0.display("A.app") }, ["--display", "--", "A.app"]),
            ({ @Sendable in $0.display("A.app", verbose: 4) }, ["--display", "--verbose=4", "--", "A.app"]),
            ({ @Sendable in $0.entitlements("A.app") }, ["--display", "--entitlements", "-", "--", "A.app"]),
            ({ @Sendable in $0.entitlements("A.app", format: .xml) }, ["--display", "--entitlements", "-", "--xml", "--", "A.app"]),
            (
                { @Sendable in $0.entitlements("A.app", output: "/tmp/e.der", format: .der) },
                ["--display", "--entitlements", "/tmp/e.der", "--der", "--", "A.app"]
            ),
            ({ @Sendable in $0.removeSignature("A.app") }, ["--remove-signature", "--", "A.app"]),
        ] as [(CodesignBuilder, [String])]
    )
    func operations(build: CodesignBuilder, expected: [String]) {
        #expect(build(Self.codesign()).command().arguments == expected)
    }

    @Test("Closed value sets match the names man codesign lists")
    func rawValues() {
        #expect(CodesignOptionFlag.allCases.map(\.rawValue) == ["kill", "hard", "host", "expires", "library", "runtime", "linker-signed"])
        #expect(
            CodesignPreservedMetadata.allCases.map(\.rawValue) == [
                "identifier", "entitlements", "requirements", "flags", "runtime", "launch-constraints", "library-constraints",
            ])
        #expect(CodesignEntitlementsFormat.allCases.map(\.rawValue) == ["xml", "der"])
    }

    @Test("Signing replaces an existing signature only when asked")
    func forceIsOptIn() {
        #expect(Self.codesign().sign("A.app", identity: "-").command().arguments == ["--sign", "-", "--", "A.app"])
        #expect(Self.codesign().sign("A.app", identity: "-", force: true).command().arguments == ["--force", "--sign", "-", "--", "A.app"])
    }

    @Test("The executable path is honoured")
    func executablePath() {
        let command = Codesign(context: ShellContext(environment: [:]), executablePath: "/usr/bin/codesign").display("A.app").command()
        #expect(command.executableName == "/usr/bin/codesign")
        #expect(Self.codesign().display("A.app").command().executableName == "codesign")
        #expect(Self.codesign().command().arguments.isEmpty)
    }

    @Test("Selecting another operation drops the previous paths and trailing arguments")
    func operationReplacement() {
        #expect(Self.codesign().sign("A.app", identity: "-").verify("B.app").command().arguments == ["--verify", "--", "B.app"])
        #expect(
            Self.codesign().display("A.app").trailingArguments(["-r-"]).removeSignature("B.app").command().arguments == [
                "--remove-signature", "--", "B.app",
            ])
    }

    @Test("Custom passes its arguments as given, with no separator")
    func custom() {
        #expect(Self.codesign().custom(["--validate-constraint", "c.plist"]).command().arguments == ["--validate-constraint", "c.plist"])
        #expect(Self.codesign().verify("A.app").custom(["-h", "+1"]).command().arguments == ["-h", "+1"])
        #expect(Self.codesign().custom([]).command().arguments.isEmpty)
        #expect(Self.codesign().custom(["--display"]).trailingArguments(["A.app"]).command().arguments == ["--display", "A.app"])
    }

    @Test("Trailing arguments go before the separator and a second call replaces the first")
    func trailingArguments() {
        #expect(
            Self.codesign().sign("A.app", identity: "-").trailingArguments(["--identifier", "x"]).trailingArguments(["--dryrun"])
                .command().arguments == ["--sign", "-", "--dryrun", "--", "A.app"])
        #expect(Self.codesign().verify("A.app").trailingArguments([]).command().arguments == ["--verify", "--", "A.app"])
    }

    @Test("Paths with spaces or a leading dash stay paths, and empty lists add nothing")
    func awkwardValues() {
        #expect(Self.codesign().verify("-odd.app").command().arguments == ["--verify", "--", "-odd.app"])
        #expect(
            Self.codesign().sign("My App.app", identity: "Developer ID Application: Example", options: [], preserveMetadata: [])
                .command().arguments == ["--sign", "Developer ID Application: Example", "--", "My App.app"])
    }
}
