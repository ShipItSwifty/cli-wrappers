import Testing

@testable import SecurityKit

struct SecurityCLITests {
    @Test func buildsAvailabilityProbeWithSupportedHelpSubcommand() {
        let command = SecurityCLI()
            .help()
            .command()

        #expect(command.executableName == "security")
        #expect(command.arguments == ["help"])
    }

    @Test func buildsCreateKeychainCommand() {
        let command = SecurityCLI()
            .createKeychain(name: "ci.keychain", password: "secret")
            .command()

        #expect(command.arguments == ["create-keychain", "-p", "secret", "ci.keychain"])
    }

    @Test func buildsCertificateImportWithTrustedApplications() {
        let command = SecurityCLI()
            .importCertificate(
                at: "/tmp/cert.p12",
                keychainName: "ci.keychain",
                password: "p12pass",
                trustedApplications: ["/usr/bin/codesign", "/usr/bin/security"]
            )
            .command()

        #expect(
            command.arguments == [
                "import", "/tmp/cert.p12",
                "-k", "ci.keychain",
                "-P", "p12pass",
                "-T", "/usr/bin/codesign",
                "-T", "/usr/bin/security",
            ])
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.help("import") }, ["help", "import"]),
            ({ @Sendable in $0.createKeychain(name: "ci.keychain") }, ["create-keychain", "ci.keychain"]),
            (
                { @Sendable in $0.setKeychainSettings(name: "ci.keychain", timeout: 3600) },
                ["set-keychain-settings", "-lut", "3600", "ci.keychain"]
            ),
            ({ @Sendable in $0.setUserKeychainSearchList(["a", "b"]) }, ["list-keychains", "-d", "user", "-s", "a", "b"]),
            (
                { @Sendable in $0.setKeyPartitionList(services: "apple:", password: "pw", keychainName: "ci.keychain") },
                ["set-key-partition-list", "-S", "apple:", "-s", "-k", "pw", "ci.keychain"]
            ),
            ({ @Sendable in $0.unlockKeychain(name: "ci.keychain", password: "pw") }, ["unlock-keychain", "-p", "pw", "ci.keychain"]),
            ({ @Sendable in $0.unlockKeychain(name: "ci.keychain") }, ["unlock-keychain", "ci.keychain"]),
            ({ @Sendable in $0.deleteKeychain(name: "ci.keychain") }, ["delete-keychain", "ci.keychain"]),
        ] as [(@Sendable (SecurityCLI) -> SecurityCLI, [String])]
    )
    func operations(build: @Sendable (SecurityCLI) -> SecurityCLI, expected: [String]) {
        #expect(build(SecurityCLI(context: .init(environment: [:]), executablePath: "security")).command().arguments == expected)
    }

    @Test func promptingFormsNeverCarryAPassword() {
        #expect(!SecurityCLI().unlockKeychain(name: "k").command().arguments.contains("-p"))
        #expect(!SecurityCLI().createKeychain(name: "k").command().arguments.contains("-p"))
    }
}
