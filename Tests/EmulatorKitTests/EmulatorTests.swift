import SwiftyShell
import Testing

@testable import EmulatorKit

@Suite("Emulator")
struct EmulatorTests {
    private static func emulator() -> Emulator {
        Emulator(context: ShellContext(environment: [:]), executablePath: "emulator")
    }

    // MARK: - Executable

    @Test("The bare default resolves from ANDROID_HOME, then ANDROID_SDK_ROOT, then PATH")
    func executableResolution() {
        let exists: (String) -> Bool = { $0 == "/sdk-root/emulator/emulator" }
        #expect(
            Emulator.resolveExecutable(environment: ["ANDROID_SDK_ROOT": "/sdk-root"], fileExists: exists)
                == "/sdk-root/emulator/emulator")
        #expect(
            Emulator.resolveExecutable(
                environment: ["ANDROID_HOME": "/missing", "ANDROID_SDK_ROOT": "/sdk-root"], fileExists: exists)
                == "/sdk-root/emulator/emulator")
        #expect(Emulator.resolveExecutable(environment: [:], fileExists: exists) == "emulator")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        let exists: (String) -> Bool = { _ in true }
        #expect(
            Emulator.resolveExecutable("/custom/emulator", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/custom/emulator")
        let context = ShellContext(environment: ["ANDROID_HOME": "/sdk"])
        #expect(Emulator(context: context, executablePath: "/custom/emulator").listAVDs().command().executableName == "/custom/emulator")
        #expect(Self.emulator().listAVDs().command().executableName == "emulator")
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.start(avd: "Pixel_8") }, ["-avd", "Pixel_8"]),
            (
                { @Sendable in
                    $0.start(
                        avd: "Pixel_8", noWindow: true, noAudio: true, noBootAnim: true, gpu: .swiftshader,
                        snapshot: .disabled, wipeData: true, readOnly: true, port: 5560)
                },
                [
                    "-avd", "Pixel_8", "-no-window", "-no-audio", "-no-boot-anim", "-gpu", "swiftshader", "-no-snapshot",
                    "-wipe-data", "-read-only", "-port", "5560",
                ]
            ),
            ({ @Sendable in $0.start(avd: "Pixel_8", noWindow: true) }, ["-avd", "Pixel_8", "-no-window"]),
            ({ @Sendable in $0.start(avd: "Pixel_8", snapshot: .loadOnly) }, ["-avd", "Pixel_8", "-no-snapshot-save"]),
            ({ @Sendable in $0.start(avd: "Pixel_8", snapshot: .saveOnly) }, ["-avd", "Pixel_8", "-no-snapshot-load"]),
            (
                { @Sendable in $0.start(avd: "Pixel_8", gpu: EmulatorGPU("swiftshader_indirect")) },
                ["-avd", "Pixel_8", "-gpu", "swiftshader_indirect"]
            ),
            ({ @Sendable in $0.start(avd: "Pixel 8 API 35") }, ["-avd", "Pixel 8 API 35"]),
            ({ @Sendable in $0.start(avd: "-odd") }, ["-avd", "-odd"]),
            ({ @Sendable in $0.listAVDs() }, ["-list-avds"]),
            ({ @Sendable in $0.version() }, ["-version"]),
            (
                { @Sendable in $0.start(avd: "Pixel_8", qemuArguments: ["-d", "guest_errors"]) },
                ["-avd", "Pixel_8", "-qemu", "-d", "guest_errors"]
            ),
            ({ @Sendable in $0.start(avd: "Pixel_8", qemuArguments: []) }, ["-avd", "Pixel_8"]),
            ({ @Sendable in $0.listSnapshots(avd: "Pixel_8") }, ["-avd", "Pixel_8", "-snapshot-list"]),
            ({ @Sendable in $0.listWebcams(avd: "Pixel_8") }, ["-avd", "Pixel_8", "-webcam-list"]),
            (
                { @Sendable in $0.checkSnapshotLoadable(avd: "Pixel_8", snapshot: "/tmp/snap shot.tar") },
                ["-avd", "Pixel_8", "-check-snapshot-loadable", "/tmp/snap shot.tar"]
            ),
            ({ @Sendable in $0.help() }, ["-help"]),
            ({ @Sendable in $0.help(.all) }, ["-help-all"]),
            ({ @Sendable in $0.help(.diskImages) }, ["-help-disk-images"]),
            ({ @Sendable in $0.help(EmulatorHelpTopic("gpu")) }, ["-help-gpu"]),
            ({ @Sendable in $0.qemuHelp() }, ["-qemu", "-h"]),
        ] as [(@Sendable (Emulator) -> Emulator, [String])]
    )
    func operations(build: @Sendable (Emulator) -> Emulator, expected: [String]) {
        let command = build(Self.emulator()).command()
        #expect(command.executableName == "emulator")
        #expect(command.arguments == expected)
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationsReplace() {
        #expect(Self.emulator().start(avd: "Pixel_8", noWindow: true).listAVDs().command().arguments == ["-list-avds"])
        #expect(
            Self.emulator().start(avd: "Pixel_8").trailingArguments(["-memory", "4096"]).listAVDs().command().arguments
                == ["-list-avds"])
    }

    // MARK: - Options

    @Test("Options render after the operation and persist across AVD operations in either order")
    func optionsPersist() {
        let configured = Self.emulator().options([.memory(megabytes: 4096), .cores(4)])
        #expect(
            configured.start(avd: "Pixel_8", noWindow: true).command().arguments
                == ["-avd", "Pixel_8", "-no-window", "-memory", "4096", "-cores", "4"])
        #expect(
            Self.emulator().start(avd: "Pixel_8").option(.netfast).command().arguments == ["-avd", "Pixel_8", "-netfast"])
        #expect(
            configured.start(avd: "Pixel_8").listSnapshots(avd: "Tablet").command().arguments
                == ["-avd", "Tablet", "-snapshot-list", "-memory", "4096", "-cores", "4"])
        #expect(
            configured.listWebcams(avd: "P").command().arguments == ["-avd", "P", "-webcam-list", "-memory", "4096", "-cores", "4"])
        #expect(
            configured.checkSnapshotLoadable(avd: "P", snapshot: "s").command().arguments
                == ["-avd", "P", "-check-snapshot-loadable", "s", "-memory", "4096", "-cores", "4"])
    }

    @Test(
        "Options do not reach operations that take no AVD",
        arguments: [
            ({ @Sendable in $0.listAVDs() }, ["-list-avds"]),
            ({ @Sendable in $0.version() }, ["-version"]),
            ({ @Sendable in $0.help(.debugTags) }, ["-help-debug-tags"]),
            ({ @Sendable in $0.qemuHelp() }, ["-qemu", "-h"]),
            ({ @Sendable in $0.custom(["-accel-check"]) }, ["-accel-check"]),
        ] as [(@Sendable (Emulator) -> Emulator, [String])]
    )
    func optionsSkipStandaloneOperations(build: @Sendable (Emulator) -> Emulator, expected: [String]) {
        let configured = Self.emulator().options([.memory(megabytes: 2048), .prop("a", "b")])
        #expect(build(configured).command().arguments == expected)
        #expect(build(configured).start(avd: "P").command().arguments == ["-avd", "P", "-memory", "2048", "-prop", "a=b"])
    }

    @Test("Repeatable options append in order; an empty list adds nothing")
    func optionsAppend() {
        #expect(
            Self.emulator().option(.prop("a", "1")).option(.prop("b", "2")).options([]).start(avd: "P").command().arguments
                == ["-avd", "P", "-prop", "a=1", "-prop", "b=2"])
        #expect(
            Self.emulator().options([.unixPipe("/tmp/a"), .unixPipe("/tmp/b")]).start(avd: "P").command().arguments
                == ["-avd", "P", "-unix-pipe", "/tmp/a", "-unix-pipe", "/tmp/b"])
    }

    @Test("Trailing arguments follow the options and precede -qemu")
    func trailingBeforeQemu() {
        #expect(
            Self.emulator().option(.netfast).start(avd: "P", qemuArguments: ["-m", "2048"]).trailingArguments(["-x"]).command()
                .arguments == ["-avd", "P", "-netfast", "-x", "-qemu", "-m", "2048"])
        #expect(
            Self.emulator().start(avd: "P", qemuArguments: ["-m", "2048"]).listAVDs().command().arguments == ["-list-avds"])
    }

    @Test(
        "Every option renders the flag emulator -help documents",
        arguments: [
            (EmulatorOption.sysdir("/s"), ["-sysdir", "/s"]),
            (.system("/s.img"), ["-system", "/s.img"]),
            (.vendor("/v.img"), ["-vendor", "/v.img"]),
            (.writableSystem, ["-writable-system"]),
            (.datadir("/d"), ["-datadir", "/d"]),
            (.kernel("/k"), ["-kernel", "/k"]),
            (.ramdisk("/r"), ["-ramdisk", "/r"]),
            (.initdata("/i"), ["-initdata", "/i"]),
            (.data("/d.img"), ["-data", "/d.img"]),
            (.encryptionKey("/e"), ["-encryption-key", "/e"]),
            (.partitionSize(megabytes: 2048), ["-partition-size", "2048"]),
            (.cache("/c"), ["-cache", "/c"]),
            (.cacheSize(megabytes: 66), ["-cache-size", "66"]),
            (.noCache, ["-no-cache"]),
            (.sdcard("/sd.img"), ["-sdcard", "/sd.img"]),
            (.qcow2ForUserdata, ["-qcow2-for-userdata"]),
            (.qemuTopDir("/q"), ["-qemu-top-dir", "/q"]),
            (.skindir("/skins"), ["-skindir", "/skins"]),
            (.skin("320x480"), ["-skin", "320x480"]),
            (.charmap("/k.kcm"), ["-charmap", "/k.kcm"]),
            (.snapshot("clean"), ["-snapshot", "clean"]),
            (.forceSnapshotLoad, ["-force-snapshot-load"]),
            (.noSnapshotUpdateTime, ["-no-snapshot-update-time"]),
            (.delayADB, ["-delay-adb"]),
            (.quitAfterBoot(seconds: 120), ["-quit-after-boot", "120"]),
            (.bootchart(seconds: 30), ["-bootchart", "30"]),
            (.detectImageHang, ["-detect-image-hang"]),
            (.restartWhenStalled, ["-restart-when-stalled"]),
            (.waitForDebugger, ["-wait-for-debugger"]),
            (.memory(megabytes: 4096), ["-memory", "4096"]),
            (.cores(4), ["-cores", "4"]),
            (.accel(.on), ["-accel", "on"]),
            (.id("clone-1"), ["-id", "clone-1"]),
            (.lowram, ["-lowram"]),
            (.noSIM, ["-no-sim"]),
            (.screen(.multiTouch), ["-screen", "multi-touch"]),
            (.vsyncRate(30), ["-vsync-rate", "30"]),
            (.lcdScalingFactor(0.00001), ["-lcd-scaling-factor", "0.00001"]),
            (.multidisplay(index: 1, width: 1200, height: 800, dpi: 240, flag: 0), ["-multidisplay", "1,1200,800,240,0"]),
            (.hotplugMultiDisplay, ["-hotplug-multi-display"]),
            (.noDisplayLayout, ["-no-display-layout"]),
            (.usbPassthrough(vendorID: "0x1234", productID: "0x5678"), ["-usb-passthrough", "vendorid=0x1234,productid=0x5678"]),
            (
                .usbPassthrough(vendorID: "0x1234", productID: "0x5678", hostBus: "1", hostPort: "2"),
                ["-usb-passthrough", "vendorid=0x1234,productid=0x5678,hostbus=1,hostport=2"]
            ),
            (.acpiConfig("/a"), ["-acpi-config", "/a"]),
            (.xts, ["-xts"]),
            (.handsInSpace, ["-hands-in-space"]),
            (.systemuiRenderer(.skiavk), ["-systemui-renderer", "skiavk"]),
            (.displayModality(.ost), ["-display-modality", "ost"]),
            (.vulkanValidation(.print), ["-vulkan-validation", "print"]),
            (.vulkanValidationIncludeFilter(["app", "engine"]), ["-vulkan-validation-include-filter", "app,engine"]),
            (.vulkanValidationExcludeFilter(["app"]), ["-vulkan-validation-exclude-filter", "app"]),
            (.qtHideWindow, ["-qt-hide-window"]),
            (.fixedScale, ["-fixed-scale"]),
            (.noHiDPIScaling, ["-no-hidpi-scaling"]),
            (.noMouseReposition, ["-no-mouse-reposition"]),
            (.noLocationUI, ["-no-location-ui"]),
            (.noNestedWarnings, ["-no-nested-warnings"]),
            (.useKeycodeForwarding, ["-use-keycode-forwarding"]),
            (.onion("/o.png"), ["-onion", "/o.png"]),
            (.onionAlpha(30), ["-onion-alpha", "30"]),
            (.onionRotation(.clockwise90), ["-onion-rotation", "1"]),
            (.savePath("/shots"), ["-save-path", "/shots"]),
            (.recordSession(path: "/tmp/s.webm", delaySeconds: 20), ["-record-session", "/tmp/s.webm,20"]),
            (.recordSession(path: "/tmp/s.webm", delaySeconds: 0, durationSeconds: 20), ["-record-session", "/tmp/s.webm,0,20"]),
            (.shareVid, ["-share-vid"]),
            (.audio("none"), ["-audio", "none"]),
            (.allowHostAudio, ["-allow-host-audio"]),
            (.cameraBack(.webcam(0)), ["-camera-back", "webcam0"]),
            (.cameraFront(.imageFile("/f.png")), ["-camera-front", "imagefile:/f.png"]),
            (.virtualScenePoster(name: "wall", path: "/p.png"), ["-virtualscene-poster", "wall=/p.png"]),
            (.legacyFakeCamera, ["-legacy-fake-camera"]),
            (.cameraHQEdge, ["-camera-hq-edge"]),
            (.timezone("Europe/Paris"), ["-timezone", "Europe/Paris"]),
            (.changeLanguage("fr"), ["-change-language", "fr"]),
            (.changeCountry("CA"), ["-change-country", "CA"]),
            (.changeLocale("fr-CA"), ["-change-locale", "fr-CA"]),
            (.phoneNumber("5551234567"), ["-phone-number", "5551234567"]),
            (.androidSerialno("EXAMPLE-1"), ["-android-serialno", "EXAMPLE-1"]),
            (.iccProfile("/icc"), ["-icc-profile", "/icc"]),
            (.simAccessRulesFile("/rules.textproto"), ["-sim-access-rules-file", "/rules.textproto"]),
            (.prop("persist.example", "a b"), ["-prop", "persist.example=a b"]),
            (.feature("Vulkan"), ["-feature", "Vulkan"]),
            (.feature("Vulkan", enabled: false), ["-feature", "-Vulkan"]),
            (.appendUserspaceOpt(key: "k", value: "v"), ["-append-userspace-opt", "k=v"]),
            (.selinux(.permissive), ["-selinux", "permissive"]),
            (.dalvikVMCheckJNI, ["-dalvik-vm-checkjni"]),
            (.ports(console: 6000, adb: 6001), ["-ports", "6000,6001"]),
            (.modemSimulatorPort(7000), ["-modem-simulator-port", "7000"]),
            (.reportConsole("tcp:5000,server"), ["-report-console", "tcp:5000,server"]),
            (.adbPath("/sdk/platform-tools/adb"), ["-adb-path", "/sdk/platform-tools/adb"]),
            (.noDirectADB, ["-no-direct-adb"]),
            (.skipADBAuth, ["-skip-adb-auth"]),
            (.monitorADB(2), ["-monitor-adb", "2"]),
            (.netspeed(.lte), ["-netspeed", "lte"]),
            (.netdelay(.none), ["-netdelay", "none"]),
            (.netfast, ["-netfast"]),
            (.httpProxy("http://proxy.example.test:8080"), ["-http-proxy", "http://proxy.example.test:8080"]),
            (.dnsServer(["8.8.8.8", "1.1.1.1"]), ["-dns-server", "8.8.8.8,1.1.1.1"]),
            (.sharedNetID(5), ["-shared-net-id", "5"]),
            (.tcpdump("/t.pcap"), ["-tcpdump", "/t.pcap"]),
            (.netTap("tap0"), ["-net-tap", "tap0"]),
            (.netTapScriptUp("/up.sh"), ["-net-tap-script-up", "/up.sh"]),
            (.netTapScriptDown("/down.sh"), ["-net-tap-script-down", "/down.sh"]),
            (.netSocket("connect=127.0.0.1:1234"), ["-net-socket", "connect=127.0.0.1:1234"]),
            (.networkUserModeOptions("ipv6=off"), ["-network-user-mode-options", "ipv6=off"]),
            (.noEthernet, ["-no-ethernet"]),
            (.wifiClientPort(9000), ["-wifi-client-port", "9000"]),
            (.wifiServerPort(9001), ["-wifi-server-port", "9001"]),
            (.wifiTap("tap1"), ["-wifi-tap", "tap1"]),
            (.wifiTapScriptUp("/up.sh"), ["-wifi-tap-script-up", "/up.sh"]),
            (.wifiTapScriptDown("/down.sh"), ["-wifi-tap-script-down", "/down.sh"]),
            (.wifiSocket("listen=:1234"), ["-wifi-socket", "listen=:1234"]),
            (.wifiUserModeOptions("ipv6=off,host=10.4.4.7"), ["-wifi-user-mode-options", "ipv6=off,host=10.4.4.7"]),
            (.wifiMACAddress("00:11:22:33:44:55"), ["-wifi-mac-address", "00:11:22:33:44:55"]),
            (.vmnetBridged("en0"), ["-vmnet-bridged", "en0"]),
            (.vmnetShared, ["-vmnet-shared"]),
            (.vmnetStartAddress("192.168.64.2"), ["-vmnet-start-address", "192.168.64.2"]),
            (.vmnetEndAddress("192.168.64.254"), ["-vmnet-end-address", "192.168.64.254"]),
            (.vmnetSubnetMask("255.255.255.0"), ["-vmnet-subnet-mask", "255.255.255.0"]),
            (.vmnetIsolated, ["-vmnet-isolated"]),
            (.packetStreamerEndpoint("localhost:8877"), ["-packet-streamer-endpoint", "localhost:8877"]),
            (.netsimArgs(["--pcap", "--hci-port", "12345"]), ["-netsim-args", "--pcap --hci-port 12345"]),
            (.unixPipe("/tmp/sock"), ["-unix-pipe", "/tmp/sock"]),
            (.noPassiveGPS, ["-no-passive-gps"]),
            (.gnssFilePath("/g.nmea"), ["-gnss-file-path", "/g.nmea"]),
            (.gnssGRPCPort(8555), ["-gnss-grpc-port", "8555"]),
            (.googleMapsKey("example-key"), ["-google-maps-key", "example-key"]),
            (.grpc(port: 8554), ["-grpc", "8554"]),
            (.grpcTLSKey("/k.pem"), ["-grpc-tls-key", "/k.pem"]),
            (.grpcTLSCer("/c.pem"), ["-grpc-tls-cer", "/c.pem"]),
            (.grpcTLSCA("/ca.pem"), ["-grpc-tls-ca", "/ca.pem"]),
            (.grpcUseToken, ["-grpc-use-token"]),
            (.grpcUseJWT, ["-grpc-use-jwt"]),
            (.grpcAllowlist("/allow.json"), ["-grpc-allowlist", "/allow.json"]),
            (.idleGRPCTimeout(seconds: 300), ["-idle-grpc-timeout", "300"]),
            (.grpcUI, ["-grpc-ui"]),
            (.waterfall(.forward), ["-waterfall", "fwd"]),
            (.logcat(["*:s", "GSM:i"]), ["-logcat", "*:s,GSM:i"]),
            (.logcatOutput("/l.txt"), ["-logcat-output", "/l.txt"]),
            (.logDetailed, ["-log-detailed"]),
            (.showKernel, ["-show-kernel"]),
            (.shell, ["-shell"]),
            (.shellSerial("stdio"), ["-shell-serial", "stdio"]),
            (.virtioConsole, ["-virtio-console"]),
            (.verbose, ["-verbose"]),
            (.debug(["init", "gps"]), ["-debug", "init,gps"]),
            (.debugTag("gps"), ["-debug-gps"]),
            (.debugTag("gps", enabled: false), ["-debug-no-gps"]),
            (.perfStat("/perf.txt"), ["-perf-stat", "/perf.txt"]),
            (.crashReportMode(.never), ["-crash-report-mode", "never"]),
            (.metricsToConsole, ["-metrics-to-console"]),
            (.metricsCollection, ["-metrics-collection"]),
            (.metricsToFile("/m.json"), ["-metrics-to-file", "/m.json"]),
            (.noMetrics, ["-no-metrics"]),
            (EmulatorOption("-net-tap", "-odd"), ["-net-tap", "-odd"]),
        ] as [(EmulatorOption, [String])]
    )
    func optionArguments(option: EmulatorOption, expected: [String]) {
        #expect(option.arguments == expected)
        #expect(Self.emulator().option(option).start(avd: "P").command().arguments == ["-avd", "P"] + expected)
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation")
    func custom() {
        #expect(Self.emulator().custom(["-accel-check"]).command().arguments == ["-accel-check"])
        #expect(Self.emulator().listAVDs().custom(["-help-gpu"]).command().arguments == ["-help-gpu"])
        #expect(Self.emulator().custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments follow the operation and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.emulator().start(avd: "Pixel_8", noWindow: true).trailingArguments(["-netdelay", "none"]).command().arguments
                == ["-avd", "Pixel_8", "-no-window", "-netdelay", "none"])
        #expect(
            Self.emulator().start(avd: "P").trailingArguments(["-memory", "2048"]).trailingArguments(["-cores", "4"]).command()
                .arguments == ["-avd", "P", "-cores", "4"])
        #expect(Self.emulator().start(avd: "P").trailingArguments([]).command().arguments == ["-avd", "P"])
    }

    // MARK: - Values

    @Test("Snapshot modes render their flags", arguments: EmulatorSnapshot.allCases)
    func snapshotModes(mode: EmulatorSnapshot) {
        let expected: [EmulatorSnapshot: [String]] = [
            .loadAndSave: [],
            .loadOnly: ["-no-snapshot-save"],
            .saveOnly: ["-no-snapshot-load"],
            .disabled: ["-no-snapshot"],
        ]
        #expect(mode.arguments == expected[mode])
    }

    @Test(
        "GPU modes carry the names emulator -help-gpu lists",
        arguments: [
            (EmulatorGPU.auto, "auto"),
            (.host, "host"),
            (.software, "software"),
            (.lavapipe, "lavapipe"),
            (.swiftshader, "swiftshader"),
            (.swangle, "swangle"),
            (EmulatorGPU("guest"), "guest"),
        ] as [(EmulatorGPU, String)]
    )
    func gpuModes(mode: EmulatorGPU, expected: String) {
        #expect(mode.rawValue == expected)
    }

    @Test("Network speeds and delays carry the values emulator -help-netspeed lists")
    func networkValues() {
        let speeds: [EmulatorNetworkSpeed] = [.gsm, .hscsd, .gprs, .umts, .edge, .hsdpa, .lte, .evdo, .fiveG, .full]
        #expect(speeds.map(\.rawValue) == ["gsm", "hscsd", "gprs", "umts", "edge", "hsdpa", "lte", "evdo", "5g", "full"])
        #expect(EmulatorNetworkSpeed.kbps(500).rawValue == "500")
        #expect(EmulatorNetworkSpeed.kbps(up: 100, down: 2000).rawValue == "100:2000")
        let delays: [EmulatorNetworkDelay] = [.gsm, .hscsd, .gprs, .umts, .edge, .hsdpa, .lte, .evdo, .fiveG, .none]
        #expect(delays.map(\.rawValue) == ["gsm", "hscsd", "gprs", "umts", "edge", "hsdpa", "lte", "evdo", "5g", "none"])
        #expect(EmulatorNetworkDelay.milliseconds(80).rawValue == "80")
        #expect(EmulatorNetworkDelay.milliseconds(min: 35, max: 200).rawValue == "35:200")
    }

    @Test("Closed value sets match the emulator's help")
    func closedValues() {
        #expect(EmulatorAccel.allCases.map(\.rawValue) == ["auto", "on", "off"])
        #expect(EmulatorOnionRotation.allCases.map(\.rawValue) == ["0", "1", "2", "3"])
        #expect(EmulatorVulkanValidation.allCases.map(\.rawValue) == ["off", "print", "fail", "crash"])
        #expect(EmulatorScreenMode.allCases.map(\.rawValue) == ["touch", "multi-touch", "no-touch"])
        #expect(EmulatorSELinuxMode.allCases.map(\.rawValue) == ["disabled", "permissive"])
        #expect(EmulatorWaterfallMode.allCases.map(\.rawValue) == ["fwd", "adb"])
        #expect(EmulatorSystemUIRenderer.allCases.map(\.rawValue) == ["skiagl", "skiavk"])
        #expect(EmulatorDisplayModality.allCases.map(\.rawValue) == ["ost", "vst"])
        #expect(EmulatorCrashReportMode.allCases.map(\.rawValue) == ["disabled", "never", "always", "ask"])
    }

    @Test("Camera modes and help topics render their documented spellings")
    func cameraAndHelpValues() {
        let cameras: [EmulatorCamera] = [
            .emulated, .environment, .none, .webcam(1), .imageFile("/a.png"), .videoFile("/v.mp4"), .image360("/p.jpg"),
        ]
        #expect(
            cameras.map(\.rawValue) == [
                "emulated", "environment", "none", "webcam1", "imagefile:/a.png", "videofile:/v.mp4", "image360:/p.jpg",
            ])
        let topics: [EmulatorHelpTopic] = [
            .all, .diskImages, .debugTags, .charDevices, .environment, .virtualDevice, .sdkImages, .buildImages,
        ]
        #expect(
            topics.map(\.rawValue) == [
                "all", "disk-images", "debug-tags", "char-devices", "environment", "virtual-device", "sdk-images",
                "build-images",
            ])
    }
}
