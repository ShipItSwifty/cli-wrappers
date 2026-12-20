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
            (
                { @Sendable in
                    $0.buildApks(
                        bundle: "a.aab", output: "out", mode: .default(optimizeFor: [.abi, .language]),
                        outputFormat: .directory, signing: BundletoolSigning(keystorePath: "k.jks", keyAlias: "k"),
                        keyRotation: BundletoolKeyRotation(
                            minV3RotationAPIVersion: 28, rotationMinSDKVersion: 33, lineage: "l.bin",
                            oldestSigner: "old.properties"),
                        stamp: BundletoolStamp(
                            keystorePath: "s.jks", keystorePassword: .file("/s/ks"), keyAlias: "stamp",
                            keyPassword: .file("/s/key"), source: "local", excludeTimestamp: true),
                        overwrite: true, localTesting: true, aapt2: "/sdk/aapt2", maxThreads: 4, verbose: true,
                        sevenZip: "/usr/bin/7z", injectMinSDK: true, enableSparseEncoding: true,
                        runtimeEnabledSDKs: .sdkBundles(["a.asb", "b.asb"], localRuntimeEnabledSDKConfig: "c.json"))
                },
                [
                    "build-apks", "--bundle=a.aab", "--output=out", "--optimize-for=abi,language", "--output-format=directory",
                    "--ks=k.jks", "--ks-key-alias=k", "--min-v3-rotation-api-version=28", "--rotation-min-sdk-version=33",
                    "--lineage=l.bin", "--oldest-signer=old.properties", "--create-stamp", "--stamp-ks=s.jks",
                    "--stamp-ks-pass=file:/s/ks", "--stamp-key-alias=stamp", "--stamp-key-pass=file:/s/key",
                    "--stamp-source=local", "--stamp-exclude-timestamp", "--overwrite", "--local-testing",
                    "--aapt2=/sdk/aapt2", "--max-threads=4", "--verbose", "--7zip=/usr/bin/7z", "--inject-min-sdk",
                    "--enable-sparse-encoding", "--sdk-bundles=a.asb,b.asb", "--local-runtime-enabled-sdk-config=c.json",
                ]
            ),
            (
                { @Sendable in
                    $0.buildApks(
                        bundle: "a.aab", output: "a.apks", stamp: BundletoolStamp(),
                        runtimeEnabledSDKs: .sdkArchives(["x.asar"]))
                },
                ["build-apks", "--bundle=a.aab", "--output=a.apks", "--create-stamp", "--sdk-archives=x.asar"]
            ),
            (
                { @Sendable in $0.buildBundle(modules: ["base.zip", "feature.zip"], output: "app.aab") },
                ["build-bundle", "--modules=base.zip,feature.zip", "--output=app.aab"]
            ),
            (
                { @Sendable in
                    $0.buildBundle(
                        modules: ["base.zip"], output: "app.aab", config: "BundleConfig.pb.json",
                        metadataFiles: [
                            BundletoolMetadataFile(bundlePath: "com.example.app/a.txt", path: "/m/a.txt"),
                            BundletoolMetadataFile(bundlePath: "com.example.app/b.txt", path: "/m/b txt"),
                        ], overwrite: true)
                },
                [
                    "build-bundle", "--modules=base.zip", "--output=app.aab", "--config=BundleConfig.pb.json",
                    "--metadata-file=com.example.app/a.txt:/m/a.txt", "--metadata-file=com.example.app/b.txt:/m/b txt",
                    "--overwrite",
                ]
            ),
            (
                { @Sendable in $0.buildSDKBundle(modules: ["sdk.zip"], sdkModulesConfig: "m.json", output: "sdk.asb") },
                ["build-sdk-bundle", "--modules=sdk.zip", "--sdk-modules-config=m.json", "--output=sdk.asb"]
            ),
            (
                { @Sendable in
                    $0.buildSDKBundle(
                        modules: ["sdk.zip"], sdkModulesConfig: "m.json", output: "sdk.asb", sdkBundleConfig: "b.json",
                        sdkInterfaceDescriptors: "api.jar",
                        metadataFiles: [BundletoolMetadataFile(bundlePath: "com.example/f", path: "f")], overwrite: true)
                },
                [
                    "build-sdk-bundle", "--modules=sdk.zip", "--sdk-modules-config=m.json", "--output=sdk.asb",
                    "--sdk-bundle-config=b.json", "--sdk-interface-descriptors=api.jar", "--metadata-file=com.example/f:f",
                    "--overwrite",
                ]
            ),
            (
                { @Sendable in
                    $0.buildSDKApks(.sdkBundle("sdk.asb"), output: "sdk.apks", signing: BundletoolSigning(keystorePath: "k", keyAlias: "a"))
                },
                ["build-sdk-apks", "--sdk-bundle=sdk.asb", "--output=sdk.apks", "--ks=k", "--ks-key-alias=a"]
            ),
            (
                { @Sendable in
                    $0.buildSDKApks(
                        .sdkArchive("sdk.asar"), output: "out", signing: BundletoolSigning(keystorePath: "k", keyAlias: "a"),
                        versionCode: 3, outputFormat: .apkSet, overwrite: true, aapt2: "aapt2", verbose: true)
                },
                [
                    "build-sdk-apks", "--sdk-archive=sdk.asar", "--output=out", "--ks=k", "--ks-key-alias=a", "--version-code=3",
                    "--output-format=apk_set", "--overwrite", "--aapt2=aapt2", "--verbose",
                ]
            ),
            (
                { @Sendable in $0.buildSDKApksForApp(.sdkBundle("sdk.asb"), appProperties: "app.json", output: "o.apks") },
                ["build-sdk-apks-for-app", "--sdk-bundle=sdk.asb", "--app-properties=app.json", "--output=o.apks"]
            ),
            (
                { @Sendable in
                    $0.buildSDKApksForApp(
                        .sdkArchive("sdk.asar"), appProperties: "app.json", output: "o", outputFormat: .directory, aapt2: "aapt2",
                        signing: BundletoolSigning(keystorePath: "k", keyAlias: "a"))
                },
                [
                    "build-sdk-apks-for-app", "--sdk-archive=sdk.asar", "--app-properties=app.json", "--output=o",
                    "--output-format=directory", "--aapt2=aapt2", "--ks=k", "--ks-key-alias=a",
                ]
            ),
            (
                { @Sendable in $0.buildSDKAsar(sdkBundle: "sdk.asb", apkSigningKeyCertificate: "c.crt", output: "sdk.asar") },
                ["build-sdk-asar", "--sdk-bundle=sdk.asb", "--apk-signing-key-certificate=c.crt", "--output=sdk.asar"]
            ),
            (
                { @Sendable in
                    $0.buildSDKAsar(sdkBundle: "sdk.asb", apkSigningKeyCertificate: "c.crt", output: "sdk.asar", overwrite: true)
                },
                ["build-sdk-asar", "--sdk-bundle=sdk.asb", "--apk-signing-key-certificate=c.crt", "--output=sdk.asar", "--overwrite"]
            ),
            (
                { @Sendable in
                    $0.installApks(
                        apks: "a.apks", adb: "/sdk/adb", modules: ["_ALL_"], deviceTier: 1, deviceGroups: ["highRam", "pixel"],
                        countrySet: "latam", additionalLocalTestingFiles: ["x.bin", "y.bin"], timeoutMillis: 60000)
                },
                [
                    "install-apks", "--apks=a.apks", "--adb=/sdk/adb", "--modules=_ALL_", "--device-tier=1",
                    "--device-groups=highRam,pixel", "--country-set=latam", "--additional-local-testing-files=x.bin,y.bin",
                    "--timeout-millis=60000",
                ]
            ),
            (
                { @Sendable in $0.installMultiApks(.apks(["a.apks", "b.apks"])) },
                ["install-multi-apks", "--apks=a.apks,b.apks"]
            ),
            (
                { @Sendable in
                    $0.installMultiApks(
                        .apksZip("all.zip"), device: "emulator-5554", adb: "/sdk/adb", staged: true, enableRollback: true,
                        updateOnly: true, allowDowngrade: true, aapt2: "aapt2", timeoutMillis: 1000)
                },
                [
                    "install-multi-apks", "--apks-zip=all.zip", "--device-id=emulator-5554", "--adb=/sdk/adb", "--staged",
                    "--enable-rollback", "--update-only", "--allow-downgrade", "--aapt2=aapt2", "--timeout-millis=1000",
                ]
            ),
            (
                { @Sendable in $0.extractApks(apks: "a.apks", deviceSpec: "d.json") },
                ["extract-apks", "--apks=a.apks", "--device-spec=d.json"]
            ),
            (
                { @Sendable in
                    $0.extractApks(
                        apks: "a.apks", deviceSpec: "d.json", outputDir: "out dir", modules: ["base", "feature"], instant: true,
                        includeMetadata: true)
                },
                [
                    "extract-apks", "--apks=a.apks", "--device-spec=d.json", "--output-dir=out dir", "--modules=base,feature",
                    "--instant", "--include-metadata",
                ]
            ),
            (
                { @Sendable in
                    $0.getDeviceSpec(output: "d.json", adb: "/sdk/adb", deviceTier: 2, deviceGroups: ["highRam"], countrySet: "eu")
                },
                ["get-device-spec", "--output=d.json", "--adb=/sdk/adb", "--device-tier=2", "--device-groups=highRam", "--country-set=eu"]
            ),
            (
                { @Sendable in $0.printDeviceTargetingConfig(config: "t.json") },
                ["print-device-targeting-config", "--config=t.json"]
            ),
            (
                { @Sendable in $0.evaluateDeviceTargetingConfig(config: "t.json", device: .deviceProperties("p.json")) },
                ["evaluate-device-targeting-config", "--config=t.json", "--device-properties=p.json"]
            ),
            (
                { @Sendable in
                    $0.evaluateDeviceTargetingConfig(
                        config: "t.json", device: .connectedDevice(device: "emulator-5554", adb: "/sdk/adb"), countryCode: "VN")
                },
                [
                    "evaluate-device-targeting-config", "--config=t.json", "--connected-device", "--device-id=emulator-5554",
                    "--adb=/sdk/adb", "--country-code=VN",
                ]
            ),
            (
                { @Sendable in $0.evaluateDeviceTargetingConfig(config: "t.json", device: .connectedDevice()) },
                ["evaluate-device-targeting-config", "--config=t.json", "--connected-device"]
            ),
            ({ @Sendable in $0.dump(.manifest(), bundle: "a.aab") }, ["dump", "manifest", "--bundle=a.aab"]),
            (
                { @Sendable in $0.dump(.manifest(module: "feature", xpath: "/manifest/@android:versionCode"), bundle: "a.aab") },
                ["dump", "manifest", "--bundle=a.aab", "--module=feature", "--xpath=/manifest/@android:versionCode"]
            ),
            ({ @Sendable in $0.dump(.resources(), bundle: "a.aab") }, ["dump", "resources", "--bundle=a.aab"]),
            (
                { @Sendable in $0.dump(.resources(resource: "drawable/icon", values: true), bundle: "a.aab") },
                ["dump", "resources", "--bundle=a.aab", "--resource=drawable/icon", "--values"]
            ),
            ({ @Sendable in $0.dump(.config, bundle: "a.aab") }, ["dump", "config", "--bundle=a.aab"]),
            (
                { @Sendable in $0.dump(.runtimeEnabledSDKConfig, bundle: "a.aab") },
                ["dump", "runtime-enabled-sdk-config", "--bundle=a.aab"]
            ),
            (
                { @Sendable in $0.dumpSDKBundle(.manifest(xpath: "/manifest/@package"), bundle: "s.asb") },
                ["dump-sdk-bundle", "manifest", "--bundle=s.asb", "--xpath=/manifest/@package"]
            ),
            (
                { @Sendable in $0.dumpSDKBundle(.resources(resource: "0x7f030001", values: true), bundle: "s.asb") },
                ["dump-sdk-bundle", "resources", "--bundle=s.asb", "--resource=0x7f030001", "--values"]
            ),
            ({ @Sendable in $0.dumpSDKBundle(.config, bundle: "s.asb") }, ["dump-sdk-bundle", "config", "--bundle=s.asb"]),
            (
                { @Sendable in $0.getSize(apks: "a.apks", modules: ["base"], instant: true, dimensions: [.abi, .sdkRuntime, .all]) },
                ["get-size", "total", "--apks=a.apks", "--modules=base", "--instant", "--dimensions=abi,sdk_runtime,all"]
            ),
            (
                { @Sendable in
                    $0.addTransparency(
                        bundle: "a.aab", output: "t.aab",
                        mode: .default(signing: BundletoolSigning(keystorePath: "k", keyAlias: "a"), dexMergingChoice: .continue))
                },
                ["add-transparency", "--bundle=a.aab", "--output=t.aab", "--ks=k", "--ks-key-alias=a", "--dex-merging-choice=continue"]
            ),
            (
                { @Sendable in
                    $0.addTransparency(
                        bundle: "a.aab", output: "t.jwe", mode: .generateCodeTransparencyFile(transparencyKeyCertificate: "c.cert"),
                        allowSharedUserID: true)
                },
                [
                    "add-transparency", "--bundle=a.aab", "--output=t.jwe", "--mode=generate_code_transparency_file",
                    "--transparency-key-certificate=c.cert", "--allow-shared-user-id",
                ]
            ),
            (
                { @Sendable in
                    $0.addTransparency(
                        bundle: "a.aab", output: "t.aab",
                        mode: .injectSignature(transparencyKeyCertificate: "c.cert", transparencySignature: "t.sig"))
                },
                [
                    "add-transparency", "--bundle=a.aab", "--output=t.aab", "--mode=inject_signature",
                    "--transparency-key-certificate=c.cert", "--transparency-signature=t.sig",
                ]
            ),
            (
                { @Sendable in $0.checkTransparency(.connectedDevice(package: "com.example.app")) },
                ["check-transparency", "--mode=connected_device", "--package-name=com.example.app"]
            ),
            (
                { @Sendable in
                    $0.checkTransparency(
                        .connectedDevice(
                            package: "com.example.app", device: "emulator-5554", adb: "/sdk/adb", apkSigningKeyCertificate: "a.cert"),
                        transparencyKeyCertificate: "t.cert")
                },
                [
                    "check-transparency", "--mode=connected_device", "--package-name=com.example.app",
                    "--device-id=emulator-5554", "--adb=/sdk/adb", "--apk-signing-key-certificate=a.cert",
                    "--transparency-key-certificate=t.cert",
                ]
            ),
            (
                { @Sendable in $0.checkTransparency(.bundle("a.aab")) },
                ["check-transparency", "--mode=bundle", "--bundle=a.aab"]
            ),
            (
                { @Sendable in $0.checkTransparency(.apk(apkZip: "apks.zip", apkSigningKeyCertificate: "a.cert")) },
                ["check-transparency", "--mode=apk", "--apk-zip=apks.zip", "--apk-signing-key-certificate=a.cert"]
            ),
            ({ @Sendable in $0.help() }, ["help"]),
            ({ @Sendable in $0.help("build-apks") }, ["help", "build-apks"]),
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
            (
                .default(optimizeFor: [.screenDensity, .textureCompressionFormat]),
                ["--optimize-for=screen_density,texture_compression_format"]
            ),
            (.default(optimizeFor: []), []),
            (
                .connectedDevice(
                    device: "emulator-5554", adb: "/sdk/adb",
                    matching: BundletoolDeviceMatching(deviceGroup: "highRam", deviceTier: 0, countrySet: "eu")),
                [
                    "--connected-device", "--device-id=emulator-5554", "--adb=/sdk/adb", "--device-group=highRam", "--device-tier=0",
                    "--country-set=eu",
                ]
            ),
            (
                .deviceSpec("spec.json", matching: BundletoolDeviceMatching(deviceGroup: "g"), fuseOnlyDeviceMatchingModules: true),
                ["--device-spec=spec.json", "--device-group=g", "--fuse-only-device-matching-modules"]
            ),
            (.deviceSpec("spec.json", matching: BundletoolDeviceMatching()), ["--device-spec=spec.json"]),
            (.universal(modules: ["base", "feature"]), ["--mode=universal", "--modules=base,feature"]),
            (.universal(modules: []), ["--mode=universal"]),
            (.system(deviceSpec: "spec.json", modules: ["base"]), ["--mode=system", "--device-spec=spec.json", "--modules=base"]),
            (.archive(storePackage: "com.example.store"), ["--mode=archive", "--store-package=com.example.store"]),
            (BundletoolBuildMode(["--mode=default"]), ["--mode=default"]),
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

    @Test("Closed value sets carry the lowercase names bundletool parses")
    func closedValues() {
        #expect(BundletoolOutputFormat.allCases.map(\.rawValue) == ["apk_set", "directory"])
        #expect(
            BundletoolOptimizationDimension.allCases.map(\.rawValue) == [
                "abi", "screen_density", "language", "texture_compression_format", "device_group", "country_set",
                "ai_model_version",
            ])
        #expect(
            BundletoolSizeDimension.allCases.map(\.rawValue) == [
                "sdk", "abi", "screen_density", "language", "texture_compression_format", "device_group", "country_set",
                "sdk_runtime", "all",
            ])
        #expect(BundletoolDexMergingChoice.allCases.map(\.rawValue) == ["ask_in_console", "continue", "reject"])
    }

    @Test("Mode values expose the subcommand and options they render")
    func modeValues() {
        #expect(BundletoolDumpTarget.manifest(module: "base").arguments == ["manifest", "--module=base"])
        #expect(BundletoolDumpTarget.runtimeEnabledSDKConfig.arguments == ["runtime-enabled-sdk-config"])
        #expect(BundletoolSDKDumpTarget.resources(values: true).arguments == ["resources", "--values"])
        #expect(BundletoolKeyRotation().arguments.isEmpty)
        #expect(BundletoolStamp().arguments == ["--create-stamp"])
        #expect(BundletoolDeviceMatching().arguments.isEmpty)
        #expect(BundletoolSDKInput.sdkBundle("-odd.asb").arguments == ["--sdk-bundle=-odd.asb"])
        #expect(BundletoolMultiApksSource.apks([]).arguments == ["--apks="])
        #expect(BundletoolTargetedDevice.deviceProperties("p.json").arguments == ["--device-properties=p.json"])
        #expect(
            BundletoolTransparencyMode.default(signing: BundletoolSigning(keystorePath: "k", keyAlias: "a")).arguments == [
                "--ks=k", "--ks-key-alias=a",
            ])
    }
}
