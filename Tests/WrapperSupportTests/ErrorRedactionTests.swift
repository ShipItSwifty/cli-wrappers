import AdbKit
import AltoolKit
import ApkSignerKit
import BazelKit
import BundletoolKit
import DeviceCtlKit
import EmulatorKit
import FastlaneKit
import FlutterKit
import GitCLIKit
import GradleKit
import JavaCLIKit
import NotaryToolKit
import ReactNativeKit
import SecurityKit
import SwiftyShell
import Testing

/// A made-up value that must never appear in an error.
private let secret = "hunter2-EXAMPLE"

/// Fails every command with an error that carries the real argv, as the subprocess executor does.
private func failingExecutor() -> MockExecutor {
    MockExecutor { _, _ in ShellOutput(stdout: "", stderr: "failed", exitCode: 1) }
}

private func failingShell() -> ShellContext {
    ShellContext(executor: failingExecutor(), environment: [:])
}

/// The error text of a failing run.
private func failureText(_ family: any RunnableCommandFamily) async throws -> String {
    let error = try await #require(throws: ShellError.self) { try await family.run() }
    return "\(error)\n\(error.debugDescription)"
}

@Suite("Credentials in errors")
struct ErrorRedactionTests {
    @Test(
        "A credential never reaches the text of a failed run",
        arguments: [
            { SecurityCLI(context: $0).createKeychain("build.keychain", password: .plain(secret)) },
            { SecurityCLI(context: $0).unlockKeychain("build.keychain", password: .plain(secret)) },
            { SecurityCLI(context: $0).importItems("cert.p12", keychain: "build.keychain", passphrase: secret) },
            { SecurityCLI(context: $0).setKeyPartitionList("build.keychain", partitionIDs: ["apple-tool:"], password: secret) },
            { SecurityCLI(context: $0).setKeychainPassword("build.keychain", oldPassword: secret, newPassword: secret) },
            { SecurityCLI(context: $0).custom(["add-generic-password", "-a", "ci", "-w", secret]) },
            { KeytoolCLI(context: $0).list(keystorePath: "a.jks", storePassword: .plain(secret)) },
            {
                KeytoolCLI(context: $0).generateKeyPair(
                    keystorePath: "a.jks", alias: "a", storePassword: .plain(secret), keyPassword: .plain(secret))
            },
            { Altool(context: $0).authentication(.password(username: "u", password: .plain(secret))).uploadPackage("a.ipa") },
            { Altool(context: $0).generateJWT(apiKey: "KEY", apiIssuer: "ISSUER", privateKey: .authString(secret)) },
            { Altool(context: $0).storePasswordInKeychainItem("item", username: "u", password: secret) },
            {
                NotaryTool(context: $0).credentials(.source(.appleID("a@example.test", teamID: "T", password: secret)))
                    .custom(["history"])
            },
            { Gradle(context: $0).property(GradleProperty(key: "signingKey", value: secret)).task(.assembleDebug) },
            { Gradle(context: $0).custom(["-Dsigning.key=\(secret)", "-P", "name=\(secret)"]) },
            { Fastlane(context: $0).runAction("match", parameters: ["password": secret]) },
            { Fastlane(context: $0, executablePath: "bundle").custom(["exec", "fastlane", "beta", "api_token:\(secret)"]) },
            { GitCLI(context: $0).clone(url: "https://ci:\(secret)@example.test/app.git", path: "app") },
            { Adb(context: $0).custom(["pair", "192.0.2.1:5555", secret]) },
            { Adb(context: $0).amStartActivity(AdbIntent(component: "a/.B", extras: [.string("mode", secret)])) },
            { Bazel(context: $0).build(["//a"]).option(.remoteHeader("authorization", secret)) },
            { Bazel(context: $0).build(["//a"]).option(.actionEnv("API_TOKEN", secret)) },
            { Flutter(context: $0).custom(["build", "apk", "--dart-define=API=\(secret)"]) },
            { Flutter(context: $0).custom(["build", "apk", "--dart-define", "API=\(secret)"]) },
            { Emulator(context: $0).start(avd: "A").option(.httpProxy("user:\(secret)@proxy.example.test:80")) },
            { Expo(context: $0).custom(["login", "--password=\(secret)"]) },
            { DeviceCtl(context: $0).custom(["device", "process", "launch", "--environment-variables", #"{"K":"\#(secret)"}"#]) },
            { DeviceCtl(context: $0).custom(["device", "process", "launch", #"--environment-variables={"K":"\#(secret)"}"#]) },
        ] as [@Sendable (ShellContext) -> any RunnableCommandFamily]
    )
    func masked(build: @Sendable (ShellContext) -> any RunnableCommandFamily) async throws {
        let executor = failingExecutor()
        let family = build(ShellContext(executor: executor, environment: [:]))
        let text = try await failureText(family)
        #expect(!text.contains(secret))
        #expect(text.contains("<redacted>"))
        // The process still gets the real argv.
        let received = try #require(executor.recordedCommands.first).arguments
        #expect(received == family.command().arguments)
        #expect(received.contains { $0.contains(secret) })
    }

    @Test(
        "Names, references to a credential, and ordinary values stay readable",
        arguments: [
            (
                { @Sendable in KeytoolCLI(context: $0).list(keystorePath: "a.jks", storePassword: .environmentVariable("STORE_PASSWORD")) },
                "keytool -list -keystore a.jks -storepass:env STORE_PASSWORD"
            ),
            (
                { @Sendable in
                    Altool(context: $0).authentication(.password(username: "u", password: .environment("VAR"))).uploadPackage("a.ipa")
                },
                "xcrun altool --upload-package a.ipa --username u --password @env:VAR"
            ),
            (
                { @Sendable in Altool(context: $0).authentication(.apiKey("KEY1234567", apiIssuer: "issuer")).uploadPackage("a.ipa") },
                "xcrun altool --upload-package a.ipa --api-key KEY1234567 --api-issuer issuer"
            ),
            ({ @Sendable in Gradle(context: $0).property(GradleProperty(key: "minify", value: "true")) }, "-Pminify=true"),
            (
                { @Sendable in SecurityCLI(context: $0).findCertificate(["build.keychain"], pem: true) },
                "find-certificate -p -- build.keychain"
            ),
            ({ @Sendable in GitCLI(context: $0).push(remote: "origin", branch: "main") }, "git push origin main"),
            ({ @Sendable in Emulator(context: $0).start(avd: "A").option(.grpcUseToken).option(.netfast) }, "-grpc-use-token -netfast"),
            (
                { @Sendable in Adb(context: $0).custom(["shell", "am", "instrument", "-e", "class", "com.example.FooTest"]) },
                "-e class com.example.FooTest"
            ),
        ] as [(@Sendable (ShellContext) -> any RunnableCommandFamily, String)]
    )
    func readable(build: @Sendable (ShellContext) -> any RunnableCommandFamily, expected: String) async throws {
        let text = try await failureText(build(failingShell()))
        #expect(text.contains(expected))
        #expect(!text.contains("<redacted>"))
    }

    @Test("A password source keeps its files and variables and hides the password")
    func passwordSources() async throws {
        let signer = try await failureText(
            ApkSigner(context: failingShell()).custom(["sign", "--ks-pass", "pass:\(secret)", "--key-pass", "env:KEY"]))
        #expect(signer.contains("--ks-pass 'pass:<redacted>' --key-pass env:KEY"))
        let bundle = try await failureText(
            Bundletool(context: failingShell()).custom(["build-apks", "--ks-pass=pass:\(secret)", "--key-pass=file:key.txt"]))
        #expect(bundle.contains("'--ks-pass=pass:<redacted>' --key-pass=file:key.txt"))
    }

    @Test("A URL keeps its host, path, and parameter names")
    func urls() async throws {
        let text = try await failureText(
            GitCLI(context: failingShell()).custom(["fetch", "https://ci:\(secret)@example.test/a.git?sig=\(secret)&raw=true#\(secret)"]))
        #expect(text.contains("https://<redacted>@example.test/a.git?sig=<redacted>&raw=true#<redacted>"))
    }

    @Test("The error keeps its case, executable, argument boundaries, and output")
    func snapshot() async throws {
        let error = try await #require(throws: ShellError.self) {
            try await KeytoolCLI(context: failingShell()).list(keystorePath: "my store.jks", storePassword: .plain(secret)).run()
        }
        guard case .exitFailure(let command, let output) = error else {
            Issue.record("Expected an exit failure, got \(error)")
            return
        }
        #expect(command.executableName == "keytool")
        #expect(command.arguments == ["-list", "-keystore", "my store.jks", "-storepass", "<redacted>"])
        #expect(output.stderr == "failed")
    }

    @Test("Errors from spawning are masked too")
    func spawn() async throws {
        let executor = MockExecutor { command, _ in throw ShellError.spawnError(command: CommandSnapshot(command), reason: "x") }
        let family = KeytoolCLI(context: ShellContext(executor: executor, environment: [:]))
            .list(keystorePath: "a.jks", storePassword: .plain(secret))
        let error = try await #require(throws: ShellError.self) { try await family.spawn() }
        #expect(!"\(error)".contains(secret))
        #expect("\(error)".contains("<redacted>"))
    }
}
