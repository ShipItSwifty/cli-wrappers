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
                { @Sendable in $0.createKeychain("ci.keychain", password: .plain("secret")) },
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
            ({ @Sendable in $0.setKeychainSearchList(["a", "b"]) }, ["list-keychains", "-s", "--", "a", "b"]),
            ({ @Sendable in $0.setKeychainSearchList(["a"], domain: .user) }, ["list-keychains", "-d", "user", "-s", "--", "a"]),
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
                { @Sendable in $0.unlockKeychain("ci.keychain", password: .plain("pw")) },
                ["unlock-keychain", "-p", "pw", "--", "ci.keychain"]
            ),
            ({ @Sendable in $0.deleteKeychain("ci.keychain") }, ["delete-keychain", "--", "ci.keychain"]),
        ] as [(SecurityCLIBuilder, [String])]
    )
    func operations(build: SecurityCLIBuilder, expected: [String]) {
        #expect(build(Self.security()).command().arguments == expected)
    }

    @Test(
        "Keychain management operations emit their full argv",
        arguments: [
            ({ @Sendable in $0.defaultKeychain() }, ["default-keychain"]),
            ({ @Sendable in $0.defaultKeychain(domain: .system) }, ["default-keychain", "-d", "system"]),
            ({ @Sendable in $0.setDefaultKeychain("ci.keychain") }, ["default-keychain", "-s", "--", "ci.keychain"]),
            (
                { @Sendable in $0.setDefaultKeychain("ci.keychain", domain: .user) },
                ["default-keychain", "-d", "user", "-s", "--", "ci.keychain"]
            ),
            ({ @Sendable in $0.setDefaultKeychain(nil) }, ["default-keychain", "-s"]),
            ({ @Sendable in $0.loginKeychain() }, ["login-keychain"]),
            ({ @Sendable in $0.loginKeychain(domain: .common) }, ["login-keychain", "-d", "common"]),
            ({ @Sendable in $0.setLoginKeychain("ci.keychain") }, ["login-keychain", "-s", "--", "ci.keychain"]),
            ({ @Sendable in $0.setLoginKeychain(nil, domain: .dynamic) }, ["login-keychain", "-d", "dynamic", "-s"]),
            ({ @Sendable in $0.lockKeychain() }, ["lock-keychain"]),
            ({ @Sendable in $0.lockKeychain(.keychain("ci.keychain")) }, ["lock-keychain", "--", "ci.keychain"]),
            ({ @Sendable in $0.lockKeychain(.all) }, ["lock-keychain", "-a"]),
            ({ @Sendable in $0.setKeychainPassword() }, ["set-keychain-password"]),
            (
                { @Sendable in $0.setKeychainPassword("ci.keychain", oldPassword: "old", newPassword: "new") },
                ["set-keychain-password", "-o", "old", "-p", "new", "--", "ci.keychain"]
            ),
            ({ @Sendable in $0.setKeychainPassword(newPassword: "new") }, ["set-keychain-password", "-p", "new"]),
            ({ @Sendable in $0.showKeychainInfo() }, ["show-keychain-info"]),
            ({ @Sendable in $0.showKeychainInfo("ci.keychain") }, ["show-keychain-info", "--", "ci.keychain"]),
        ] as [(SecurityCLIBuilder, [String])]
    )
    func keychainOperations(build: SecurityCLIBuilder, expected: [String]) {
        #expect(build(Self.security()).command().arguments == expected)
    }

    @Test(
        "Search operations emit their full argv",
        arguments: [
            ({ @Sendable in $0.findIdentity() }, ["find-identity"]),
            (
                { @Sendable in
                    $0.findIdentity(
                        ["a.keychain", "b.keychain"], policies: [.codesigning, .sslClient], policyString: "x", validOnly: true)
                },
                ["find-identity", "-p", "codesigning", "-p", "ssl-client", "-s", "x", "-v", "--", "a.keychain", "b.keychain"]
            ),
            ({ @Sendable in $0.findCertificate() }, ["find-certificate"]),
            (
                {
                    @Sendable in
                    $0.findCertificate(
                        ["ci.keychain"], name: "Apple Development", emailAddress: "user@example.com", all: true, showEmailAddresses: true,
                        pem: true, hashes: true)
                },
                [
                    "find-certificate", "-a", "-c", "Apple Development", "-e", "user@example.com", "-m", "-p", "-Z", "--", "ci.keychain",
                ]
            ),
            ({ @Sendable in $0.findKey() }, ["find-key"]),
            (
                { @Sendable in $0.findKey(["ci.keychain"], matching: [.canSign, .keyType(.privateKey)]) },
                ["find-key", "-s", "-t", "private", "--", "ci.keychain"]
            ),
            ({ @Sendable in $0.findGenericPassword() }, ["find-generic-password"]),
            (
                {
                    @Sendable in
                    $0.findGenericPassword(
                        ["ci.keychain"],
                        matching: [
                            .account("ci"), .service("api.example.test"), .creator("abcd"), .itemType("efgh"), .kind("k"), .value("v"),
                            .comment("c"), .label("l"),
                        ], showPassword: .passwordOnly)
                },
                [
                    "find-generic-password", "-a", "ci", "-s", "api.example.test", "-c", "abcd", "-C", "efgh", "-D", "k", "-G", "v", "-j",
                    "c", "-l", "l", "-w", "--", "ci.keychain",
                ]
            ),
            (
                { @Sendable in $0.findGenericPassword(matching: [.service("svc")], showPassword: .withAttributes) },
                ["find-generic-password", "-s", "svc", "-g"]
            ),
            ({ @Sendable in $0.findInternetPassword() }, ["find-internet-password"]),
            (
                {
                    @Sendable in
                    $0.findInternetPassword(
                        ["ci.keychain"],
                        matching: [
                            .account("ci"), .server("api.example.test"), .creator("abcd"), .itemType("efgh"), .securityDomain("d"),
                            .kind("k"), .comment("c"), .label("l"), .path("/v1"), .port(443), .networkProtocol("htps"),
                            .authenticationType("dflt"),
                        ], showPassword: .withAttributes)
                },
                [
                    "find-internet-password", "-a", "ci", "-s", "api.example.test", "-c", "abcd", "-C", "efgh", "-d", "d", "-D", "k", "-j",
                    "c", "-l", "l", "-p", "/v1", "-P", "443", "-r", "htps", "-t", "dflt", "-g", "--", "ci.keychain",
                ]
            ),
        ] as [(SecurityCLIBuilder, [String])]
    )
    func searchOperations(build: SecurityCLIBuilder, expected: [String]) {
        #expect(build(Self.security()).command().arguments == expected)
    }

    @Test(
        "Certificate and trust operations emit their full argv",
        arguments: [
            ({ @Sendable in $0.addCertificates(["a.cer", "b.cer"]) }, ["add-certificates", "--", "a.cer", "b.cer"]),
            (
                { @Sendable in $0.addCertificates(["a.cer"], keychain: "ci.keychain") },
                ["add-certificates", "-k", "ci.keychain", "--", "a.cer"]
            ),
            ({ @Sendable in $0.addCertificates([]) }, ["add-certificates", "--"]),
            ({ @Sendable in $0.deleteCertificate(.name("Example")) }, ["delete-certificate", "-c", "Example"]),
            (
                { @Sendable in $0.deleteCertificate(.hash("ABC123"), keychains: ["ci.keychain"], deleteTrustSettings: true) },
                ["delete-certificate", "-Z", "ABC123", "-t", "--", "ci.keychain"]
            ),
            ({ @Sendable in $0.deleteIdentity(.name("Example")) }, ["delete-identity", "-c", "Example"]),
            (
                { @Sendable in $0.deleteIdentity(.hash("ABC123"), keychains: ["a", "b"], deleteTrustSettings: true) },
                ["delete-identity", "-Z", "ABC123", "-t", "--", "a", "b"]
            ),
            ({ @Sendable in $0.exportItems() }, ["export"]),
            (
                {
                    @Sendable in
                    $0.exportItems(
                        keychain: "ci.keychain", type: .identities, format: .pkcs12, wrapped: true, pem: true, passphrase: "pw",
                        output: "/tmp/out.p12")
                },
                ["export", "-k", "ci.keychain", "-t", "identities", "-f", "pkcs12", "-w", "-p", "-P", "pw", "-o", "/tmp/out.p12"]
            ),
            ({ @Sendable in $0.decodeCMS() }, ["cms", "-D"]),
            (
                {
                    @Sendable in
                    $0.decodeCMS(
                        "profile.mobileprovision", output: "/tmp/profile.plist", detachedContent: "c.bin", suppressContent: true,
                        headerLevel: 0, keychain: "ci.keychain")
                },
                [
                    "cms", "-D", "-i", "profile.mobileprovision", "-o", "/tmp/profile.plist", "-c", "c.bin", "-n", "-h", "0", "-k",
                    "ci.keychain",
                ]
            ),
            ({ @Sendable in $0.verifyCert() }, ["verify-cert"]),
            ({ @Sendable in $0.verifyCert(url: "https://api.example.test") }, ["verify-cert", "--", "https://api.example.test"]),
            (
                { @Sendable in $0.verifyCert([.certificate("leaf.cer"), .certificate("ca.cer"), .policy(.codeSign), .localOnly]) },
                ["verify-cert", "-c", "leaf.cer", "-c", "ca.cer", "-p", "codeSign", "-L"]
            ),
            ({ @Sendable in $0.addTrustedCert("ca.cer") }, ["add-trusted-cert", "--", "ca.cer"]),
            (
                {
                    @Sendable in
                    $0.addTrustedCert(
                        "ca.cer", admin: true,
                        options: [
                            .resultType(.trustRoot), .policy(.codeSign), .policy(.ssl), .keychain("/Library/Keychains/System.keychain"),
                        ])
                },
                [
                    "add-trusted-cert", "-d", "-r", "trustRoot", "-p", "codeSign", "-p", "ssl", "-k", "/Library/Keychains/System.keychain",
                    "--", "ca.cer",
                ]
            ),
            (
                { @Sendable in $0.addTrustedCert(options: [.settingsFileOut("/tmp/trust.plist")]) },
                ["add-trusted-cert", "-o", "/tmp/trust.plist"]
            ),
            ({ @Sendable in $0.removeTrustedCert("ca.cer") }, ["remove-trusted-cert", "--", "ca.cer"]),
            ({ @Sendable in $0.removeTrustedCert("ca.cer", admin: true) }, ["remove-trusted-cert", "-d", "--", "ca.cer"]),
            ({ @Sendable in $0.dumpTrustSettings() }, ["dump-trust-settings"]),
            ({ @Sendable in $0.dumpTrustSettings(domain: .admin) }, ["dump-trust-settings", "-d"]),
            ({ @Sendable in $0.dumpTrustSettings(domain: .system) }, ["dump-trust-settings", "-s"]),
            ({ @Sendable in $0.error([-25300, 0]) }, ["error", "-25300", "0"]),
            ({ @Sendable in $0.error([]) }, ["error"]),
        ] as [(SecurityCLIBuilder, [String])]
    )
    func certificateOperations(build: SecurityCLIBuilder, expected: [String]) {
        #expect(build(Self.security()).command().arguments == expected)
    }

    @Test("Verify-cert options render their flags")
    func verifyCertOptions() {
        let options: [SecurityVerifyCertOption] = [
            .certificate("c"), .root("r"), .policy(.ssl), .client, .date("2026-01-02-03:04:05"), .keychain("k"), .name("api.example.test"),
            .noKeychainSearchList, .localOnly, .leafIsCA, .quiet, .revocationCheck(.ocsp), .revocationCheck(.require), .pemChain, .text,
            .verbose, SecurityVerifyCertOption("-z", "x"),
        ]
        #expect(
            options.flatMap(\.arguments) == [
                "-c", "c", "-r", "r", "-p", "ssl", "-C", "-d", "2026-01-02-03:04:05", "-k", "k", "-n", "api.example.test", "-N", "-L", "-l",
                "-q", "-R", "ocsp", "-R", "require", "-P", "-t", "-v", "-z", "x",
            ])
    }

    @Test("Trust settings options render their flags")
    func trustSettingsOptions() {
        let options: [SecurityTrustSettingsOption] = [
            .resultType(.deny), .policy(SecurityTrustPolicy("1.2.840.113635.100.1.3")), .application("/Applications/Example.app"),
            .policyString("api.example.test"), .allowedError(.certExpired), .allowedError(.hostnameMismatch),
            .allowedError(.code(-2_147_409_654)),
            .keyUsage(-1), .keychain("k"), .settingsFileIn("in.plist"), .settingsFileOut("out.plist"), SecurityTrustSettingsOption("-z"),
        ]
        #expect(
            options.flatMap(\.arguments) == [
                "-r", "deny", "-p", "1.2.840.113635.100.1.3", "-a", "/Applications/Example.app", "-s", "api.example.test", "-e",
                "certExpired",
                "-e", "hostnameMismatch", "-e", "-2147409654", "-u", "-1", "-k", "k", "-i", "in.plist", "-o", "out.plist", "-z",
            ])
    }

    @Test("Password match criteria accept unmodelled flags")
    func passwordMatchEscapes() {
        #expect(SecurityGenericPasswordMatch("-z", "x").arguments == ["-z", "x"])
        #expect(SecurityInternetPasswordMatch("-z").arguments == ["-z"])
    }

    @Test("Global options persist across operations, precede the command, and are idempotent")
    func globalOptions() {
        let security = Self.security().quiet().verbose().quiet()
        #expect(security.listKeychains().command().arguments == ["-q", "-v", "list-keychains"])
        #expect(security.deleteKeychain("a").help().command().arguments == ["-q", "-v", "help"])
        #expect(security.custom(["find-identity"]).command().arguments == ["-q", "-v", "find-identity"])
        #expect(security.quiet(false).verbose(false).help().command().arguments == ["help"])
        #expect(Self.security().help().verbose().command().arguments == ["-v", "help"])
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
        #expect(
            SecurityIdentityPolicy.allCases.map(\.rawValue) == [
                "basic", "ssl-client", "ssl-server", "smime", "eap", "ipsec", "ichat", "codesigning", "sys-default", "sys-kerberos-kdc",
                "macappstore", "appleID",
            ])
        #expect(SecurityExportType.allCases.map(\.rawValue) == ["certs", "allKeys", "pubKeys", "privKeys", "identities", "all"])
        #expect(
            SecurityExportFormat.allCases.map(\.rawValue) == [
                "openssl", "openssh1", "openssh2", "bsafe", "pkcs7", "pkcs8", "pkcs12", "pemseq", "x509",
            ])
        #expect(SecurityTrustResult.allCases.map(\.rawValue) == ["trustRoot", "trustAsRoot", "deny", "unspecified"])
        #expect(SecurityRevocationCheck.allCases.map(\.rawValue) == ["ocsp", "require", "offline"])
        #expect(SecurityPasswordDisplay.allCases.flatMap(\.arguments) == ["-g", "-w"])
        #expect(SecurityTrustSettingsDomain.allCases.flatMap(\.arguments) == ["-d", "-s"])
        let policies: [SecurityTrustPolicy] = [
            .basic, .ssl, .smime, .codeSign, .ipSec, .iChat, .swUpdate, .pkgSign, .pkinitClient, .pkinitServer, .eap, .macAppStore,
            .appleID,
            .timestamping,
        ]
        #expect(
            policies.map(\.rawValue) == [
                "basic", "ssl", "smime", "codeSign", "IPSec", "iChat", "swUpdate", "pkgSign", "pkinitClient", "pkinitServer", "eap",
                "macappstore", "appleID", "timestamping",
            ])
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
            Self.security().unlockKeychain("a", password: .plain("pw")).trailingArguments(["-x"]).listKeychains().command().arguments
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
                "list-keychains", "-d", "user", "-s", "-h", "--", "a",
            ])
        #expect(Self.security().importItems("c.p12").trailingArguments(["-x"]).command().arguments == ["import", "c.p12", "-x"])
        #expect(Self.security().deleteKeychain("a").trailingArguments([]).command().arguments == ["delete-keychain", "--", "a"])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            Self.security().deleteKeychain("-odd.keychain").command().arguments == ["delete-keychain", "--", "-odd.keychain"])
        #expect(
            Self.security().createKeychain("My CI.keychain", password: .plain("-pass word")).command().arguments == [
                "create-keychain", "-p", "-pass word", "--", "My CI.keychain",
            ])
        #expect(
            Self.security().findIdentity(["-odd.keychain", "My CI.keychain"]).command().arguments == [
                "find-identity", "--", "-odd.keychain", "My CI.keychain",
            ])
        #expect(Self.security().removeTrustedCert("-ca.cer").command().arguments == ["remove-trusted-cert", "--", "-ca.cer"])
        #expect(Self.security().lockKeychain(.keychain("-odd")).command().arguments == ["lock-keychain", "--", "-odd"])
        #expect(
            Self.security().setKeychainSearchList(["-odd.keychain", "My CI.keychain"]).command().arguments == [
                "list-keychains", "-s", "--", "-odd.keychain", "My CI.keychain",
            ])
        #expect(
            Self.security().decodeCMS("My Profile.mobileprovision").command().arguments == [
                "cms", "-D", "-i", "My Profile.mobileprovision",
            ])
    }

    @Test("New operations drop the previous operands and keep trailing arguments before them")
    func newOperationReplacement() {
        #expect(
            Self.security().findIdentity(["a"]).trailingArguments(["-x"]).showKeychainInfo().command().arguments == ["show-keychain-info"])
        #expect(
            Self.security().findCertificate(["a"]).trailingArguments(["-x"]).trailingArguments(["-y"]).command().arguments == [
                "find-certificate", "-y", "--", "a",
            ])
        #expect(Self.security().verifyCert(url: "https://api.example.test").error([1]).command().arguments == ["error", "1"])
    }

    @Test("Value types are equatable and hashable")
    func conformances() {
        #expect(SecurityPasswordSource.plain("a") == .plain("a"))
        #expect(Set([SecurityPasswordSource.terminal, .terminal, .securityAgent]).count == 2)
        #expect(Set([SecurityKeyMatch.canSign, .canSign, .label("x")]).count == 2)
        #expect(Set([SecurityLockTarget.all, .all, .keychain("a"), .defaultKeychain]).count == 3)
        #expect(Set([SecurityCertificateSelector.name("a"), .name("a"), .hash("a")]).count == 2)
        #expect(Set([SecurityTrustPolicy.ssl, SecurityTrustPolicy("ssl"), .basic]).count == 2)
        #expect(Set([SecurityAllowedTrustError.code(1), SecurityAllowedTrustError("1"), .certExpired]).count == 2)
        #expect(Set([SecurityVerifyCertOption.quiet, .quiet, .verbose]).count == 2)
    }
}
