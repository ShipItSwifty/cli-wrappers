import Foundation
import SwiftyShell
import Testing

@testable import DeviceCtlKit

/// A hermetic `xcrun devicectl`, so `arguments` start with `devicectl` as the real run below expects.
private func xcrunDeviceCtl() -> DeviceCtl {
    DeviceCtl(context: ShellContext(environment: [:]))
}

/// A device name no CoreDevice knows, so a real devicectl run fails at device lookup after parsing.
private let missingDevice = "devicectl-grammar-check-no-such-device"

/// One devicectl leaf command and the wrapper call that builds it.
private struct CatalogEntry {
    /// The command path as `devicectl help` lists it.
    let leaf: String
    let ctl: DeviceCtl
    /// Whether devicectl resolves a device before doing anything, so running it against ``missingDevice`` is harmless.
    let resolvesDevice: Bool
}

private func entry(_ leaf: String, _ ctl: DeviceCtl, resolvesDevice: Bool = true) -> CatalogEntry {
    CatalogEntry(leaf: leaf, ctl: ctl, resolvesDevice: resolvesDevice)
}

/// Every leaf command of `devicectl` 699.4.
private let catalog: [CatalogEntry] = {
    let d = missingDevice
    let domain = DeviceCtlFileDomain.temporary("grammar")
    return [
        entry("device appResize observe", xcrunDeviceCtl().observeAppResize(device: d)),
        entry("device appResize set", xcrunDeviceCtl().setAppResize(device: d, preferredSize: "800x600", cornerRadius: 4)),
        entry("device appResize start", xcrunDeviceCtl().startAppResize(device: d, preferredSize: "800x600", cornerRadius: 4)),
        entry(
            "device capture screenrecording",
            xcrunDeviceCtl().screenRecord(
                device: d, destination: "/tmp/x.mp4", displayUniqueID: "U", codec: .hevc, maskPolicy: .black, duration: 1,
                wakeDisplay: false)),
        entry("device capture screenshot", xcrunDeviceCtl().screenshot(device: d, destination: "/tmp/x.png", displayUniqueID: "U")),
        entry(
            "device copy from",
            xcrunDeviceCtl().copyFromDevice(
                device: d, source: "a", domain: domain, destination: "/tmp/x", options: .init(user: "mobile", removeExistingContent: false))
        ),
        entry(
            "device copy to",
            xcrunDeviceCtl().copyToDevice(
                device: d, sources: ["/tmp/a", "/tmp/b"], domain: domain, destination: "x",
                options: .init(user: "mobile", removeExistingContent: true))),
        entry(
            "device info appIcon",
            xcrunDeviceCtl().appIcon(
                device: d, app: .bundleID("com.example.app"), allowPlaceholder: true, width: 60, height: 60, scale: 2,
                destination: "/tmp/i.png")),
        entry("device info appResize", xcrunDeviceCtl().appResizeInfo(device: d)),
        entry("device info appearance", xcrunDeviceCtl().appearanceInfo(device: d)),
        entry(
            "device info apps",
            xcrunDeviceCtl().apps(
                device: d, bundleID: "b",
                options: .init(
                    includeAppClips: true, includeRemovableApps: false, includeDefaultApps: true, requireContainerAccess: true,
                    includeAppGroupIdentifiers: true, includeContainerPaths: true, includeAllApps: true),
                filter: .init(
                    search: "s", filter: "name = 'x'", sortBy: "Name",
                    columns: .init(columns: ["*"], hideDefaultColumns: true, hideHeaders: true)))),
        entry("device info audio", xcrunDeviceCtl().audioInfo(device: d)),
        entry("device info authListing", xcrunDeviceCtl().authListing(device: d)),
        entry("device info ddiServices", xcrunDeviceCtl().ddiServices(device: d, autoMountDDIs: false)),
        entry("device info details", xcrunDeviceCtl().details(device: d)),
        entry("device info displays", xcrunDeviceCtl().displays(device: d, stream: true)),
        entry(
            "device info files",
            xcrunDeviceCtl().files(
                device: d, domain: domain, username: "mobile", subdirectory: "x", recurse: false, filter: .init(search: "s"))),
        entry("device info lockState", xcrunDeviceCtl().lockState(device: d)),
        entry("device info mountpoint", xcrunDeviceCtl().mountpoint(device: d)),
        entry("device info processes", xcrunDeviceCtl().processes(device: d, filter: .init(search: "s"))),
        entry("device info standby", xcrunDeviceCtl().standbyInfo(device: d)),
        entry("device info voiceover", xcrunDeviceCtl().voiceOverInfo(device: d)),
        entry(
            "device install app",
            xcrunDeviceCtl().install(
                device: d, path: "/tmp/-A.app", columns: .init(columns: ["*"], hideDefaultColumns: true, hideHeaders: true))),
        entry("device notification observe", xcrunDeviceCtl().observeNotifications(device: d, names: ["a", "b"], sessionTimeout: 5)),
        entry("device notification post", xcrunDeviceCtl().postNotifications(device: d, names: ["a", "b"])),
        entry("device orientation get", xcrunDeviceCtl().orientation(device: d)),
        entry("device orientation rotate", xcrunDeviceCtl().rotate(device: d, .left)),
        entry("device orientation set", xcrunDeviceCtl().setOrientation(device: d, .portraitUpsideDown)),
        entry("device pairings list", xcrunDeviceCtl().listPairings(device: d, filter: .init(search: "s"))),
        entry("device pairings pair", xcrunDeviceCtl().pairWatches(phone: d, watches: [d, d])),
        entry("device pairings set-active", xcrunDeviceCtl().setActivePairing(phone: d, watch: d)),
        entry("device pairings unpair", xcrunDeviceCtl().unpairWatches(phone: d, watches: [d])),
        entry(
            "device pasteboard copy",
            xcrunDeviceCtl().pasteboardCopy(device: d, type: "public.png", files: ["/tmp/a", "/tmp/b"], devicePasteboard: "general")),
        entry("device pasteboard info", xcrunDeviceCtl().pasteboardInfo(device: d, devicePasteboard: "general")),
        entry("device pasteboard monitor", xcrunDeviceCtl().pasteboardMonitor(device: d, sessionTimeout: 5, devicePasteboard: "general")),
        entry(
            "device pasteboard paste", xcrunDeviceCtl().pasteboardPaste(device: d, type: "public.png", item: 0, devicePasteboard: "general")
        ),
        entry(
            "device pasteboard sync-with-host",
            xcrunDeviceCtl().pasteboardSyncWithHost(
                device: d,
                options: .init(
                    sessionTimeout: 5, devicePasteboard: "general", hostPasteboard: "general", dataPolicy: .allResolved,
                    dataPolicyFromDevice: .allPromised, dataPolicyToDevice: .matchSource, dataThresholdBytes: 8))),
        entry(
            "device pasteboard transfer from",
            xcrunDeviceCtl().pasteboardTransferFromDevice(
                device: d,
                options: .init(dataPolicy: .promiseSecondary, dataThresholdBytes: 8, devicePasteboard: "general", hostPasteboard: "general")
            )),
        entry(
            "device pasteboard transfer to",
            xcrunDeviceCtl().pasteboardTransferToDevice(
                device: d,
                options: .init(dataPolicy: .thresholdData, dataThresholdBytes: 8, devicePasteboard: "general", hostPasteboard: "general"))),
        entry("device process awaitTermination", xcrunDeviceCtl().awaitTermination(device: d, pid: 1)),
        entry(
            "device process launch",
            xcrunDeviceCtl().launch(
                device: d, bundleID: "com.example.app", terminateExisting: true, console: true, startStopped: true, environment: ["K": "V"],
                payloadURL: "app://x",
                options: .init(
                    user: "501", workingDirectory: "/tmp", architecture: "arm64", activate: false, display: "U", sanitizer: .asan,
                    ubsanEnabled: true, backgroundContentFetchingEnabled: true), arguments: ["-v", "--timeout", "x"])),
        entry(
            "device process openURL",
            xcrunDeviceCtl().openURL(
                device: d, url: "exampleapp://x", options: .init(activate: false, terminateExisting: true, display: "U"))),
        entry("device process resume", xcrunDeviceCtl().resume(device: d, pid: 1)),
        entry("device process sendMemoryWarning", xcrunDeviceCtl().sendMemoryWarning(device: d, pid: 1)),
        entry("device process signal", xcrunDeviceCtl().signal(device: d, pid: 1, signal: .sigusr1)),
        entry("device process suspend", xcrunDeviceCtl().suspend(device: d, pid: 1)),
        entry("device process terminate", xcrunDeviceCtl().terminate(device: d, pid: 1, kill: true, wait: true, waitTimeout: 5)),
        entry(
            "device profile install",
            xcrunDeviceCtl().installProfiles(device: d, paths: ["/tmp/a.mobileprovision"], type: .provisioning, replaceExisting: false)),
        entry("device profile list", xcrunDeviceCtl().listProfiles(device: d, type: .configuration, filter: .init(search: "s"))),
        entry(
            "device profile remove", xcrunDeviceCtl().removeProfiles(device: d, identifiers: ["U"], type: .provisioning, forceRemoval: true)
        ),
        entry(
            "device profile validate",
            xcrunDeviceCtl().validateProfiles(["/tmp/devicectl-grammar-check-missing.mobileprovision"], type: .provisioning),
            resolvesDevice: false),
        entry("device reboot", xcrunDeviceCtl().reboot(device: d, style: .userspace, waitForDevice: true)),
        entry("device rename", xcrunDeviceCtl().rename(device: d, name: "x")),
        entry(
            "device settings appearance",
            xcrunDeviceCtl().appearance(
                device: d,
                .init(
                    mode: .dark, lookAndFeel: .tinted, textSize: .accessibilityExtraLarge, largerAccessibilitySizes: true,
                    increaseContrast: true,
                    reduceMotion: true, reduceTransparency: true, showBorders: true, liquidGlassOpacity: 0.5, colorFilter: true,
                    colorFilterType: .tritanopia, colorFilterIntensity: 0.5))),
        entry(
            "device settings audio",
            xcrunDeviceCtl().audio(device: d, outputDevice: "systemDefault", inputDevice: "systemDefault", volume: 10)),
        entry("device settings biometrics", xcrunDeviceCtl().biometrics(device: d, .enable)),
        entry("device settings reset", xcrunDeviceCtl().resetDevice(device: d)),
        entry("device settings standby", xcrunDeviceCtl().standby(device: d, .show, duration: 1)),
        entry("device settings voiceover", xcrunDeviceCtl().voiceOver(device: d, enabled: true)),
        entry("device simulate biometrics", xcrunDeviceCtl().simulateBiometrics(device: d, .failure)),
        entry("device simulate location clear", xcrunDeviceCtl().clearSimulatedLocation(device: d)),
        entry("device simulate location coordinate", xcrunDeviceCtl().simulateLocation(device: d, latitude: -33.86, longitude: -122.03)),
        entry("device simulate location list", xcrunDeviceCtl().listLocationScenarios(device: d)),
        entry(
            "device simulate location route",
            xcrunDeviceCtl().simulateLocationRoute(
                device: d,
                .waypoints(
                    [.init(latitude: -33.8, longitude: 151.2), .init(latitude: 3, longitude: -4)], pacing: .interval(seconds: 2), speed: 5))
        ),
        entry("device simulate shake", xcrunDeviceCtl().simulateShake(device: d)),
        entry("device simulate location scenario", xcrunDeviceCtl().simulateLocationScenario(device: d, scenario: "City Run")),
        entry("device simulate statusBar clear", xcrunDeviceCtl().clearStatusBar(device: d)),
        entry(
            "device simulate statusBar override",
            xcrunDeviceCtl().overrideStatusBar(
                device: d,
                .init(
                    time: "9:41", dataNetwork: .fiveGUWB, wifiMode: .active, wifiStrength: 3, cellularMode: .active, cellularStrength: 5,
                    batteryState: .charging, batteryLevel: 80, batteryFailingToCharge: true))),
        entry("device simulate statusBar preset", xcrunDeviceCtl().applyStatusBarPreset(device: d, .noService)),
        entry("device simulate statusBar show", xcrunDeviceCtl().showStatusBar(device: d)),
        entry("device sysdiagnose", xcrunDeviceCtl().sysdiagnose(device: d, destination: "/tmp/x", gatherFullLogs: true, dryRunOnly: true)),
        entry("device uninstall app", xcrunDeviceCtl().uninstall(device: d, bundleID: "com.example.app")),
        entry("list audioDevices", xcrunDeviceCtl().listAudioDevices(), resolvesDevice: false),
        entry(
            "list devices",
            xcrunDeviceCtl().listDevices(
                filter: .init(search: "zzz-no-match", sortBy: "Name", columns: .init(columns: ["*"], hideHeaders: true))),
            resolvesDevice: false),
        entry("list plugins", xcrunDeviceCtl().listPlugins(), resolvesDevice: false),
        entry("list preferredDDI", xcrunDeviceCtl().listPreferredDDI(platform: "iOS"), resolvesDevice: false),
        entry("manage ddis clean", xcrunDeviceCtl().manageDDIsClean(), resolvesDevice: false),
        entry(
            "manage ddis update",
            xcrunDeviceCtl().manageDDIsUpdate(sourceDirectories: ["/tmp"], clean: false, includeCoreDevice: false, includeXcode: false),
            resolvesDevice: false),
        entry("manage loggingProfile register", xcrunDeviceCtl().registerLoggingProfile(), resolvesDevice: false),
        entry(
            "manage pair",
            xcrunDeviceCtl().pairDevice(device: d, columns: .init(columns: ["*"], hideDefaultColumns: true, hideHeaders: true))),
        entry(
            "manage unpair",
            xcrunDeviceCtl().unpairDevice(device: d, columns: .init(columns: ["*"], hideDefaultColumns: true, hideHeaders: true))),
        entry(
            "diagnose",
            xcrunDeviceCtl().diagnose(
                devices: [d, d], finder: false, keepTempDirectory: true, archiveDestination: "/tmp/x.zip", archive: false,
                includeHostSysdiagnose: false),
            resolvesDevice: false),
    ]
}()

/// Commands that change the host or run for a long time even without a device, so the real-tool
/// run skips them. Their argv is covered by the unit tests.
private let neverRunLeaves: Set<String> = ["manage ddis clean", "manage ddis update", "manage loggingProfile register", "diagnose"]

/// The leaf commands in `devicectl help` for devicectl 699.4, kept as a literal so a typo in the
/// catalogue or a command missing from the wrapper fails a test that needs no Xcode.
private let knownLeaves: Set<String> = [
    "device appResize observe", "device appResize set", "device appResize start", "device capture screenrecording",
    "device capture screenshot", "device copy from", "device copy to", "device info appIcon", "device info appResize",
    "device info appearance", "device info apps", "device info audio", "device info authListing", "device info ddiServices",
    "device info details", "device info displays", "device info files", "device info lockState", "device info mountpoint",
    "device info processes", "device info standby", "device info voiceover", "device install app", "device notification observe",
    "device notification post", "device orientation get", "device orientation rotate", "device orientation set",
    "device pairings list", "device pairings pair", "device pairings set-active", "device pairings unpair", "device pasteboard copy",
    "device pasteboard info", "device pasteboard monitor", "device pasteboard paste", "device pasteboard sync-with-host",
    "device pasteboard transfer from", "device pasteboard transfer to", "device process awaitTermination", "device process launch",
    "device process openURL", "device process resume", "device process sendMemoryWarning", "device process signal",
    "device process suspend", "device process terminate", "device profile install", "device profile list", "device profile remove",
    "device profile validate", "device reboot", "device rename", "device settings appearance", "device settings audio",
    "device settings biometrics", "device settings reset", "device settings standby", "device settings voiceover",
    "device simulate biometrics", "device simulate location clear", "device simulate location coordinate",
    "device simulate location list", "device simulate location route", "device simulate location scenario", "device simulate shake",
    "device simulate statusBar clear", "device simulate statusBar override", "device simulate statusBar preset",
    "device simulate statusBar show", "device sysdiagnose", "device uninstall app", "list audioDevices", "list devices", "list plugins",
    "list preferredDDI", "manage ddis clean", "manage ddis update", "manage loggingProfile register", "manage pair", "manage unpair",
    "diagnose",
]

@Suite("DeviceCtl command catalog")
struct DeviceCtlCatalogTests {
    @Test("The wrapper models every devicectl leaf command exactly once")
    func coversEveryLeaf() {
        let leaves = catalog.map(\.leaf)
        #expect(Set(leaves) == knownLeaves)
        #expect(leaves.count == knownLeaves.count)
        #expect(knownLeaves.count == 82)
    }

    @Test("Each wrapper call starts with its leaf command path")
    func argvStartsWithLeaf() {
        for entry in catalog {
            let path = entry.leaf.split(separator: " ").map(String.init)
            let arguments = entry.ctl.command().arguments
            #expect(Array(arguments.dropFirst().prefix(path.count)) == path, "\(entry.leaf)")
        }
    }

    @Test(
        "Real devicectl parses every device-addressed command and fails only at device lookup",
        .enabled(if: ProcessInfo.processInfo.environment["DEVICECTL_GRAMMAR_TESTS"] != nil))
    func realToolAcceptsGrammar() throws {
        for entry in catalog where (entry.resolvesDevice || entry.leaf == "device profile validate") && !neverRunLeaves.contains(entry.leaf)
        {
            let result = try run(entry.ctl.deviceTimeout(seconds: 20))
            let output = result.stdout + result.stderr
            #expect(result.status != 0, "\(entry.leaf) unexpectedly succeeded")
            let usageError = output.contains("Usage:") || output.contains("Error: ") && output.contains("Help:")
            #expect(!usageError, "\(entry.leaf) was rejected as a usage error: \(output)")
            #expect(
                output.contains("not found") || output.contains("No such file") || output.contains("does not exist")
                    || output.contains("error 1000"),
                "\(entry.leaf) did not fail at lookup: \(output)")
        }
    }

    @Test(
        "Real devicectl parses the host commands that are safe to run",
        .enabled(if: ProcessInfo.processInfo.environment["DEVICECTL_GRAMMAR_TESTS"] != nil))
    func realToolAcceptsHostGrammar() throws {
        for entry in catalog where !entry.resolvesDevice && !neverRunLeaves.contains(entry.leaf) && entry.leaf.hasPrefix("list ") {
            let result = try run(entry.ctl.deviceTimeout(seconds: 30))
            #expect(result.status == 0, "\(entry.leaf) failed: \(result.stdout + result.stderr)")
        }
    }

    private func run(_ ctl: DeviceCtl) throws -> (status: Int32, stdout: String, stderr: String) {
        let command = ctl.command()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        process.arguments = command.arguments
        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError = err
        try process.run()
        let stdoutData = out.fileHandleForReading.readDataToEndOfFile()
        let stderrData = err.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: stdoutData, as: UTF8.self), String(decoding: stderrData, as: UTF8.self))
    }
}

#if os(macOS)
@Suite(.enabled(if: ProcessInfo.processInfo.environment["XCODE_CLI_SMOKE_TESTS"] == "1"))
struct DeviceCtlCLISmokeTests {
    @Test func devicectlListsDevicesAsJSON() async throws {
        let output = try await DeviceCtl(launcher: .xcrun(path: "/usr/bin/xcrun"))
            .listDevices().jsonOutput().deviceTimeout(seconds: 20).timeout(.seconds(30)).run()
        let json = try JSONSerialization.jsonObject(with: output.stdoutData)
        let result = try #require((json as? [String: Any])?["result"] as? [String: Any])
        #expect(result["devices"] is [[String: Any]])
    }
}
#endif
