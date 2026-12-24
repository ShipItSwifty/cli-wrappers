import AdbKit
import AltoolKit
import AndroidCLIKit
import ApkSignerKit
import BazelKit
import BundletoolKit
import DeviceCtlKit
import EmulatorKit
import FastlaneKit
import FlutterKit
import Foundation
import GitCLIKit
import GradleKit
import JavaCLIKit
import NotaryToolKit
import ReactNativeKit
import SecurityKit
import SwiftyShell
import Testing
import XCTraceKit
import XcodeBuildKit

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
            // An argument that carries its own value is not the name of the next one.
            { Altool(context: $0).custom(["--name=token", "--password", secret]) },
            { Altool(context: $0).custom(["--show-token", "--password", secret]) },
            { Altool(context: $0).custom(["--show-token", "--password=\(secret)"]) },
            { Flutter(context: $0).build(.apk(androidProjectArgs: ["storePassword": secret])) },
            { Flutter(context: $0).custom(["build", "apk", "--android-project-arg", "storePassword=\(secret)"]) },
            { Fastlane(context: $0).runAction("app_store_connect_api_key", parameters: ["key_content": secret]) },
            { Fastlane(context: $0).runAction("supply", parameters: ["json_key_data": secret]) },
            { Fastlane(context: $0).lane("sync", options: ["git_basic_authorization": secret]) },
            { AndroidCLI(context: $0).inputText(secret, selector: AndroidCLISelector("text=Password")) },
            { Adb(context: $0).inputText(secret) },
            { Adb(context: $0).inputText("\(secret) $x") },
            { Expo(context: $0).custom(["login", "--otp=\(secret)"]) },
            { ReactNative(context: $0).buildAndroid(extraParams: ["--stacktrace", "-PstorePassword=\(secret)"]) },
            { ReactNative(context: $0).buildAndroid(extraParams: ["--project-prop", "key=\(secret)"]) },
            { XCTrace(context: $0).custom(["record", "--env", "API=\(secret)", "--launch", "--", "App"]) },
            { Gradle(context: $0).custom(["--project-prop", "name=\(secret)", "--system-prop=name=\(secret)"]) },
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
            (
                { @Sendable in NotaryTool(context: $0).custom(["submit", "--keychain-profile=ci-password", "--wait"]) },
                "--keychain-profile=ci-password --wait"
            ),
            ({ @Sendable in Fastlane(context: $0).environments(["staging"]).lane("beta") }, "--env staging"),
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

    @Test("A property's value does not hide the task after it")
    func propertyBeforeTask() async throws {
        let text = try await failureText(Gradle(context: failingShell()).custom(["-Pflavor=secret", "assembleRelease"]))
        #expect(text.contains("'-Pflavor=<redacted>' assembleRelease"))
    }

    @Test("Captured output and the reason lose the credentials the argv holds, byte for byte otherwise")
    func capturedOutput() async throws {
        let stdout = Data("API_TOKEN = \(secret)\n".utf8) + Data([0xFF, 0x0A])
        let masked = Data("API_TOKEN = <redacted>\n".utf8) + Data([0xFF, 0x0A])
        let output = ShellOutput(stdoutData: stdout, stderrData: stdout, exitCode: 65)
        let expected = ShellOutput(stdoutData: masked, stderrData: masked, exitCode: 65)
        let cases: [(@Sendable (CommandSnapshot) -> ShellError, @Sendable (CommandSnapshot) -> ShellError)] = [
            ({ .exitFailure(command: $0, output: output) }, { .exitFailure(command: $0, output: expected) }),
            (
                { .timeout(command: $0, duration: .seconds(1), partialOutput: output) },
                { .timeout(command: $0, duration: .seconds(1), partialOutput: expected) }
            ),
            ({ .canceled(command: $0, partialOutput: output) }, { .canceled(command: $0, partialOutput: expected) }),
            (
                { .outputLimitExceeded(command: $0, limit: 9, partialOutput: output) },
                { .outputLimitExceeded(command: $0, limit: 9, partialOutput: expected) }
            ),
            ({ .spawnError(command: $0, reason: "bad \(secret)") }, { .spawnError(command: $0, reason: "bad <redacted>") }),
            ({ .parsingError(command: $0, reason: "bad \(secret)") }, { .parsingError(command: $0, reason: "bad <redacted>") }),
        ]
        let safe = CommandSnapshot(Command("xcodebuild", arguments: ["build", "API_TOKEN=<redacted>"]))
        for (thrown, expected) in cases {
            let executor = MockExecutor { command, _ in throw thrown(CommandSnapshot(command)) }
            let family = XcodeBuild(context: ShellContext(executor: executor, environment: [:]))
                .custom(["build", "API_TOKEN=\(secret)"])
            let error = try await #require(throws: ShellError.self) { try await family.run() }
            #expect(error == expected(safe))
        }
    }

    @Test(
        "A credential inside another argument is removed from the output",
        arguments: [
            { GitCLI(context: $0).clone(url: "https://ci:\(secret)@example.test/app.git", path: "app") },
            { GitCLI(context: $0).clone(url: "https://\(secret)-0123456789@example.test/app.git", path: "app") },
            { Adb(context: $0).amStartActivity(AdbIntent(component: "a/.B", extras: [.string("token", "\(secret) $x")])) },
            { DeviceCtl(context: $0).custom(["--environment-variables", #"{"API_TOKEN":"\#(secret)"}"#]) },
            { ReactNative(context: $0).buildAndroid(extraParams: ["-PstorePassword=\(secret)"]) },
            { Altool(context: $0).custom(["--show-token", "--password=\(secret)"]) },
        ] as [@Sendable (ShellContext) -> any RunnableCommandFamily]
    )
    func nestedCredential(build: @Sendable (ShellContext) -> any RunnableCommandFamily) async throws {
        let echoed = "\(secret) $x \(secret)-0123456789 \(secret)"
        let executor = MockExecutor { _, _ in ShellOutput(stdout: "", stderr: echoed, exitCode: 1) }
        let error = try await #require(throws: ShellError.self) {
            try await build(ShellContext(executor: executor, environment: [:])).run()
        }
        guard case .exitFailure(_, let output) = error else {
            Issue.record("Expected an exit failure, got \(error)")
            return
        }
        #expect(output.stderr.contains("<redacted>"))
    }

    @Test("Text typed on a device is hidden in the output too, and dropped with its operation")
    func typedText() async throws {
        let executor = MockExecutor { _, _ in ShellOutput(stdout: "", stderr: "echo \(secret)", exitCode: 1) }
        let adb = Adb(context: ShellContext(executor: executor, environment: [:])).inputText(secret)
        #expect(!(try await failureText(adb)).contains(secret))
        #expect(try await failureText(adb.custom(["devices"])).contains(secret))
    }

    @Test("Ordinary values, short credentials, and the public default passwords stay in the output")
    func ordinaryOutput() async throws {
        let log = "android/app/build variant=freeRelease 123"
        let executor = MockExecutor { _, _ in ShellOutput(stdout: "", stderr: log, exitCode: 1) }
        let family = Gradle(context: ShellContext(executor: executor, environment: [:]))
            .custom(["-Pvariant=freeRelease", "-PstorePassword=android", "-PkeyPassword=123"])
        let text = try await failureText(family)
        #expect(text.contains(log))
        #expect(text.contains("'-Pvariant=<redacted>' '-PstorePassword=<redacted>' '-PkeyPassword=<redacted>'"))
    }

    @Test("Replacing the configuration keeps credentials hidden")
    func replacedConfiguration() async throws {
        let shell = failingShell()
        let family = AndroidCLI(context: shell).inputText(secret, selector: AndroidCLISelector("id"))
            .updatingConfiguration { _ in ToolConfiguration(context: shell) }
        #expect(!(try await failureText(family)).contains(secret))
    }

    @Test("A masked error keeps an overridden executable")
    func overriddenExecutable() async throws {
        let text = try await failureText(
            KeytoolCLI(context: failingShell()).list(keystorePath: "a.jks", storePassword: .plain(secret)).executable("/opt/keytool"))
        #expect(text.contains("/opt/keytool -list"))
    }
}
