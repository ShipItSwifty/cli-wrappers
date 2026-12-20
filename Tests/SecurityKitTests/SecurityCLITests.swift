import SwiftyShell
import Testing

@testable import SecurityKit

typealias SecurityCLIBuilder = @Sendable (SecurityCLI) -> SecurityCLI

@Suite("SecurityCLI")
struct SecurityCLITests {
    private static func security() -> SecurityCLI {
        SecurityCLI(context: ShellContext(environment: [:]), executablePath: "security")
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.help() }, ["help"]),
            ({ @Sendable in $0.help("import") }, ["help", "import"]),
            ({ @Sendable in $0.createKeychain("ci.keychain") }, ["create-keychain", "--", "ci.keychain"]),
            ({ @Sendable in $0.createKeychain("ci.keychain", password: .securityAgent) }, ["create-keychain", "-P", "--", "ci.keychain"]),
            (
                { @Sendable in $0.createKeychain("ci.keychain", password: .argument("secret")) },
                ["create-keychain", "-p", "secret", "--", "ci.keychain"]
            ),
            ({ @Sendable in $0.setKeychainSettings() }, ["set-keychain-settings"]),
            ({ @Sendable in $0.setKeychainSettings("ci.keychain") }, ["set-keychain-settings", "--", "ci.keychain"]),
            (
                { @Sendable in $0.setKeychainSettings("ci.keychain", lockOnSleep: true, lockAfterTimeout: true, timeout: 3600) },
                ["set-keychain-settings", "-l", "-u", "-t", "3600", "--", "ci.keychain"]
            ),
            ({ @Sendable in $0.setKeychainSettings(timeout: 60) }, ["set-keychain-settings", "-t", "60"]),
            ({ @Sendable in $0.listKeychains() }, ["list-keychains"]),
            ({ @Sendable in $0.listKeychains(domain: .system) }, ["list-keychains", "-d", "system"]),
            ({ @Sendable in $0.setKeychainSearchList(["a", "b"]) }, ["list-keychains", "-s", "a", "b"]),
            ({ @Sendable in $0.setKeychainSearchList(["a"], domain: .user) }, ["list-keychains", "-d", "user", "-s", "a"]),
            ({ @Sendable in $0.setKeychainSearchList([]) }, ["list-keychains", "-s"]),
            ({ @Sendable in $0.importItems("/tmp/cert.p12") }, ["import", "/tmp/cert.p12"]),
            (
                {
                    @Sendable in
                    $0.importItems(
                        "/tmp/cert.p12", keychain: "ci.keychain", type: .aggregate, format: .pkcs12, wrapped: true, nonExtractable: true,
                        passphrase: "p12pass", attributes: ["b": "2", "a": "1"], allowAnyApplication: true,
                        trustedApplications: ["/usr/bin/codesign", "/usr/bin/security"])
                },
                [
                    "import", "/tmp/cert.p12", "-k", "ci.keychain", "-t", "agg", "-f", "pkcs12", "-w", "-x", "-P", "p12pass", "-a", "a",
                    "1",
                    "-a", "b", "2", "-A", "-T", "/usr/bin/codesign", "-T", "/usr/bin/security",
                ]
            ),
            (
                { @Sendable in $0.setKeyPartitionList(partitionIDs: ["apple-tool:", "apple:"]) },
                ["set-key-partition-list", "-S", "apple-tool:,apple:"]
            ),
            (
                {
                    @Sendable in
                    $0.setKeyPartitionList(
                        "ci.keychain", partitionIDs: ["apple:"], password: "pw", matching: [.canSign, .keyType(.privateKey)])
                },
                ["set-key-partition-list", "-S", "apple:", "-k", "pw", "-s", "-t", "private", "--", "ci.keychain"]
            ),
            ({ @Sendable in $0.setKeyPartitionList(partitionIDs: []) }, ["set-key-partition-list"]),
            ({ @Sendable in $0.unlockKeychain() }, ["unlock-keychain"]),
            ({ @Sendable in $0.unlockKeychain("ci.keychain") }, ["unlock-keychain", "--", "ci.keychain"]),
            ({ @Sendable in $0.unlockKeychain("ci.keychain", password: .securityAgent) }, ["unlock-keychain", "-u", "--", "ci.keychain"]),
            (
                { @Sendable in $0.unlockKeychain("ci.keychain", password: .argument("pw")) },
                ["unlock-keychain", "-p", "pw", "--", "ci.keychain"]
            ),
            ({ @Sendable in $0.deleteKeychain("ci.keychain") }, ["delete-keychain", "--", "ci.keychain"]),
        ] as [(SecurityCLIBuilder, [String])]
    )
    func operations(build: SecurityCLIBuilder, expected: [String]) {
        #expect(build(Self.security()).command().arguments == expected)
    }

    @Test("Key match criteria render their flags")
    func keyMatches() {
        let criteria: [SecurityKeyMatch] = [
            .applicationLabel("A"), .creator("abcd"), .description("D"), .comment("C"), .label("L"), .keyType(.symmetric), .canDecrypt,
            .canEncrypt, .canDerive, .canSign, .canUnwrap, .canVerify, .canWrap, SecurityKeyMatch("-z", "x"),
        ]
        #expect(
            criteria.flatMap(\.arguments) == [
                "-a", "A", "-c", "abcd", "-D", "D", "-j", "C", "-l", "L", "-t", "symmetric", "-d", "-e", "-r", "-s", "-u", "-v", "-w", "-z",
                "x",
            ])
    }

    @Test("Closed value sets match security's help and man page")
    func rawValues() {
        #expect(SecurityPreferenceDomain.allCases.map(\.rawValue) == ["user", "system", "common", "dynamic"])
        #expect(SecurityImportType.allCases.map(\.rawValue) == ["pub", "priv", "session", "cert", "agg"])
        #expect(
            SecurityImportFormat.allCases.map(\.rawValue) == [
                "openssl", "openssh1", "openssh2", "bsafe", "raw", "pkcs7", "pkcs8", "pkcs12", "netscape", "pemseq", "x509",
            ])
        #expect(SecurityKeyType.allCases.map(\.rawValue) == ["symmetric", "public", "private"])
    }

    @Test("Prompting forms never carry a password")
    func promptingForms() {
        #expect(Self.security().unlockKeychain("k").command().arguments == ["unlock-keychain", "--", "k"])
        #expect(Self.security().createKeychain("k").command().arguments == ["create-keychain", "--", "k"])
        #expect(Self.security().importItems("c.p12").command().arguments == ["import", "c.p12"])
    }

    @Test("The executable path is honoured")
    func executablePath() {
        let command = SecurityCLI(context: ShellContext(environment: [:]), executablePath: "/usr/bin/security").help().command()
        #expect(command.executableName == "/usr/bin/security")
        #expect(Self.security().help().command().executableName == "security")
        #expect(Self.security().command().arguments.isEmpty)
    }

    @Test("Selecting another operation drops the previous operands and trailing arguments")
    func operationReplacement() {
        #expect(Self.security().deleteKeychain("a").help().command().arguments == ["help"])
        #expect(
            Self.security().unlockKeychain("a", password: .argument("pw")).trailingArguments(["-x"]).listKeychains().command().arguments
                == ["list-keychains"])
    }

    @Test("Custom passes its arguments as given, with no separator")
    func custom() {
        #expect(Self.security().custom(["lock-keychain", "-a"]).command().arguments == ["lock-keychain", "-a"])
        #expect(Self.security().deleteKeychain("a").custom(["find-identity", "-v"]).command().arguments == ["find-identity", "-v"])
        #expect(Self.security().custom([]).command().arguments.isEmpty)
        #expect(
            Self.security().custom(["find-identity"]).trailingArguments(["-p", "codesigning"]).command().arguments == [
                "find-identity", "-p", "codesigning",
            ])
    }

    @Test("Trailing arguments go before the operands and a second call replaces the first")
    func trailingArguments() {
        #expect(
            Self.security().unlockKeychain("ci.keychain").trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "unlock-keychain", "-b", "--", "ci.keychain",
            ])
        #expect(
            Self.security().setKeychainSearchList(["a"], domain: .user).trailingArguments(["-h"]).command().arguments == [
                "list-keychains", "-d", "user", "-h", "-s", "a",
            ])
        #expect(Self.security().importItems("c.p12").trailingArguments(["-x"]).command().arguments == ["import", "c.p12", "-x"])
        #expect(Self.security().deleteKeychain("a").trailingArguments([]).command().arguments == ["delete-keychain", "--", "a"])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            Self.security().deleteKeychain("-odd.keychain").command().arguments == ["delete-keychain", "--", "-odd.keychain"])
        #expect(
            Self.security().createKeychain("My CI.keychain", password: .argument("-pass word")).command().arguments == [
                "create-keychain", "-p", "-pass word", "--", "My CI.keychain",
            ])
    }

    @Test("Value types are equatable and hashable")
    func conformances() {
        #expect(SecurityPasswordSource.argument("a") == .argument("a"))
        #expect(Set([SecurityPasswordSource.terminal, .terminal, .securityAgent]).count == 2)
        #expect(Set([SecurityKeyMatch.canSign, .canSign, .label("x")]).count == 2)
    }
}
