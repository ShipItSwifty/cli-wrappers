import SwiftyShell
import Testing

@testable import SDKManagerKit

@Suite("SDKManager")
struct SDKManagerTests {
    private static func manager() -> SDKManager {
        SDKManager(context: ShellContext(environment: [:]), executablePath: "sdkmanager")
    }

    // MARK: - Executable

    @Test("The bare default resolves cmdline-tools/latest before the legacy tools directory, then PATH")
    func executableResolution() {
        let both: (String) -> Bool = {
            ["/sdk/cmdline-tools/latest/bin/sdkmanager", "/sdk/tools/bin/sdkmanager"].contains($0)
        }
        let legacy: (String) -> Bool = { $0 == "/sdk/tools/bin/sdkmanager" }
        #expect(
            SDKManager.resolveExecutable(environment: ["ANDROID_HOME": "/sdk"], fileExists: both)
                == "/sdk/cmdline-tools/latest/bin/sdkmanager")
        #expect(
            SDKManager.resolveExecutable(environment: ["ANDROID_SDK_ROOT": "/sdk"], fileExists: legacy)
                == "/sdk/tools/bin/sdkmanager")
        #expect(SDKManager.resolveExecutable(environment: [:], fileExists: both) == "sdkmanager")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        let exists: (String) -> Bool = { _ in true }
        #expect(
            SDKManager.resolveExecutable("/opt/sdkmanager", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/opt/sdkmanager")
        let context = ShellContext(environment: ["ANDROID_HOME": "/sdk"])
        #expect(SDKManager(context: context, executablePath: "/opt/sdkmanager").version().command().executableName == "/opt/sdkmanager")
        #expect(Self.manager().version().command().executableName == "sdkmanager")
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.list() }, ["--list"]),
            ({ @Sendable in $0.listInstalled() }, ["--list_installed"]),
            ({ @Sendable in $0.list(includeObsolete: true) }, ["--list", "--include_obsolete"]),
            ({ @Sendable in $0.list(newer: true) }, ["--list", "--newer"]),
            ({ @Sendable in $0.list(includeObsolete: true, newer: true) }, ["--list", "--include_obsolete", "--newer"]),
            ({ @Sendable in $0.install(["platform-tools", "emulator"]) }, ["platform-tools", "emulator"]),
            (
                { @Sendable in $0.install(["system-images;android-35;google_apis;arm64-v8a"], packageFiles: ["a.txt", "my list.txt"]) },
                ["--package_file=a.txt", "--package_file=my list.txt", "system-images;android-35;google_apis;arm64-v8a"]
            ),
            ({ @Sendable in $0.install([]) }, []),
            ({ @Sendable in $0.uninstall(["emulator"]) }, ["--uninstall", "emulator"]),
            (
                { @Sendable in $0.uninstall(["emulator"], packageFiles: ["old.txt"]) },
                ["--uninstall", "--package_file=old.txt", "emulator"]
            ),
            ({ @Sendable in $0.updateAll() }, ["--update"]),
            ({ @Sendable in $0.updateAll(includeObsolete: true) }, ["--update", "--include_obsolete"]),
            ({ @Sendable in $0.licenses() }, ["--licenses"]),
            ({ @Sendable in $0.version() }, ["--version"]),
        ] as [(@Sendable (SDKManager) -> SDKManager, [String])]
    )
    func operations(build: @Sendable (SDKManager) -> SDKManager, expected: [String]) {
        let command = build(Self.manager()).command()
        #expect(command.executableName == "sdkmanager")
        #expect(command.arguments == expected)
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationsReplace() {
        #expect(Self.manager().install(["emulator"]).list().command().arguments == ["--list"])
        #expect(Self.manager().list().trailingArguments(["--verbose"]).licenses().command().arguments == ["--licenses"])
    }

    // MARK: - Options

    @Test("Common options render before the operation and persist in either call order")
    func optionsPersist() {
        #expect(
            Self.manager().sdkRoot("/sdk").channel(.canary).install(["emulator"]).command().arguments == [
                "--sdk_root=/sdk", "--channel=3", "emulator",
            ])
        #expect(
            Self.manager().uninstall(["emulator"]).sdkRoot("/my sdk").command().arguments == [
                "--sdk_root=/my sdk", "--uninstall", "emulator",
            ])
        #expect(Self.manager().channel(.beta).list().licenses().command().arguments == ["--channel=1", "--licenses"])
        #expect(Self.manager().sdkRoot("/sdk").custom(["--list"]).command().arguments == ["--sdk_root=/sdk", "--list"])
        #expect(
            Self.manager().verbose().noHTTPS().proxy(SDKManagerProxy(type: .socks, host: "proxy.example.test", port: 1080))
                .sdkRoot("/sdk").channel(.stable).listInstalled().command().arguments == [
                    "--sdk_root=/sdk", "--channel=0", "--verbose", "--no_https", "--proxy=socks",
                    "--proxy_host=proxy.example.test", "--proxy_port=1080", "--list_installed",
                ])
        #expect(
            Self.manager().updateAll().proxy(SDKManagerProxy(type: .http, host: "10.0.0.1", port: 8080)).command().arguments
                == ["--proxy=http", "--proxy_host=10.0.0.1", "--proxy_port=8080", "--update"])
        #expect(Self.manager().verbose().noHTTPS().version().command().arguments == ["--version"])
    }

    @Test("version takes no common options; a later operation gets them back")
    func versionTakesNoOptions() {
        #expect(Self.manager().sdkRoot("/sdk").channel(.stable).version().command().arguments == ["--version"])
        #expect(Self.manager().version().sdkRoot("/sdk").command().arguments == ["--version"])
        #expect(Self.manager().sdkRoot("/sdk").version().list().command().arguments == ["--sdk_root=/sdk", "--list"])
    }

    @Test("Setters are idempotent and nil removes the option")
    func settersTwice() {
        #expect(Self.manager().sdkRoot("/a").sdkRoot("/b").list().command().arguments == ["--sdk_root=/b", "--list"])
        #expect(Self.manager().sdkRoot("/a").sdkRoot(nil).list().command().arguments == ["--list"])
        #expect(Self.manager().channel(.dev).channel(.dev).list().command().arguments == ["--channel=2", "--list"])
        #expect(Self.manager().channel(.dev).channel(nil).list().command().arguments == ["--list"])
        #expect(Self.manager().verbose().verbose().list().command().arguments == ["--verbose", "--list"])
        #expect(Self.manager().verbose().verbose(false).list().command().arguments == ["--list"])
        #expect(Self.manager().noHTTPS().noHTTPS().list().command().arguments == ["--no_https", "--list"])
        #expect(Self.manager().noHTTPS().noHTTPS(false).list().command().arguments == ["--list"])
        let proxy = SDKManagerProxy(type: .http, host: "h", port: 1)
        #expect(
            Self.manager().proxy(proxy).proxy(proxy).list().command().arguments == [
                "--proxy=http", "--proxy_host=h", "--proxy_port=1", "--list",
            ])
        #expect(Self.manager().proxy(proxy).proxy(nil).list().command().arguments == ["--list"])
        #expect(SDKManagerProxyType.allCases.map(\.rawValue) == ["http", "socks"])
    }

    @Test("Channels carry the ids sdkmanager documents")
    func channels() {
        #expect(SDKManagerChannel.stable.rawValue == 0)
        #expect(SDKManagerChannel.beta.rawValue == 1)
        #expect(SDKManagerChannel.dev.rawValue == 2)
        #expect(SDKManagerChannel.canary.rawValue == 3)
        #expect(SDKManagerChannel(4) == SDKManagerChannel(4))
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation; trailingArguments follow and replace")
    func escapeHatches() {
        #expect(Self.manager().custom(["--list", "--verbose"]).command().arguments == ["--list", "--verbose"])
        #expect(Self.manager().custom([]).command().arguments.isEmpty)
        #expect(Self.manager().list().trailingArguments(["--no_https"]).command().arguments == ["--list", "--no_https"])
        #expect(
            Self.manager().list().trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["--list", "-b"])
        #expect(Self.manager().list().trailingArguments([]).command().arguments == ["--list"])
    }
}
