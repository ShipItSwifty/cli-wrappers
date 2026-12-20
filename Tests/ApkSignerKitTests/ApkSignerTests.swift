import SwiftyShell
import Testing

@testable import ApkSignerKit

@Suite("ApkSigner")
struct ApkSignerTests {
    private static func signer() -> ApkSigner {
        ApkSigner(context: ShellContext(environment: [:]), executablePath: "apksigner")
    }

    private static let keystore = ApkSignerKey.keystore(path: "release.jks")

    // MARK: - Executable

    @Test("A build-tools version resolves build-tools/<version>/apksigner under the SDK root, else PATH")
    func executableResolution() {
        let exists: (String) -> Bool = { $0 == "/sdk/build-tools/37.0.0/apksigner" }
        #expect(
            ApkSigner.resolveExecutable(buildToolsVersion: "37.0.0", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/sdk/build-tools/37.0.0/apksigner")
        #expect(
            ApkSigner.resolveExecutable(buildToolsVersion: "37.0.0", environment: ["ANDROID_SDK_ROOT": "/sdk"], fileExists: exists)
                == "/sdk/build-tools/37.0.0/apksigner")
        #expect(
            ApkSigner.resolveExecutable(buildToolsVersion: "36.1.0", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "apksigner")
        #expect(ApkSigner.resolveExecutable(buildToolsVersion: "37.0.0", environment: [:], fileExists: exists) == "apksigner")
    }

    @Test("Without a build-tools version the bare name is left to PATH")
    func noVersion() {
        let exists: (String) -> Bool = { _ in true }
        #expect(
            ApkSigner.resolveExecutable(buildToolsVersion: nil, environment: ["ANDROID_HOME": "/sdk"], fileExists: exists) == "apksigner")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        let exists: (String) -> Bool = { _ in true }
        #expect(
            ApkSigner.resolveExecutable(
                "/opt/apksigner", buildToolsVersion: "37.0.0", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/opt/apksigner")
        let context = ShellContext(environment: ["ANDROID_HOME": "/sdk"])
        #expect(
            ApkSigner(context: context, executablePath: "/opt/apksigner", buildToolsVersion: "37.0.0").version().command().executableName
                == "/opt/apksigner")
        #expect(Self.signer().version().command().executableName == "apksigner")
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.sign("app.apk", signer: Self.keystore) }, ["sign", "--ks", "release.jks", "app.apk"]),
            (
                { @Sendable in
                    $0.sign(
                        "app.apk", signer: Self.keystore, out: "signed.apk",
                        options: [.v1SigningEnabled(false), .v4SigningEnabled(true), .minSDKVersion(24), .alignFileSize])
                },
                [
                    "sign", "--ks", "release.jks", "--out", "signed.apk", "--v1-signing-enabled", "false", "--v4-signing-enabled", "true",
                    "--min-sdk-version", "24", "--align-file-size", "app.apk",
                ]
            ),
            ({ @Sendable in $0.verify("app.apk") }, ["verify", "app.apk"]),
            (
                { @Sendable in $0.verify("app.apk", printCerts: .text, minSDKVersion: 21, maxSDKVersion: 35, warningsAsErrors: true) },
                ["verify", "--print-certs", "--min-sdk-version", "21", "--max-sdk-version", "35", "-Werr", "app.apk"]
            ),
            ({ @Sendable in $0.verify("app.apk", printCerts: .pem) }, ["verify", "--print-certs-pem", "app.apk"]),
            ({ @Sendable in $0.version() }, ["version"]),
        ] as [(@Sendable (ApkSigner) -> ApkSigner, [String])]
    )
    func operations(build: @Sendable (ApkSigner) -> ApkSigner, expected: [String]) {
        let command = build(Self.signer()).command()
        #expect(command.executableName == "apksigner")
        #expect(command.arguments == expected)
    }

    @Test("With no operation selected the command has no arguments")
    func noOperation() {
        #expect(Self.signer().verbose().command().arguments.isEmpty)
    }

    @Test(
        "Signers render their key and certificate flags",
        arguments: [
            (ApkSignerKey.keystore(path: "release.jks"), ["--ks", "release.jks"]),
            (
                ApkSignerKey.keystore(
                    path: "/keys/Example Keys/release.jks", keyAlias: "upload", keystorePassword: .environment("KS_PASS"),
                    keyPassword: .file("/secure/key-pass.txt"), type: "PKCS12"),
                [
                    "--ks", "/keys/Example Keys/release.jks", "--ks-key-alias", "upload", "--ks-pass", "env:KS_PASS", "--key-pass",
                    "file:/secure/key-pass.txt", "--ks-type", "PKCS12",
                ]
            ),
            (
                ApkSignerKey.keyAndCertificate(key: "release.pk8", cert: "release.x509.pem"),
                ["--key", "release.pk8", "--cert", "release.x509.pem"]
            ),
            (
                ApkSignerKey.keyAndCertificate(key: "release.pk8", cert: "release.x509.pem", keyPassword: .stdin),
                ["--key", "release.pk8", "--cert", "release.x509.pem", "--key-pass", "stdin"]
            ),
        ]
    )
    func signerArguments(key: ApkSignerKey, expected: [String]) {
        #expect(key.arguments == expected)
        #expect(Self.signer().sign("app.apk", signer: key).command().arguments == ["sign"] + expected + ["app.apk"])
    }

    @Test(
        "Each password form renders apksigner's prefix",
        arguments: [
            (ApkSignerPassword.environment("KS_PASS"), "env:KS_PASS"),
            (ApkSignerPassword.file("/secure/pass.txt"), "file:/secure/pass.txt"),
            (ApkSignerPassword.stdin, "stdin"),
            (ApkSignerPassword.plain("example password"), "pass:example password"),
        ]
    )
    func passwords(password: ApkSignerPassword, expected: String) {
        #expect(password.argumentValue == expected)
    }

    @Test(
        "Sign options render their flag and value",
        arguments: [
            (ApkSignerSignOption.v1SigningEnabled(true), ["--v1-signing-enabled", "true"]),
            (.v2SigningEnabled(false), ["--v2-signing-enabled", "false"]),
            (.v3SigningEnabled(true), ["--v3-signing-enabled", "true"]),
            (.v4SigningEnabled(false), ["--v4-signing-enabled", "false"]),
            (.minSDKVersion(21), ["--min-sdk-version", "21"]),
            (.maxSDKVersion(35), ["--max-sdk-version", "35"]),
            (.rotationMinSDKVersion(33), ["--rotation-min-sdk-version", "33"]),
            (.rotationTargetsDevRelease, ["--rotation-targets-dev-release"]),
            (.alignFileSize, ["--align-file-size"]),
            (.alignmentPreserved(true), ["--alignment-preserved", "true"]),
            (.libPageAlignment(16384), ["--lib-page-alignment", "16384"]),
            (.lineage("lineage.bin"), ["--lineage", "lineage.bin"]),
            (.debuggableAPKPermitted(false), ["--debuggable-apk-permitted", "false"]),
            (.verityEnabled(true), ["--verity-enabled", "true"]),
            (.forceStampOverwrite(true), ["--force-stamp-overwrite", "true"]),
            (.deterministicDSASigning(true), ["--deterministic-dsa-signing", "true"]),
            (.appendSignature, ["--append-signature"]),
            (ApkSignerSignOption("--pass-encoding", "utf-8"), ["--pass-encoding", "utf-8"]),
        ]
    )
    func signOptions(option: ApkSignerSignOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test("A path with spaces stays one argument and a leading-dash path follows --")
    func pathValues() {
        #expect(Self.signer().verify("/tmp/Example App/app.apk").command().arguments == ["verify", "/tmp/Example App/app.apk"])
        #expect(Self.signer().verify("-app.apk").command().arguments == ["verify", "--", "-app.apk"])
        #expect(
            Self.signer().verbose().verify("-app.apk", warningsAsErrors: true).trailingArguments(["--in", "x"]).command().arguments == [
                "verify", "-v", "-Werr", "--in", "x", "--", "-app.apk",
            ])
        #expect(
            Self.signer().sign("-app.apk", signer: Self.keystore).command().arguments == [
                "sign", "--ks", "release.jks", "--", "-app.apk",
            ])
    }

    @Test("Selecting another operation drops the previous one, its APK, and its trailing arguments")
    func operationsReplace() {
        #expect(
            Self.signer().sign("a.apk", signer: Self.keystore, out: "b.apk").verify("c.apk").command().arguments == ["verify", "c.apk"])
        #expect(Self.signer().verify("a.apk").trailingArguments(["--in", "x"]).version().command().arguments == ["version"])
    }

    // MARK: - Options

    @Test("verbose renders after sign or verify and persists in either call order")
    func verbose() {
        #expect(Self.signer().verbose().verify("app.apk").command().arguments == ["verify", "-v", "app.apk"])
        #expect(
            Self.signer().sign("app.apk", signer: Self.keystore).verbose().command().arguments == [
                "sign", "-v", "--ks", "release.jks", "app.apk",
            ])
        #expect(Self.signer().verbose().version().verify("app.apk").command().arguments == ["verify", "-v", "app.apk"])
    }

    @Test("verbose does not reach version or custom")
    func verboseScope() {
        #expect(Self.signer().verbose().version().command().arguments == ["version"])
        #expect(Self.signer().verbose().custom(["rotate", "--out", "l.bin"]).command().arguments == ["rotate", "--out", "l.bin"])
    }

    @Test("verbose is idempotent and can be turned off")
    func verboseTwice() {
        #expect(Self.signer().verbose().verbose().verify("app.apk").command().arguments == ["verify", "-v", "app.apk"])
        #expect(Self.signer().verbose().verbose(false).verify("app.apk").command().arguments == ["verify", "app.apk"])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation")
    func custom() {
        let rotate = ["rotate", "--out", "lineage.bin", "--old-signer", "--ks", "old.jks", "--new-signer", "--ks", "new.jks"]
        #expect(Self.signer().custom(rotate).command().arguments == rotate)
        #expect(Self.signer().verify("app.apk").custom([]).command().arguments.isEmpty)
        #expect(Self.signer().custom(["lineage"]).trailingArguments(["--print-certs"]).command().arguments == ["lineage", "--print-certs"])
    }

    @Test("trailingArguments go before the APK and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.signer().sign("app.apk", signer: Self.keystore).trailingArguments(["--next-signer", "--ks", "second.jks"]).command()
                .arguments == ["sign", "--ks", "release.jks", "--next-signer", "--ks", "second.jks", "app.apk"])
        #expect(
            Self.signer().verify("app.apk").trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "verify", "-b", "app.apk",
            ])
        #expect(Self.signer().verify("app.apk").trailingArguments([]).command().arguments == ["verify", "app.apk"])
        #expect(Self.signer().version().trailingArguments(["--x"]).command().arguments == ["version", "--x"])
    }

    @Test("An empty options list adds nothing")
    func emptyOptions() {
        #expect(
            Self.signer().sign("app.apk", signer: Self.keystore, options: []).command().arguments == [
                "sign", "--ks", "release.jks", "app.apk",
            ])
    }
}
