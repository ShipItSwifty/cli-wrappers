import SwiftyShell
import Testing
import XcrunKit

@testable import NotaryToolKit

@Suite("NotaryTool")
struct NotaryToolTests {
    private static func notary() -> NotaryTool {
        NotaryTool(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun notarytool",
        arguments: [
            ({ @Sendable in $0.submit("ExampleApp.zip") }, ["submit", "--", "ExampleApp.zip"]),
            ({ @Sendable in $0.submit("ExampleApp.zip", wait: .untilDone) }, ["submit", "--wait", "--", "ExampleApp.zip"]),
            (
                { @Sendable in
                    $0.submit(
                        "ExampleApp.zip",
                        wait: .timeout(.minutes(30)),
                        webhook: "https://api.example.test/notary",
                        s3Acceleration: false,
                        force: true
                    )
                },
                [
                    "submit", "--wait", "--timeout=30m", "--webhook=https://api.example.test/notary", "--no-s3-acceleration", "--force",
                    "--", "ExampleApp.zip",
                ]
            ),
            ({ @Sendable in $0.submit("ExampleApp.zip", s3Acceleration: true) }, ["submit", "--s3-acceleration", "--", "ExampleApp.zip"]),
            (
                { @Sendable in $0.info("11111111-2222-3333-4444-555555555555") },
                ["info", "--", "11111111-2222-3333-4444-555555555555"]
            ),
            ({ @Sendable in $0.wait("sub-1") }, ["wait", "--", "sub-1"]),
            ({ @Sendable in $0.wait("sub-1", timeout: .seconds(90)) }, ["wait", "--timeout=90s", "--", "sub-1"]),
            ({ @Sendable in $0.wait("sub-1", timeout: .hours(2)) }, ["wait", "--timeout=2h", "--", "sub-1"]),
            ({ @Sendable in $0.history() }, ["history"]),
            ({ @Sendable in $0.log("sub-1") }, ["log", "--", "sub-1"]),
            ({ @Sendable in $0.log("sub-1", outputPath: "notary-log.json") }, ["log", "--", "sub-1", "notary-log.json"]),
            ({ @Sendable in $0.storeCredentials() }, ["store-credentials"]),
            (
                { @Sendable in
                    $0.storeCredentials(
                        "notary-profile",
                        source: .apiKey(key: "AuthKey.p8", keyID: "KEY1234567", issuer: "issuer-uuid"),
                        storage: .keychain(path: "build.keychain-db"),
                        validate: false
                    )
                },
                [
                    "store-credentials", "--key=AuthKey.p8", "--key-id=KEY1234567", "--issuer=issuer-uuid", "--keychain=build.keychain-db",
                    "--no-validate", "--", "notary-profile",
                ]
            ),
            (
                { @Sendable in
                    $0.storeCredentials(
                        "notary-profile",
                        source: .appleID("user@example.com", teamID: "ABCDE12345", password: nil),
                        storage: .iCloudSync,
                        validate: true
                    )
                },
                [
                    "store-credentials", "--apple-id=user@example.com", "--team-id=ABCDE12345", "--sync", "--validate", "--",
                    "notary-profile",
                ]
            ),
            ({ @Sendable in $0.version() }, ["--version"]),
        ] as [(@Sendable (NotaryTool) -> NotaryTool, [String])]
    )
    func operations(build: @Sendable (NotaryTool) -> NotaryTool, expected: [String]) {
        let command = build(Self.notary()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["notarytool"] + expected)
    }

    @Test("A direct launcher runs notarytool's own executable")
    func directLauncher() {
        let command = NotaryTool(context: ShellContext(environment: [:]), launcher: .direct(path: "/opt/notarytool")).history().command()
        #expect(command.executableName == "/opt/notarytool")
        #expect(command.arguments == ["history"])
    }

    @Test(
        "Each credential form renders its own flags",
        arguments: [
            (NotaryCredentials.keychainProfile("notary-profile"), ["--keychain-profile=notary-profile"]),
            (
                NotaryCredentials.keychainProfile("notary-profile", keychain: "build.keychain-db"),
                ["--keychain-profile=notary-profile", "--keychain=build.keychain-db"]
            ),
            (
                NotaryCredentials.source(.apiKey(key: "AuthKey.p8", keyID: "KEY1234567", issuer: nil)),
                ["--key=AuthKey.p8", "--key-id=KEY1234567"]
            ),
            (
                NotaryCredentials.source(.apiKey(key: "AuthKey.p8", keyID: "KEY1234567", issuer: "issuer-uuid")),
                ["--key=AuthKey.p8", "--key-id=KEY1234567", "--issuer=issuer-uuid"]
            ),
            (
                NotaryCredentials.source(.appleID("user@example.com", teamID: "ABCDE12345", password: nil)),
                ["--apple-id=user@example.com", "--team-id=ABCDE12345"]
            ),
            (
                NotaryCredentials.source(.appleID("user@example.com", teamID: "ABCDE12345", password: "app-specific")),
                ["--apple-id=user@example.com", "--team-id=ABCDE12345", "--password=app-specific"]
            ),
        ]
    )
    func credentialForms(credentials: NotaryCredentials, expected: [String]) {
        #expect(credentials.arguments == expected)
        #expect(Self.notary().credentials(credentials).history().command().arguments == ["notarytool", "history"] + expected)
    }

    @Test("Service options follow the subcommand and persist across operations, in either call order")
    func serviceOptionsPersist() {
        let configured = Self.notary()
            .verbose()
            .credentials(.keychainProfile("notary-profile"))
            .outputFormat(.json)
            .progress(false)
        let options = ["--verbose", "--keychain-profile=notary-profile", "--output-format=json", "--no-progress"]
        #expect(configured.info("sub-1").command().arguments == ["notarytool", "info"] + options + ["--", "sub-1"])
        #expect(configured.info("sub-1").history().command().arguments == ["notarytool", "history"] + options)
        #expect(
            configured.submit("ExampleApp.zip", wait: .untilDone).command().arguments == [
                "notarytool", "submit",
            ] + options + ["--wait", "--", "ExampleApp.zip"])
        #expect(
            Self.notary().log("sub-1", outputPath: "log.json").outputFormat(.plist).progress(true).command().arguments == [
                "notarytool", "log", "--output-format=plist", "--progress", "--", "sub-1", "log.json",
            ])
    }

    @Test("store-credentials receives verbose only, and version receives no option")
    func optionsThatDoNotApply() {
        let configured = Self.notary()
            .verbose()
            .credentials(.keychainProfile("notary-profile"))
            .outputFormat(.json)
            .progress(true)
        #expect(
            configured.storeCredentials("new-profile", validate: false).command().arguments == [
                "notarytool", "store-credentials", "--verbose", "--no-validate", "--", "new-profile",
            ])
        #expect(configured.version().command().arguments == ["notarytool", "--version"])
        #expect(
            configured.version().wait("sub-1").command().arguments == [
                "notarytool", "wait", "--verbose", "--keychain-profile=notary-profile", "--output-format=json", "--progress", "--",
                "sub-1",
            ])
    }

    @Test("Setters keep the last value and nil removes it")
    func settersAreIdempotent() {
        let twice = Self.notary()
            .verbose()
            .verbose()
            .credentials(.keychainProfile("a"))
            .credentials(.keychainProfile("b"))
            .outputFormat(.json)
            .outputFormat(.plist)
            .progress(true)
            .progress(false)
        #expect(
            twice.history().command().arguments == [
                "notarytool", "history", "--verbose", "--keychain-profile=b", "--output-format=plist", "--no-progress",
            ])
        let cleared = twice.verbose(false).credentials(nil).outputFormat(nil).progress(nil)
        #expect(cleared.history().command().arguments == ["notarytool", "history"])
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(
            Self.notary().submit("ExampleApp.zip", force: true).trailingArguments(["--extra"]).info("sub-1").command().arguments == [
                "notarytool", "info", "--", "sub-1",
            ])
        #expect(Self.notary().log("sub-1", outputPath: "log.json").history().command().arguments == ["notarytool", "history"])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        let configured = Self.notary().outputFormat(.json)
        #expect(
            configured.custom(["future-command", "x"]).command().arguments == [
                "notarytool", "future-command", "x", "--output-format=json",
            ])
        #expect(Self.notary().custom([]).command().arguments == ["notarytool"])
        let info = configured.info("sub-1")
        #expect(
            info.trailingArguments(["--new-flag=v"]).command().arguments == [
                "notarytool", "info", "--output-format=json", "--new-flag=v", "--", "sub-1",
            ])
        #expect(
            info.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "notarytool", "info", "--output-format=json", "-b", "--", "sub-1",
            ])
        #expect(
            info.trailingArguments(["-a"]).trailingArguments([]).command().arguments == [
                "notarytool", "info", "--output-format=json", "--", "sub-1",
            ])
    }

    @Test("Values with spaces or a leading dash stay values, and positionals with a leading dash stay positionals")
    func awkwardValues() {
        #expect(
            Self.notary().credentials(.keychainProfile("-my profile")).submit("-My App.zip", webhook: "-hook").command().arguments == [
                "notarytool", "submit", "--keychain-profile=-my profile", "--webhook=-hook", "--", "-My App.zip",
            ])
        #expect(
            Self.notary().credentials(.source(.apiKey(key: "-AuthKey.p8", keyID: "-KEY", issuer: "-issuer"))).log(
                "-id", outputPath: "-out.json"
            )
            .command().arguments == [
                "notarytool", "log", "--key=-AuthKey.p8", "--key-id=-KEY", "--issuer=-issuer", "--", "-id", "-out.json",
            ])
    }

    @Test("Raw values and duration rendering match notarytool help")
    func rawValues() {
        #expect(NotaryOutputFormat.allCases.map(\.rawValue) == ["normal", "json", "plist"])
        #expect(NotaryDuration.seconds(3600).argumentValue == "3600s")
        #expect(NotaryDuration.minutes(60).argumentValue == "60m")
        #expect(NotaryDuration.hours(1).argumentValue == "1h")
        #expect(NotaryWait.untilDone.arguments == ["--wait"])
        #expect(NotaryWait.timeout(.seconds(5)).arguments == ["--wait", "--timeout=5s"])
        #expect(NotaryKeychainStorage.iCloudSync.arguments == ["--sync"])
        #expect(NotaryKeychainStorage.keychain(path: "k.keychain-db").arguments == ["--keychain=k.keychain-db"])
    }
}
