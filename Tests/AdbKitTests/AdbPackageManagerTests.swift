import Foundation
import SwiftyShell
import Testing

@testable import AdbKit

@Suite("Adb package manager")
struct AdbPackageManagerTests {
    private static func adb() -> Adb {
        Adb(context: ShellContext(environment: [:]), executablePath: "adb")
    }

    private static let launcher = AdbIntent(
        action: "android.intent.action.MAIN", categories: ["android.intent.category.LAUNCHER"], package: "com.example.app")
    private static let launcherArguments = [
        "-a", "android.intent.action.MAIN", "-c", "android.intent.category.LAUNCHER", "-p", "com.example.app",
    ]

    @Test(
        "Every pm operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.pmListPackages() }, ["shell", "pm", "list", "packages"]),
            (
                { @Sendable in
                    $0.pmListPackages(filter: "example", options: [.thirdPartyOnly, .showVersionCode, .user("0"), .uid(10123)])
                },
                ["shell", "pm", "list", "packages", "-3", "--show-versioncode", "--user", "0", "--uid", "10123", "example"]
            ),
            ({ @Sendable in $0.pmListFeatures() }, ["shell", "pm", "list", "features"]),
            ({ @Sendable in $0.pmListInstrumentation() }, ["shell", "pm", "list", "instrumentation"]),
            (
                { @Sendable in $0.pmListInstrumentation(targetPackage: "com.example.app", showFile: true) },
                ["shell", "pm", "list", "instrumentation", "-f", "com.example.app"]
            ),
            ({ @Sendable in $0.pmListLibraries() }, ["shell", "pm", "list", "libraries"]),
            ({ @Sendable in $0.pmListLibraries(verbose: true) }, ["shell", "pm", "list", "libraries", "-v"]),
            ({ @Sendable in $0.pmListPermissionGroups() }, ["shell", "pm", "list", "permission-groups"]),
            ({ @Sendable in $0.pmListPermissions() }, ["shell", "pm", "list", "permissions"]),
            (
                { @Sendable in
                    $0.pmListPermissions(
                        group: "android.permission-group.CAMERA", organizeByGroup: true, allInformation: true, summary: true,
                        dangerousOnly: true, userVisibleOnly: true)
                },
                ["shell", "pm", "list", "permissions", "-g", "-f", "-s", "-d", "-u", "android.permission-group.CAMERA"]
            ),
            ({ @Sendable in $0.pmListUsers() }, ["shell", "pm", "list", "users"]),
            ({ @Sendable in $0.pmPath(package: "com.example.app") }, ["shell", "pm", "path", "com.example.app"]),
            (
                { @Sendable in $0.pmPath(package: "com.example.app", user: "10") },
                ["shell", "pm", "path", "--user", "10", "com.example.app"]
            ),
            ({ @Sendable in $0.pmDump(package: "com.example.app") }, ["shell", "pm", "dump", "com.example.app"]),
            ({ @Sendable in $0.pmHasFeature("android.hardware.camera") }, ["shell", "pm", "has-feature", "android.hardware.camera"]),
            (
                { @Sendable in $0.pmHasFeature("android.software.vulkan.deqp.level", version: 132_383_489) },
                ["shell", "pm", "has-feature", "android.software.vulkan.deqp.level", "132383489"]
            ),
            ({ @Sendable in $0.pmResolveActivity(launcher) }, ["shell", "pm", "resolve-activity"] + launcherArguments),
            (
                { @Sendable in $0.pmResolveActivity(launcher, brief: true, components: true, queryFlags: 65536, user: "0") },
                ["shell", "pm", "resolve-activity", "--brief", "--components", "--query-flags", "65536", "--user", "0"]
                    + launcherArguments
            ),
            (
                { @Sendable in $0.pmQueryActivities(launcher, brief: true) },
                ["shell", "pm", "query-activities", "--brief"] + launcherArguments
            ),
            (
                { @Sendable in $0.pmQueryServices(AdbIntent(action: "com.example.app.SYNC")) },
                ["shell", "pm", "query-services", "-a", "com.example.app.SYNC"]
            ),
            (
                { @Sendable in $0.pmQueryReceivers(AdbIntent(action: "android.intent.action.BOOT_COMPLETED"), components: true) },
                ["shell", "pm", "query-receivers", "--components", "-a", "android.intent.action.BOOT_COMPLETED"]
            ),
            ({ @Sendable in $0.pmUninstall(package: "com.example.app") }, ["shell", "pm", "uninstall", "com.example.app"]),
            (
                { @Sendable in
                    $0.pmUninstall(package: "com.example.app", keepData: true, user: "0", versionCode: 42, splits: ["config.xxhdpi"])
                },
                ["shell", "pm", "uninstall", "-k", "--user", "0", "--versionCode", "42", "com.example.app", "config.xxhdpi"]
            ),
            ({ @Sendable in $0.pmClear(package: "com.example.app") }, ["shell", "pm", "clear", "com.example.app"]),
            (
                { @Sendable in $0.pmClear(package: "com.example.app", user: "0", cacheOnly: true) },
                ["shell", "pm", "clear", "--user", "0", "--cache-only", "com.example.app"]
            ),
            (
                { @Sendable in $0.pmSetEnabledState(.disableUser, package: "com.example.app", user: "0") },
                ["shell", "pm", "disable-user", "--user", "0", "com.example.app"]
            ),
            (
                { @Sendable in $0.pmSetEnabledState(.enable, package: "com.example.app/.Receiver") },
                ["shell", "pm", "enable", "com.example.app/.Receiver"]
            ),
            (
                { @Sendable in $0.pmSetHomeActivity(component: "com.example.app") },
                ["shell", "pm", "set-home-activity", "com.example.app"]
            ),
            (
                { @Sendable in $0.pmSetHomeActivity(component: "com.example.app/.Home", user: "0") },
                ["shell", "pm", "set-home-activity", "--user", "0", "com.example.app/.Home"]
            ),
            (
                { @Sendable in $0.pmSetInstaller(package: "com.example.app", installer: "com.android.vending") },
                ["shell", "pm", "set-installer", "com.example.app", "com.android.vending"]
            ),
            ({ @Sendable in $0.pmUninstallSystemUpdates() }, ["shell", "pm", "uninstall-system-updates"]),
            (
                { @Sendable in $0.pmUninstallSystemUpdates(package: "com.example.system") },
                ["shell", "pm", "uninstall-system-updates", "com.example.system"]
            ),
            ({ @Sendable in $0.pmArchive(package: "com.example.app") }, ["shell", "pm", "archive", "com.example.app"]),
            (
                { @Sendable in $0.pmRequestUnarchive(package: "com.example.app", user: "0") },
                ["shell", "pm", "request-unarchive", "--user", "0", "com.example.app"]
            ),
            (
                { @Sendable in $0.pmGrantPermission(package: "com.example.app", permission: "android.permission.CAMERA") },
                ["shell", "pm", "grant", "com.example.app", "android.permission.CAMERA"]
            ),
            (
                { @Sendable in $0.pmGrantPermission(package: "com.example.app", permission: "android.permission.CAMERA", user: "10") },
                ["shell", "pm", "grant", "--user", "10", "com.example.app", "android.permission.CAMERA"]
            ),
            ({ @Sendable in $0.pmGrantAllPermissions() }, ["shell", "pm", "grant", "--all-permissions"]),
            (
                { @Sendable in $0.pmGrantAllPermissions(package: "com.example.app", user: "0") },
                ["shell", "pm", "grant", "--user", "0", "--all-permissions", "com.example.app"]
            ),
            (
                { @Sendable in $0.pmRevokePermission(package: "com.example.app", permission: "android.permission.CAMERA") },
                ["shell", "pm", "revoke", "com.example.app", "android.permission.CAMERA"]
            ),
            (
                { @Sendable in
                    $0.pmSetPermissionFlags(
                        package: "com.example.app", permission: "android.permission.CAMERA", flags: [.userSet, .userFixed])
                },
                ["shell", "pm", "set-permission-flags", "com.example.app", "android.permission.CAMERA", "user-set", "user-fixed"]
            ),
            (
                { @Sendable in
                    $0.pmClearPermissionFlags(
                        package: "com.example.app", permission: "android.permission.CAMERA", flags: [.userFixed], user: "0")
                },
                ["shell", "pm", "clear-permission-flags", "--user", "0", "com.example.app", "android.permission.CAMERA", "user-fixed"]
            ),
            ({ @Sendable in $0.pmResetPermissions() }, ["shell", "pm", "reset-permissions"]),
            ({ @Sendable in $0.pmCreateUser(name: "Tester") }, ["shell", "pm", "create-user", "Tester"]),
            (
                { @Sendable in
                    $0.pmCreateUser(name: "Work", userType: .managed, profileOf: 0, ephemeral: true, forTesting: true, preCreateOnly: true)
                },
                [
                    "shell", "pm", "create-user", "--profileOf", "0", "--managed", "--ephemeral", "--for-testing", "--pre-create-only",
                    "Work",
                ]
            ),
            (
                { @Sendable in $0.pmCreateUser(name: "Clone", userType: AdbUserType("android.os.usertype.profile.CLONE")) },
                ["shell", "pm", "create-user", "--user-type", "android.os.usertype.profile.CLONE", "Clone"]
            ),
            ({ @Sendable in $0.pmRemoveUser(10) }, ["shell", "pm", "remove-user", "10"]),
            ({ @Sendable in $0.pmRemoveUser(10, mode: .wait) }, ["shell", "pm", "remove-user", "--wait", "10"]),
            ({ @Sendable in $0.pmCompile(package: nil) }, ["shell", "pm", "compile", "-a"]),
            (
                { @Sendable in $0.pmCompile(package: "com.example.app", options: [.force, .compilerFilter(.speedProfile)]) },
                ["shell", "pm", "compile", "-f", "-m", "speed-profile", "com.example.app"]
            ),
            (
                { @Sendable in $0.pmCompile(package: "com.example.app", options: [.reset]) },
                ["shell", "pm", "compile", "--reset", "com.example.app"]
            ),
            ({ @Sendable in $0.pmGetAppLinks() }, ["shell", "pm", "get-app-links"]),
            (
                { @Sendable in $0.pmGetAppLinks(package: "com.example.app", user: "0") },
                ["shell", "pm", "get-app-links", "--user", "0", "com.example.app"]
            ),
            ({ @Sendable in $0.pmResetAppLinks(package: "all") }, ["shell", "pm", "reset-app-links", "all"]),
            (
                { @Sendable in $0.pmVerifyAppLinks(package: "com.example.app", reVerify: true) },
                ["shell", "pm", "verify-app-links", "--re-verify", "com.example.app"]
            ),
            (
                { @Sendable in $0.pmSetAppLinks(state: .approved, domains: ["example.com", "www.example.com"], package: "com.example.app")
                },
                ["shell", "pm", "set-app-links", "--package", "com.example.app", "STATE_APPROVED", "example.com", "www.example.com"]
            ),
            (
                { @Sendable in $0.pmSetAppLinks(state: .noResponse, domains: ["all"]) },
                ["shell", "pm", "set-app-links", "STATE_NO_RESPONSE", "all"]
            ),
            (
                { @Sendable in
                    $0.pmSetAppLinksUserSelection(user: "0", enabled: true, domains: ["example.com"], package: "com.example.app")
                },
                ["shell", "pm", "set-app-links-user-selection", "--user", "0", "--package", "com.example.app", "true", "example.com"]
            ),
            (
                { @Sendable in $0.pmSetAppLinksAllowed(user: "0", allowed: false, package: "com.example.app") },
                ["shell", "pm", "set-app-links-allowed", "--user", "0", "--package", "com.example.app", "false"]
            ),
            (
                { @Sendable in $0.pmSetAppLinksAllowed(user: "0", allowed: true) },
                ["shell", "pm", "set-app-links-allowed", "--user", "0", "true"]
            ),
            ({ @Sendable in $0.pmGetAppLinkOwners() }, ["shell", "pm", "get-app-link-owners"]),
            (
                { @Sendable in $0.pmGetAppLinkOwners(domains: ["example.com"], user: "0", package: "all") },
                ["shell", "pm", "get-app-link-owners", "--user", "0", "--package", "all", "example.com"]
            ),
        ] as [(@Sendable (Adb) -> Adb, [String])]
    )
    func operations(build: @Sendable (Adb) -> Adb, expected: [String]) {
        let command = build(Self.adb()).command()
        #expect(command.executableName == "adb")
        #expect(command.arguments == expected)
    }

    @Test("pm operations quote values for the device shell")
    func quoting() {
        #expect(Self.adb().pmCreateUser(name: "Test User").command().arguments == ["shell", "pm", "create-user", "'Test User'"])
        #expect(
            Self.adb().pmCompile(package: "com.example.app", options: [.split("")]).command().arguments == [
                "shell", "pm", "compile", "--split", "''", "com.example.app",
            ])
    }

    @Test(
        "List-packages options render their documented flags",
        arguments: [
            (AdbListPackagesOption.showFile, ["-f"]),
            (.all, ["-a"]),
            (.disabledOnly, ["-d"]),
            (.enabledOnly, ["-e"]),
            (.systemOnly, ["-s"]),
            (.thirdPartyOnly, ["-3"]),
            (.showInstaller, ["-i"]),
            (.showUID, ["-U"]),
            (.includeUninstalled, ["-u"]),
            (.showVersionCode, ["--show-versioncode"]),
            (.apexOnly, ["--apex-only"]),
            (.factoryOnly, ["--factory-only"]),
            (.uid(1000), ["--uid", "1000"]),
            (.user("current"), ["--user", "current"]),
            (.matchLibraries, ["--match-libraries"]),
            (AdbListPackagesOption("-q"), ["-q"]),
        ] as [(AdbListPackagesOption, [String])]
    )
    func listPackagesOptions(option: AdbListPackagesOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test(
        "Compile options render their documented flags",
        arguments: [
            (AdbCompileOption.reason(.backgroundDexopt), ["-r", "bg-dexopt"]),
            (.compilerFilter(.verify), ["-m", "verify"]),
            (.compilerFilter(AdbCompilerFilter("everything")), ["-m", "everything"]),
            (.priority(.interactiveFast), ["-p", "PRIORITY_INTERACTIVE_FAST"]),
            (.force, ["-f"]),
            (.reset, ["--reset"]),
            (.verbose, ["-v"]),
            (.forceMergeProfile, ["--force-merge-profile"]),
            (.primaryDex, ["--primary-dex"]),
            (.secondaryDex, ["--secondary-dex"]),
            (.includeDependencies, ["--include-dependencies"]),
            (.full, ["--full"]),
            (.split("feature"), ["--split", "feature"]),
            (AdbCompileOption("--some-flag"), ["--some-flag"]),
        ] as [(AdbCompileOption, [String])]
    )
    func compileOptions(option: AdbCompileOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test("Package manager value sets carry pm's spellings")
    func valueSets() {
        #expect(AdbCompilerFilter.speed.rawValue == "speed")
        #expect(AdbCompilerFilter.speedProfile.rawValue == "speed-profile")
        let reasons: [AdbCompilationReason] = [
            .firstBoot, .bootAfterOTA, .bootAfterMainlineUpdate, .install, .backgroundDexopt, .commandLine,
        ]
        #expect(
            reasons.map(\.rawValue) == [
                "first-boot", "boot-after-ota", "boot-after-mainline-update", "install", "bg-dexopt", "cmdline",
            ])
        let priorities: [AdbCompilationPriority] = [.boot, .interactiveFast, .interactive, .background]
        #expect(
            priorities.map(\.rawValue) == [
                "PRIORITY_BOOT", "PRIORITY_INTERACTIVE_FAST", "PRIORITY_INTERACTIVE", "PRIORITY_BACKGROUND",
            ])
        #expect(
            AdbPackageEnabledState.allCases.map(\.rawValue) == [
                "enable", "disable", "disable-user", "disable-until-used", "default-state",
            ])
        #expect(
            AdbPermissionFlag.allCases.map(\.rawValue) == [
                "review-required", "revoked-compat", "revoke-when-requested", "user-fixed", "user-set",
            ])
        #expect(AdbUserType.managed.arguments == ["--managed"])
        #expect(AdbUserType.restricted.arguments == ["--restricted"])
        #expect(AdbUserType.guest.arguments == ["--guest"])
        #expect(AdbRemoveUserMode.allCases.map(\.rawValue) == ["--set-ephemeral-if-in-use", "--wait"])
        #expect(
            AdbAppLinkState.allCases.map(\.rawValue) == ["STATE_NO_RESPONSE", "STATE_SUCCESS", "STATE_APPROVED", "STATE_DENIED"])
    }
}
