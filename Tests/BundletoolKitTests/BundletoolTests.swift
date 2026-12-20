import SwiftyShell
import Testing

@testable import BundletoolKit

@Suite("Bundletool")
struct BundletoolTests {
    private static func bundletool() -> Bundletool {
        Bundletool(context: ShellContext(environment: [:]), executablePath: "bundletool")
    }

    // MARK: - Executable

    @Test("The jar comes from the context environment, resolved once at init")
    func jarFromContextEnvironment() {
        let context = ShellContext(environment: ["BUNDLETOOL_JAR": "/opt/bundletool.jar"])
        let command = Bundletool(context: context).validate(bundle: "a.aab").command()
        #expect(command.executableName == "java")
        #expect(command.arguments == ["-jar", "/opt/bundletool.jar", "validate", "--bundle=a.aab"])
    }

    @Test("An explicit jar beats the environment and runs through javaPath")
    func explicitJarWins() {
        let context = ShellContext(environment: ["BUNDLETOOL_JAR": "/env.jar"])
        let command = Bundletool(context: context, jarPath: "/explicit.jar", javaPath: "/jdk/bin/java").version().command()
        #expect(command.executableName == "/jdk/bin/java")
        #expect(command.arguments == ["-jar", "/explicit.jar", "version"])
    }

    @Test("Without a jar the native executable runs; an empty BUNDLETOOL_JAR is ignored")
    func nativeExecutable() {
        #expect(Self.bundletool().version().command().executableName == "bundletool")
        #expect(
            Bundletool(context: ShellContext(environment: [:]), executablePath: "/opt/bundletool").version().command()
                .executableName == "/opt/bundletool")
        let empty = ShellContext(environment: ["BUNDLETOOL_JAR": ""])
        #expect(Bundletool(context: empty).version().command().executableName == "bundletool")
        #expect(Bundletool(context: empty).version().command().arguments == ["version"])
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            (
                { @Sendable in $0.buildApks(bundle: "app.aab", output: "app.apks") },
                ["build-apks", "--bundle=app.aab", "--output=app.apks"]
            ),
            (
                { @Sendable in
                    $0.buildApks(
                        bundle: "my app.aab", output: "app.apks", mode: .universal,
                        signing: BundletoolSigning(
                            keystorePath: "release.jks", keyAlias: "upload", keystorePassword: .file("/secrets/ks"),
                            keyPassword: .file("/secrets/key")),
                        overwrite: true, localTesting: true)
                },
                [
                    "build-apks", "--bundle=my app.aab", "--output=app.apks", "--mode=universal", "--ks=release.jks",
                    "--ks-pass=file:/secrets/ks", "--ks-key-alias=upload", "--key-pass=file:/secrets/key", "--overwrite",
                    "--local-testing",
                ]
            ),
            (
                { @Sendable in
                    $0.buildApks(bundle: "a.aab", output: "a.apks", signing: BundletoolSigning(keystorePath: "k.jks", keyAlias: "k"))
                },
                ["build-apks", "--bundle=a.aab", "--output=a.apks", "--ks=k.jks", "--ks-key-alias=k"]
            ),
            (
                { @Sendable in $0.buildApks(bundle: "a.aab", output: "a.apks", mode: .connectedDevice()) },
                ["build-apks", "--bundle=a.aab", "--output=a.apks", "--connected-device"]
            ),
            (
                { @Sendable in $0.buildApks(bundle: "a.aab", output: "a.apks", mode: .connectedDevice(device: "emulator-5554")) },
                ["build-apks", "--bundle=a.aab", "--output=a.apks", "--connected-device", "--device-id=emulator-5554"]
            ),
            (
                { @Sendable in $0.installApks(apks: "a.apks") },
                ["install-apks", "--apks=a.apks"]
            ),
            (
                { @Sendable in
                    $0.installApks(
                        apks: "a.apks", device: "emulator-5554", allowDowngrade: true, allowTestOnly: true,
                        grantRuntimePermissions: true)
                },
                [
                    "install-apks", "--apks=a.apks", "--device-id=emulator-5554", "--allow-downgrade", "--allow-test-only",
                    "--grant-runtime-permissions",
                ]
            ),
            ({ @Sendable in $0.validate(bundle: "./app-release.aab") }, ["validate", "--bundle=./app-release.aab"]),
            ({ @Sendable in $0.getDeviceSpec(output: "d.json") }, ["get-device-spec", "--output=d.json"]),
            (
                { @Sendable in $0.getDeviceSpec(output: "d.json", device: "R5CT2074MZ", overwrite: true) },
                ["get-device-spec", "--output=d.json", "--device-id=R5CT2074MZ", "--overwrite"]
            ),
            ({ @Sendable in $0.getSize(apks: "a.apks") }, ["get-size", "total", "--apks=a.apks"]),
            (
                { @Sendable in $0.getSize(apks: "a.apks", deviceSpec: "d.json", humanReadableSizes: true) },
                ["get-size", "total", "--apks=a.apks", "--device-spec=d.json", "--human-readable-sizes"]
            ),
            ({ @Sendable in $0.version() }, ["version"]),
        ] as [(@Sendable (Bundletool) -> Bundletool, [String])]
    )
    func operations(build: @Sendable (Bundletool) -> Bundletool, expected: [String]) {
        let command = build(Self.bundletool()).command()
        #expect(command.executableName == "bundletool")
        #expect(command.arguments == expected)
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationsReplace() {
        #expect(
            Self.bundletool().buildApks(bundle: "a.aab", output: "a.apks", overwrite: true).validate(bundle: "a.aab").command()
                .arguments == ["validate", "--bundle=a.aab"])
        #expect(Self.bundletool().validate(bundle: "a.aab").trailingArguments(["--verbose"]).version().command().arguments == ["version"])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation and keeps the jar launcher")
    func custom() {
        #expect(
            Self.bundletool().custom(["dump", "manifest", "--bundle=a.aab"]).command().arguments == ["dump", "manifest", "--bundle=a.aab"])
        #expect(Bundletool(jarPath: "b.jar").custom(["help"]).command().arguments == ["-jar", "b.jar", "help"])
        #expect(Self.bundletool().custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments follow the operation and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.bundletool().installApks(apks: "a.apks").trailingArguments(["--modules=base,feature"]).command().arguments == [
                "install-apks", "--apks=a.apks", "--modules=base,feature",
            ])
        #expect(
            Self.bundletool().version().trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["version", "-b"])
        #expect(Self.bundletool().version().trailingArguments([]).command().arguments == ["version"])
    }

    // MARK: - Values

    @Test(
        "Build modes render their flags, with device targeting only where bundletool takes it",
        arguments: [
            (BundletoolBuildMode.default, []),
            (.connectedDevice(), ["--connected-device"]),
            (.connectedDevice(device: "-odd serial"), ["--connected-device", "--device-id=-odd serial"]),
            (.deviceSpec("spec.json"), ["--device-spec=spec.json"]),
            (.universal, ["--mode=universal"]),
            (.system(deviceSpec: "spec.json"), ["--mode=system", "--device-spec=spec.json"]),
            (.persistent, ["--mode=persistent"]),
            (.instant, ["--mode=instant"]),
            (.archive, ["--mode=archive"]),
        ] as [(BundletoolBuildMode, [String])]
    )
    func buildModes(mode: BundletoolBuildMode, expected: [String]) {
        #expect(mode.arguments == expected)
    }

    @Test("Passwords keep bundletool's pass: and file: prefixes")
    func passwords() {
        #expect(BundletoolPassword.plain("pw").argumentValue == "pass:pw")
        #expect(BundletoolPassword.file("/run/ks pass").argumentValue == "file:/run/ks pass")
        let signing = BundletoolSigning(keystorePath: "k.jks", keyAlias: "k", keystorePassword: .plain("pw"), keyPassword: .plain("kp"))
        #expect(signing.arguments == ["--ks=k.jks", "--ks-pass=pass:pw", "--ks-key-alias=k", "--key-pass=pass:kp"])
    }
}
