import SwiftyShell
import Testing
import XcrunKit

@testable import AltoolKit

@Suite("Altool")
struct AltoolTests {
    private static func altool() -> Altool {
        Altool(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun altool",
        arguments: [
            ({ @Sendable in $0.uploadPackage("ExampleApp.ipa") }, ["--upload-package", "ExampleApp.ipa"]),
            ({ @Sendable in $0.uploadPackage("ExampleApp.ipa", wait: true) }, ["--upload-package", "ExampleApp.ipa", "--wait"]),
            (
                { @Sendable in $0.uploadPackage("ExampleApp.ipa", wait: true, transport: .aspera(throttleKbps: 100_000)) },
                ["--upload-package", "ExampleApp.ipa", "--wait", "--transport", "Aspera", "--throttle", "100000"]
            ),
            ({ @Sendable in $0.uploadApp("ExampleApp.pkg") }, ["--upload-app", "-f", "ExampleApp.pkg"]),
            ({ @Sendable in $0.validateApp("ExampleApp.pkg") }, ["--validate-app", "ExampleApp.pkg"]),
            (
                { @Sendable in $0.validateApp("ExampleApp.pkg", transport: .signiant(throttleKbps: 500)) },
                ["--validate-app", "ExampleApp.pkg", "--transport", "Signiant", "--throttle", "500"]
            ),
            (
                { @Sendable in $0.uploadAssetPack("Assets.aar", appleID: "1234567890") },
                ["--upload-asset-pack", "Assets.aar", "--apple-id", "1234567890"]
            ),
            (
                { @Sendable in $0.uploadAssetPack("Assets.aar", appleID: "1234567890", wait: true) },
                ["--upload-asset-pack", "Assets.aar", "--apple-id", "1234567890", "--wait"]
            ),
            ({ @Sendable in $0.assetPackStatus(.versionID("v-1")) }, ["--asset-pack-status", "--asset-pack-version-id", "v-1"]),
            (
                { @Sendable in $0.assetPackStatus(.identifier(appleID: "1234567890", assetPackIdentifier: "levels", version: "2")) },
                ["--asset-pack-status", "--apple-id", "1234567890", "--asset-pack-identifier", "levels", "--version", "2"]
            ),
            ({ @Sendable in $0.listAssetPacks(appleID: "1234567890") }, ["--list-asset-packs", "--apple-id", "1234567890"]),
            (
                { @Sendable in $0.listAssetPackVersions(appleID: "1234567890", assetPackIdentifier: "levels") },
                ["--list-asset-pack-versions", "--apple-id", "1234567890", "--asset-pack-identifier", "levels"]
            ),
            ({ @Sendable in $0.listApps(providerPublicID: "provider-1") }, ["--list-apps", "--provider-public-id", "provider-1"]),
            (
                { @Sendable in
                    $0.listApps(
                        providerPublicID: "provider-1",
                        filter: AltoolAppFilter(
                            appleID: "1234567890",
                            bundleID: "com.example.app",
                            name: "ExampleApp",
                            sku: "EXAMPLE-SKU",
                            platform: .iOS
                        )
                    )
                },
                [
                    "--list-apps", "--provider-public-id", "provider-1", "--filter-apple-id", "1234567890", "--filter-bundle-id",
                    "com.example.app", "--filter-name", "ExampleApp", "--filter-sku", "EXAMPLE-SKU", "--filter-platform", "ios",
                ]
            ),
            ({ @Sendable in $0.listProviders() }, ["--list-providers"]),
            ({ @Sendable in $0.listProviders(legacy: true) }, ["--list-providers", "--legacy"]),
            (
                { @Sendable in
                    $0.appStoreText("Text", transfer: .download, appleID: "1234567890", bundleShortVersionString: "1.2", platform: .macOS)
                },
                [
                    "--app-store-text", "Text", "--download", "--apple-id", "1234567890", "--bundle-short-version-string", "1.2",
                    "--platform", "macos",
                ]
            ),
            (
                { @Sendable in
                    $0.appStoreText(
                        "Text",
                        transfer: .upload,
                        appleID: "1234567890",
                        bundleShortVersionString: "1.2",
                        platform: .visionOS,
                        beta: true
                    )
                },
                [
                    "--beta-app-store-text", "Text", "--upload", "--apple-id", "1234567890", "--bundle-short-version-string", "1.2",
                    "--platform", "visionos",
                ]
            ),
            (
                { @Sendable in $0.storePasswordInKeychainItem("altool-password", username: "user@example.com", password: "secret") },
                ["--store-password-in-keychain-item", "altool-password", "--username", "user@example.com", "--password", "secret"]
            ),
            (
                { @Sendable in
                    $0.storePasswordInKeychainItem(
                        "altool-password", username: "user@example.com", password: "secret", storage: .iCloudSync)
                },
                [
                    "--store-password-in-keychain-item", "altool-password", "--username", "user@example.com", "--password", "secret",
                    "--sync",
                ]
            ),
            (
                { @Sendable in $0.generateJWT(apiKey: "KEY1234567", apiIssuer: "issuer-uuid") },
                ["--generate-jwt", "--api-key", "KEY1234567", "--api-issuer", "issuer-uuid"]
            ),
            (
                { @Sendable in
                    $0.generateJWT(
                        apiKey: "KEY1234567",
                        apiIssuer: "issuer-uuid",
                        privateKey: .p8File("AuthKey.p8"),
                        storage: .keychain(path: "build.keychain-db")
                    )
                },
                [
                    "--generate-jwt", "--api-key", "KEY1234567", "--api-issuer", "issuer-uuid", "--p8-file-path", "AuthKey.p8",
                    "--keychain",
                    "build.keychain-db",
                ]
            ),
            ({ @Sendable in $0.buildStatus(.deliveryID("delivery-1")) }, ["--build-status", "--delivery-id", "delivery-1"]),
            (
                { @Sendable in
                    $0.buildStatus(
                        .app(appleID: "1234567890", bundleVersion: "42", bundleShortVersionString: "1.2", platform: .tvOS),
                        wait: true
                    )
                },
                [
                    "--build-status", "--apple-id", "1234567890", "--bundle-version", "42", "--bundle-short-version-string", "1.2",
                    "--platform", "appletvos", "--wait",
                ]
            ),
        ] as [(@Sendable (Altool) -> Altool, [String])]
    )
    func operations(build: @Sendable (Altool) -> Altool, expected: [String]) {
        let command = build(Self.altool()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["altool"] + expected)
    }

    @Test("A direct launcher runs altool's own executable")
    func directLauncher() {
        let command = Altool(context: ShellContext(environment: [:]), launcher: .direct(path: "/opt/altool")).listProviders().command()
        #expect(command.executableName == "/opt/altool")
        #expect(command.arguments == ["--list-providers"])
    }

    @Test(
        "Each authentication form renders its own flags",
        arguments: [
            (AltoolAuthentication.password(username: "user@example.com", password: nil), ["--username", "user@example.com"]),
            (
                AltoolAuthentication.password(username: "user@example.com", password: .keychainItem("altool-password")),
                ["--username", "user@example.com", "--password", "@keychain:altool-password"]
            ),
            (
                AltoolAuthentication.password(username: "user@example.com", password: .environment("ALTOOL_PASSWORD")),
                ["--username", "user@example.com", "--password", "@env:ALTOOL_PASSWORD"]
            ),
            (
                AltoolAuthentication.password(username: "user@example.com", password: .plain("secret")),
                ["--username", "user@example.com", "--password", "secret"]
            ),
            (
                AltoolAuthentication.apiKey("KEY1234567", apiIssuer: "issuer-uuid"),
                ["--api-key", "KEY1234567", "--api-issuer", "issuer-uuid"]
            ),
            (
                AltoolAuthentication.apiKey("KEY1234567", apiIssuer: "issuer-uuid", privateKey: .p8File("AuthKey.p8")),
                ["--api-key", "KEY1234567", "--api-issuer", "issuer-uuid", "--p8-file-path", "AuthKey.p8"]
            ),
            (
                AltoolAuthentication.apiKey("KEY1234567", apiIssuer: "issuer-uuid", privateKey: .authString("KEYDATA"), userSubject: true),
                ["--api-key", "KEY1234567", "--api-issuer", "issuer-uuid", "--auth-string", "KEYDATA", "--api-key-subject", "user"]
            ),
        ]
    )
    func authenticationForms(authentication: AltoolAuthentication, expected: [String]) {
        #expect(authentication.arguments == expected)
        #expect(
            Self.altool().authentication(authentication).listProviders().command().arguments == ["altool", "--list-providers"] + expected)
    }

    @Test("Authentication and common options follow the operation and persist across operations, in either call order")
    func optionsPersist() {
        let configured = Self.altool()
            .verbose()
            .authentication(.apiKey("KEY1234567", apiIssuer: "issuer-uuid"))
            .providerPublicID("provider-1")
            .outputFormat(.json)
            .showProgress()
            .cdTempDir("/tmp/altool")
        let options = [
            "--api-key", "KEY1234567", "--api-issuer", "issuer-uuid", "--provider-public-id", "provider-1", "--output-format", "json",
            "--show-progress", "--verbose", "-CDTempDir", "/tmp/altool",
        ]
        #expect(configured.uploadPackage("A.ipa").command().arguments == ["altool", "--upload-package", "A.ipa"] + options)
        #expect(
            configured.uploadPackage("A.ipa").buildStatus(.deliveryID("d-1")).command().arguments == [
                "altool", "--build-status", "--delivery-id", "d-1",
            ] + options)
        #expect(
            Self.altool().validateApp("A.pkg").outputFormat(.xml).authentication(.password(username: "user@example.com", password: nil))
                .command().arguments == ["altool", "--validate-app", "A.pkg", "--username", "user@example.com", "--output-format", "xml"])
    }

    @Test("listApps names its own provider, and the keychain and JWT helpers receive no configured option")
    func optionsThatDoNotApply() {
        let configured = Self.altool()
            .verbose()
            .authentication(.apiKey("KEY1234567", apiIssuer: "issuer-uuid"))
            .providerPublicID("provider-1")
            .outputFormat(.json)
        #expect(
            configured.listApps(providerPublicID: "provider-2").command().arguments == [
                "altool", "--list-apps", "--provider-public-id", "provider-2", "--api-key", "KEY1234567", "--api-issuer", "issuer-uuid",
                "--output-format", "json", "--verbose",
            ])
        #expect(
            configured.storePasswordInKeychainItem("item", username: "user@example.com", password: "secret").command().arguments == [
                "altool", "--store-password-in-keychain-item", "item", "--username", "user@example.com", "--password", "secret",
            ])
        #expect(
            configured.generateJWT(apiKey: "KEY2", apiIssuer: "issuer-2").command().arguments == [
                "altool", "--generate-jwt", "--api-key", "KEY2", "--api-issuer", "issuer-2",
            ])
        #expect(
            configured.generateJWT(apiKey: "KEY2", apiIssuer: "issuer-2").listProviders().command().arguments == [
                "altool", "--list-providers", "--api-key", "KEY1234567", "--api-issuer", "issuer-uuid", "--provider-public-id",
                "provider-1",
                "--output-format", "json", "--verbose",
            ])
    }

    @Test("Setters keep the last value and nil or false removes it")
    func settersAreIdempotent() {
        let twice = Self.altool()
            .authentication(.apiKey("A", apiIssuer: "I"))
            .authentication(.apiKey("B", apiIssuer: "J"))
            .providerPublicID("p-1")
            .providerPublicID("p-2")
            .outputFormat(.json)
            .outputFormat(.normal)
            .showProgress()
            .showProgress()
            .verbose()
            .verbose()
            .cdTempDir("a")
            .cdTempDir("b")
        #expect(
            twice.listProviders().command().arguments == [
                "altool", "--list-providers", "--api-key", "B", "--api-issuer", "J", "--provider-public-id", "p-2", "--output-format",
                "normal", "--show-progress", "--verbose", "-CDTempDir", "b",
            ])
        let cleared = twice.authentication(nil).providerPublicID(nil).outputFormat(nil).showProgress(false).verbose(false).cdTempDir(nil)
        #expect(cleared.listProviders().command().arguments == ["altool", "--list-providers"])
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationReplacement() {
        #expect(
            Self.altool().uploadPackage("A.ipa", wait: true).trailingArguments(["--use-old-altool"]).listProviders().command().arguments
                == [
                    "altool", "--list-providers",
                ])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        let configured = Self.altool().outputFormat(.json)
        #expect(
            configured.custom(["--future-command", "x"]).command().arguments == [
                "altool", "--future-command", "x", "--output-format", "json",
            ])
        #expect(Self.altool().custom([]).command().arguments == ["altool"])
        let upload = configured.uploadPackage("A.ipa")
        #expect(
            upload.trailingArguments(["--use-old-altool"]).command().arguments == [
                "altool", "--upload-package", "A.ipa", "--output-format", "json", "--use-old-altool",
            ])
        #expect(
            upload.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "altool", "--upload-package", "A.ipa", "--output-format", "json", "-b",
            ])
        #expect(
            upload.trailingArguments(["-a"]).trailingArguments([]).command().arguments == [
                "altool", "--upload-package", "A.ipa", "--output-format", "json",
            ])
    }

    @Test("An empty filter renders nothing")
    func emptyFilter() {
        #expect(AltoolAppFilter().arguments.isEmpty)
    }

    @Test("Values with spaces stay single arguments")
    func valuesWithSpaces() {
        #expect(
            Self.altool().authentication(.password(username: "user name", password: .plain("pass word"))).uploadPackage("My App.ipa")
                .command().arguments == [
                    "altool", "--upload-package", "My App.ipa", "--username", "user name", "--password", "pass word",
                ])
    }

    @Test("altool has no option terminator, so a leading-dash file is passed as ./-name, unchanged")
    func leadingDashPaths() {
        #expect(
            Self.altool().validateApp("./-My App.ipa").command().arguments == ["altool", "--validate-app", "./-My App.ipa"])
        #expect(Self.altool().uploadApp("./-My App.ipa").command().arguments == ["altool", "--upload-app", "-f", "./-My App.ipa"])
    }

    @Test("Raw values match altool help")
    func rawValues() {
        #expect(AltoolPlatform.allCases.map(\.rawValue) == ["macos", "ios", "appletvos", "visionos"])
        #expect(AltoolOutputFormat.allCases.map(\.rawValue) == ["xml", "json", "normal"])
        #expect(AltoolTextTransfer.allCases.map(\.arguments) == [["--upload"], ["--download"]])
        #expect(AltoolKeychainStorage.iCloudSync.arguments == ["--sync"])
        #expect(AltoolKeychainStorage.keychain(path: "k.keychain-db").arguments == ["--keychain", "k.keychain-db"])
        #expect(AltoolPrivateKey.authString("KEY").arguments == ["--auth-string", "KEY"])
    }
}
