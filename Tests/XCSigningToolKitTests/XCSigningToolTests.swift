import SwiftyShell
import Testing
import XcrunKit

@testable import XCSigningToolKit

@Suite("XCSigningTool")
struct XCSigningToolTests {
    private static func signingTool() -> XCSigningTool {
        XCSigningTool(context: ShellContext(environment: [:]))
    }

    @Test(
        "cloud-sign emits its full argv behind xcrun xcsigningtool",
        arguments: [
            (
                { @Sendable in $0.cloudSign("/b/ExampleApp.app", certificateSerialNumber: "0123ABCD", team: "ABCDE12345") },
                ["cloud-sign", "--path=/b/ExampleApp.app", "--certificate-serial-number=0123ABCD", "--team=ABCDE12345"]
            ),
            (
                { @Sendable in
                    $0.cloudSign(
                        "/b/ExampleApp.app",
                        certificateSerialNumber: "0123ABCD",
                        team: "ABCDE12345",
                        entitlementsFilePath: "/b/ExampleApp.entitlements",
                        authenticationKey: XCSigningToolAuthenticationKey(path: "/k/AuthKey.p8", identifier: "KEY1234567")
                    )
                },
                [
                    "cloud-sign", "--path=/b/ExampleApp.app", "--certificate-serial-number=0123ABCD", "--team=ABCDE12345",
                    "--entitlements-file-path=/b/ExampleApp.entitlements", "--authentication-key-path=/k/AuthKey.p8",
                    "--authentication-key-identifier=KEY1234567",
                ]
            ),
            (
                { @Sendable in
                    $0.cloudSign(
                        "/b/ExampleApp.framework",
                        certificateSerialNumber: "0123ABCD",
                        team: "ABCDE12345",
                        authenticationKey: XCSigningToolAuthenticationKey(
                            path: "/k/AuthKey.p8",
                            identifier: "KEY1234567",
                            providerIdentifier: "provider-1"
                        )
                    )
                },
                [
                    "cloud-sign", "--path=/b/ExampleApp.framework", "--certificate-serial-number=0123ABCD", "--team=ABCDE12345",
                    "--authentication-key-path=/k/AuthKey.p8", "--authentication-key-identifier=KEY1234567",
                    "--authentication-key-provider-identifier=provider-1",
                ]
            ),
        ] as [(@Sendable (XCSigningTool) -> XCSigningTool, [String])]
    )
    func operations(build: @Sendable (XCSigningTool) -> XCSigningTool, expected: [String]) {
        let command = build(Self.signingTool()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["xcsigningtool"] + expected)
    }

    @Test("A direct launcher runs xcsigningtool's own executable")
    func directLauncher() {
        let command = XCSigningTool(context: ShellContext(environment: [:]), launcher: .direct(path: "xcsigningtool"))
            .cloudSign("/b/A.app", certificateSerialNumber: "1", team: "T")
            .command()
        #expect(command.executableName == "xcsigningtool")
        #expect(command.arguments == ["cloud-sign", "--path=/b/A.app", "--certificate-serial-number=1", "--team=T"])
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationReplacement() {
        let signed = Self.signingTool().cloudSign("/b/A.app", certificateSerialNumber: "1", team: "T").trailingArguments(["--x"])
        #expect(
            signed.cloudSign("/b/B.app", certificateSerialNumber: "2", team: "U").command().arguments == [
                "xcsigningtool", "cloud-sign", "--path=/b/B.app", "--certificate-serial-number=2", "--team=U",
            ])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(Self.signingTool().custom(["future", "x"]).command().arguments == ["xcsigningtool", "future", "x"])
        #expect(Self.signingTool().custom([]).command().arguments == ["xcsigningtool"])
        let signed = Self.signingTool().cloudSign("/b/A.app", certificateSerialNumber: "1", team: "T")
        let base = ["xcsigningtool", "cloud-sign", "--path=/b/A.app", "--certificate-serial-number=1", "--team=T"]
        #expect(signed.trailingArguments(["--new=v"]).command().arguments == base + ["--new=v"])
        #expect(signed.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == base + ["-b"])
        #expect(signed.trailingArguments(["-a"]).trailingArguments([]).command().arguments == base)
    }

    @Test("Values with spaces or a leading dash stay values, and paths pass through unchanged")
    func awkwardValues() {
        #expect(
            Self.signingTool().cloudSign("/b/My App.app", certificateSerialNumber: "-1", team: "-My Team").command().arguments == [
                "xcsigningtool", "cloud-sign", "--path=/b/My App.app", "--certificate-serial-number=-1", "--team=-My Team",
            ])
        #expect(
            Self.signingTool().cloudSign("build/A.app", certificateSerialNumber: "1", team: "T").command().arguments == [
                "xcsigningtool", "cloud-sign", "--path=build/A.app", "--certificate-serial-number=1", "--team=T",
            ])
    }
}
