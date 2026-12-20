import Foundation
import SwiftyShell
import Testing

@testable import AdbKit

@Suite("Adb host commands")
struct AdbHostTests {
    private static func adb() -> Adb {
        Adb(context: ShellContext(environment: [:]), executablePath: "adb")
    }

    // MARK: - Global options

    @Test(
        "Each device selector renders its global option",
        arguments: [
            (AdbDeviceSelector.serial("emulator-5554"), ["-s", "emulator-5554"]),
            (.transportID(3), ["-t", "3"]),
            (.usb, ["-d"]),
            (.tcpip, ["-e"]),
        ] as [(AdbDeviceSelector, [String])]
    )
    func deviceSelectors(selector: AdbDeviceSelector, expected: [String]) {
        #expect(selector.arguments == expected)
        #expect(Self.adb().device(selector: selector).devices().command().arguments == expected + ["devices"])
    }

    @Test("Device selectors share one slot: the last call wins, nil clears it")
    func deviceSelectorSlot() {
        #expect(Self.adb().device("A").device(selector: .usb).devices().command().arguments == ["-d", "devices"])
        #expect(Self.adb().device(selector: .usb).device("A").devices().command().arguments == ["-s", "A", "devices"])
        #expect(Self.adb().device(selector: .transportID(1)).device(selector: nil).devices().command().arguments == ["devices"])
        #expect(Self.adb().device(selector: .tcpip).device(nil).devices().command().arguments == ["devices"])
    }

    @Test("Server options render before the device and persist across operations, in either order")
    func serverOptions() {
        let configured = Self.adb()
            .exitOnWriteError()
            .device("S")
            .serverSocket("tcp:localhost:5038")
            .serverPort(5038)
            .serverHost("build-host")
            .listenOnAllInterfaces()
        let expectedGlobals = ["-a", "-H", "build-host", "-P", "5038", "-L", "tcp:localhost:5038", "-s", "S", "--exit-on-write-error"]
        #expect(configured.devices().command().arguments == expectedGlobals + ["devices"])
        #expect(configured.devices().version().command().arguments == expectedGlobals + ["version"])
        #expect(Self.adb().version().serverPort(5038).command().arguments == ["-P", "5038", "version"])
    }

    @Test("Server option setters are idempotent and nil or false removes them")
    func serverOptionsIdempotent() {
        #expect(Self.adb().serverHost("a").serverHost("b").version().command().arguments == ["-H", "b", "version"])
        #expect(Self.adb().serverPort(1).serverPort(2).version().command().arguments == ["-P", "2", "version"])
        #expect(Self.adb().serverSocket("x").serverSocket(nil).version().command().arguments == ["version"])
        #expect(Self.adb().serverHost("a").serverHost(nil).serverPort(1).serverPort(nil).version().command().arguments == ["version"])
        #expect(Self.adb().listenOnAllInterfaces().listenOnAllInterfaces().version().command().arguments == ["-a", "version"])
        #expect(Self.adb().listenOnAllInterfaces().listenOnAllInterfaces(false).version().command().arguments == ["version"])
        #expect(Self.adb().exitOnWriteError().exitOnWriteError().version().command().arguments == ["--exit-on-write-error", "version"])
        #expect(Self.adb().exitOnWriteError().exitOnWriteError(false).version().command().arguments == ["version"])
    }

    // MARK: - Operations

    @Test(
        "Every host operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.help() }, ["help"]),
            ({ @Sendable in $0.version() }, ["version"]),
            ({ @Sendable in $0.devices() }, ["devices"]),
            ({ @Sendable in $0.devices(long: true) }, ["devices", "-l"]),
            ({ @Sendable in $0.startServer() }, ["start-server"]),
            ({ @Sendable in $0.startServer(oneDevice: "R5CT2074MZ") }, ["--one-device", "R5CT2074MZ", "start-server"]),
            ({ @Sendable in $0.killServer() }, ["kill-server"]),
            ({ @Sendable in $0.reconnect() }, ["reconnect"]),
            ({ @Sendable in $0.reconnect(.device) }, ["reconnect", "device"]),
            ({ @Sendable in $0.reconnect(.offline) }, ["reconnect", "offline"]),
            ({ @Sendable in $0.connect(host: "192.0.2.10") }, ["connect", "192.0.2.10"]),
            ({ @Sendable in $0.connect(host: "192.0.2.10:5556") }, ["connect", "192.0.2.10:5556"]),
            ({ @Sendable in $0.disconnect() }, ["disconnect"]),
            ({ @Sendable in $0.disconnect(host: "192.0.2.10:5556") }, ["disconnect", "192.0.2.10:5556"]),
            ({ @Sendable in $0.pair(.qrCode) }, ["pair", "--qr"]),
            ({ @Sendable in $0.pair(.host("192.0.2.10:37000")) }, ["pair", "192.0.2.10:37000"]),
            ({ @Sendable in $0.pair(.host("192.0.2.10:37000", pairingCode: "123456")) }, ["pair", "192.0.2.10:37000", "123456"]),
            ({ @Sendable in $0.mdnsCheck() }, ["mdns", "check"]),
            ({ @Sendable in $0.mdnsServices() }, ["mdns", "services"]),
            ({ @Sendable in $0.listForwards() }, ["forward", "--list"]),
            ({ @Sendable in $0.forward(local: .tcp(8080), remote: .tcp(3000)) }, ["forward", "tcp:8080", "tcp:3000"]),
            (
                { @Sendable in $0.forward(local: .tcp(0), remote: .localAbstract("devtools_remote"), noRebind: true) },
                ["forward", "--no-rebind", "tcp:0", "localabstract:devtools_remote"]
            ),
            ({ @Sendable in $0.removeForward(local: .tcp(8080)) }, ["forward", "--remove", "tcp:8080"]),
            ({ @Sendable in $0.removeAllForwards() }, ["forward", "--remove-all"]),
            ({ @Sendable in $0.listReverses() }, ["reverse", "--list"]),
            ({ @Sendable in $0.reverse(remote: .tcp(8081), local: .tcp(8082)) }, ["reverse", "tcp:8081", "tcp:8082"]),
            (
                { @Sendable in $0.reverse(remote: .localFilesystem("/data/local/tmp/s"), local: .tcp(9000), noRebind: true) },
                ["reverse", "--no-rebind", "localfilesystem:/data/local/tmp/s", "tcp:9000"]
            ),
            ({ @Sendable in $0.removeReverse(remote: .tcp(8081)) }, ["reverse", "--remove", "tcp:8081"]),
            ({ @Sendable in $0.removeAllReverses() }, ["reverse", "--remove-all"]),
            ({ @Sendable in $0.push(local: ["./file.txt"], remote: "/sdcard/file.txt") }, ["push", "./file.txt", "/sdcard/file.txt"]),
            (
                { @Sendable in
                    $0.push(local: ["a.txt", "my dir"], remote: "/sdcard/", sync: true, dryRun: true, quiet: true, compression: .zstd)
                },
                ["push", "--sync", "-n", "-q", "-z", "zstd", "a.txt", "my dir", "/sdcard/"]
            ),
            ({ @Sendable in $0.push(local: [], remote: "/sdcard/") }, ["push", "/sdcard/"]),
            ({ @Sendable in $0.pull(remote: ["/sdcard/file.txt"], local: "./file.txt") }, ["pull", "/sdcard/file.txt", "./file.txt"]),
            (
                { @Sendable in
                    $0.pull(remote: ["/sdcard/a", "/sdcard/b"], local: ".", preserveAttributes: true, quiet: true, compression: .disabled)
                },
                ["pull", "-a", "-q", "-Z", "/sdcard/a", "/sdcard/b", "."]
            ),
            ({ @Sendable in $0.sync() }, ["sync"]),
            (
                { @Sendable in $0.sync(.systemExt, listOnly: true, dryRun: true, quiet: true, compression: .lz4) },
                ["sync", "-l", "-n", "-q", "-z", "lz4", "system_ext"]
            ),
            ({ @Sendable in $0.shell(.line("getprop | head")) }, ["shell", "getprop | head"]),
            (
                { @Sendable in $0.shell(.arguments(["pm", "clear", "com.example.app"])) },
                ["shell", "pm", "clear", "com.example.app"]
            ),
            (
                { @Sendable in $0.shell(.arguments(["rm", "-f", "--", "/sdcard/my file.txt", "it's", "a|b", ""])) },
                ["shell", "rm", "-f", "--", "'/sdcard/my file.txt'", "'it'\\''s'", "'a|b'", "''"]
            ),
            ({ @Sendable in $0.shell(.arguments([])) }, ["shell"]),
            (
                { @Sendable in
                    $0.shell(.line("ls"), escapeCharacter: "none", noStdin: true, pty: .forced, disableExitCodes: true)
                },
                ["shell", "-e", "none", "-n", "-tt", "-x", "ls"]
            ),
            ({ @Sendable in $0.shell(.line("ls"), pty: .disabled) }, ["shell", "-T", "ls"]),
            ({ @Sendable in $0.shell(.arguments(["ls"]), pty: .automatic) }, ["shell", "-t", "ls"]),
            ({ @Sendable in $0.install(path: "app.apk") }, ["install", "app.apk"]),
            ({ @Sendable in $0.install(path: "app.apk", replace: true) }, ["install", "-r", "app.apk"]),
            (
                { @Sendable in
                    $0.install(
                        path: "my app.apk", replace: true, allowTestPackages: true, allowDowngrade: true, grantAllPermissions: true,
                        instant: true, abi: "arm64-v8a", streaming: true)
                },
                ["install", "-r", "-t", "-d", "-g", "--instant", "--abi", "arm64-v8a", "--streaming", "my app.apk"]
            ),
            ({ @Sendable in $0.install(path: "app.apk", streaming: false) }, ["install", "--no-streaming", "app.apk"]),
            ({ @Sendable in $0.installMultiple(paths: []) }, ["install-multiple"]),
            (
                { @Sendable in $0.installMultiple(paths: ["a.apk", "b.apk"], replace: true, partial: true, grantAllPermissions: true) },
                ["install-multiple", "-r", "-p", "-g", "a.apk", "b.apk"]
            ),
            (
                { @Sendable in $0.installMultiple(paths: ["a.apk"], allowTestPackages: true, allowDowngrade: true) },
                ["install-multiple", "-t", "-d", "a.apk"]
            ),
            ({ @Sendable in $0.installMultiPackage(paths: ["a.apk", "b.apk"]) }, ["install-multi-package", "a.apk", "b.apk"]),
            (
                { @Sendable in
                    $0.installMultiPackage(paths: ["a.apk"], partial: true, instant: true, abi: "x86_64", streaming: false)
                },
                ["install-multi-package", "-p", "--instant", "--abi", "x86_64", "--no-streaming", "a.apk"]
            ),
            ({ @Sendable in $0.uninstall(package: "com.example.app") }, ["uninstall", "com.example.app"]),
            ({ @Sendable in $0.uninstall(package: "com.example.app", keepData: true) }, ["uninstall", "-k", "com.example.app"]),
            ({ @Sendable in $0.bugreport() }, ["bugreport"]),
            ({ @Sendable in $0.bugreport(path: "reports/") }, ["bugreport", "reports/"]),
            ({ @Sendable in $0.jdwp() }, ["jdwp"]),
            ({ @Sendable in $0.logcat() }, ["logcat"]),
            ({ @Sendable in $0.logcat(filters: ["*:E"]) }, ["logcat", "*:E"]),
            ({ @Sendable in $0.logcat(clear: true) }, ["logcat", "-c"]),
            ({ @Sendable in $0.logcat(dump: true, filters: ["*:E"]) }, ["logcat", "-d", "*:E"]),
            (
                { @Sendable in
                    $0.logcat(
                        dump: true, filters: ["ExampleApp:D", "*:S"], options: [.buffer(.crash), .buffer(.main), .format(.time)])
                },
                ["logcat", "-d", "-b", "crash", "-b", "main", "-v", "time", "ExampleApp:D", "*:S"]
            ),
            ({ @Sendable in $0.disableVerity() }, ["disable-verity"]),
            ({ @Sendable in $0.enableVerity() }, ["enable-verity"]),
            ({ @Sendable in $0.keygen(path: "keys/adbkey") }, ["keygen", "keys/adbkey"]),
            ({ @Sendable in $0.waitFor(.device) }, ["wait-for-device"]),
            ({ @Sendable in $0.waitFor(.bootloader, transport: .usb) }, ["wait-for-usb-bootloader"]),
            ({ @Sendable in $0.waitFor(.disconnect, transport: .local) }, ["wait-for-local-disconnect"]),
            ({ @Sendable in $0.waitFor(.recovery, transport: .any) }, ["wait-for-any-recovery"]),
            ({ @Sendable in $0.getState() }, ["get-state"]),
            ({ @Sendable in $0.getSerialNumber() }, ["get-serialno"]),
            ({ @Sendable in $0.getDevicePath() }, ["get-devpath"]),
            ({ @Sendable in $0.remount() }, ["remount"]),
            ({ @Sendable in $0.remount(rebootIfRequired: true) }, ["remount", "-R"]),
            ({ @Sendable in $0.reboot() }, ["reboot"]),
            ({ @Sendable in $0.reboot(.bootloader) }, ["reboot", "bootloader"]),
            ({ @Sendable in $0.reboot(.sideloadAutoReboot) }, ["reboot", "sideload-auto-reboot"]),
            ({ @Sendable in $0.sideload(path: "ota.zip") }, ["sideload", "ota.zip"]),
            ({ @Sendable in $0.root() }, ["root"]),
            ({ @Sendable in $0.unroot() }, ["unroot"]),
            ({ @Sendable in $0.usb() }, ["usb"]),
            ({ @Sendable in $0.tcpip(port: 5555) }, ["tcpip", "5555"]),
            ({ @Sendable in $0.attach() }, ["attach"]),
            ({ @Sendable in $0.detach() }, ["detach"]),
        ] as [(@Sendable (Adb) -> Adb, [String])]
    )
    func operations(build: @Sendable (Adb) -> Adb, expected: [String]) {
        let command = build(Self.adb()).command()
        #expect(command.executableName == "adb")
        #expect(command.arguments == expected)
    }

    @Test("Host operations keep the device and drop the previous operation")
    func hostOperationsReplace() {
        #expect(
            Self.adb().device("S").startServer(oneDevice: "X").killServer().command().arguments == ["-s", "S", "kill-server"])
        #expect(
            Self.adb().push(local: ["a"], remote: "/b").trailingArguments(["--x"]).waitFor(.device).command().arguments == [
                "wait-for-device"
            ])
    }

    // MARK: - Values

    @Test(
        "Sockets render the spec adb takes",
        arguments: [
            (AdbSocket.tcp(0), "tcp:0"),
            (.localAbstract("name"), "localabstract:name"),
            (.localReserved("name"), "localreserved:name"),
            (.localFilesystem("/tmp/s"), "localfilesystem:/tmp/s"),
            (.dev("/dev/ttyS0"), "dev:/dev/ttyS0"),
            (.devRaw("/dev/ttyS0"), "dev-raw:/dev/ttyS0"),
            (.jdwp(pid: 1234), "jdwp:1234"),
            (.vsock(cid: 3, port: 5000), "vsock:3:5000"),
            (.acceptFD(7), "acceptfd:7"),
            (AdbSocket("tcp:5037"), "tcp:5037"),
        ] as [(AdbSocket, String)]
    )
    func sockets(socket: AdbSocket, expected: String) {
        #expect(socket.rawValue == expected)
    }

    @Test("Value enums list every value adb takes")
    func valueEnums() {
        #expect(AdbCompression.allCases.map(\.arguments) == [["-z", "any"], ["-z", "brotli"], ["-z", "lz4"], ["-z", "zstd"], ["-Z"]])
        #expect(
            AdbSyncPartition.allCases.map(\.rawValue) == [
                "all", "data", "odm", "odm_dlkm", "oem", "product", "system", "system_dlkm", "system_ext", "vendor", "vendor_dlkm",
            ])
        #expect(AdbShellPTY.allCases.map(\.rawValue) == ["-T", "-t", "-tt"])
        #expect(AdbWaitState.allCases.map(\.rawValue) == ["device", "recovery", "rescue", "sideload", "bootloader", "disconnect"])
        #expect(AdbWaitTransport.allCases.map(\.rawValue) == ["usb", "local", "any"])
        #expect(AdbRebootTarget.allCases.map(\.rawValue) == ["bootloader", "recovery", "sideload", "sideload-auto-reboot"])
        #expect(AdbReconnectTarget.allCases.map(\.rawValue) == ["device", "offline"])
    }

    @Test(
        "Logcat options render their documented flags",
        arguments: [
            (AdbLogcatOption.buffer(.all), ["-b", "all"]),
            (.buffer(.default), ["-b", "default"]),
            (.buffer(AdbLogBuffer("main,system")), ["-b", "main,system"]),
            (.last, ["-L"]),
            (.pid(42), ["--pid=42"]),
            (.wrap, ["--wrap"]),
            (.format(.threadtime), ["-v", "threadtime"]),
            (.format(.utc), ["-v", "UTC"]),
            (.format(AdbLogFormat("America/Los_Angeles")), ["-v", "America/Los_Angeles"]),
            (.dividers, ["-D"]),
            (.binary, ["-B"]),
            (.proto, ["--proto"]),
            (.file("/sdcard/log.txt"), ["-f", "/sdcard/log.txt"]),
            (.rotateKilobytes(1024), ["-r", "1024"]),
            (.rotateCount(8), ["-n", "8"]),
            (.id("run-1"), ["--id=run-1"]),
            (.printBufferSize, ["-g"]),
            (.bufferSize("16M"), ["-G", "16M"]),
            (.printPruneRules, ["-p"]),
            (.pruneRules("~1000/!"), ["-P", "~1000/!"]),
            (.statistics, ["-S"]),
            (.silent, ["-s"]),
            (.regex("Example.*"), ["-e", "Example.*"]),
            (.maxCount(10), ["-m", "10"]),
            (.print, ["--print"]),
            (.recentAndExit(100), ["-t", "100"]),
            (.recentAndExit(since: "01-02 03:04:05.000"), ["-t", "01-02 03:04:05.000"]),
            (.recent(5), ["-T", "5"]),
            (.recent(since: "1700000000.000"), ["-T", "1700000000.000"]),
            (.uids([1000, 10123]), ["--uid=1000,10123"]),
            (.uids([]), ["--uid="]),
            (AdbLogcatOption("--color"), ["--color"]),
        ] as [(AdbLogcatOption, [String])]
    )
    func logcatOptions(option: AdbLogcatOption, expected: [String]) {
        #expect(option.arguments == expected)
    }

    @Test("Log buffers and formats carry logcat's names")
    func logBuffersAndFormats() {
        let buffers: [AdbLogBuffer] = [.main, .system, .radio, .events, .crash, .default, .all, .kernel, .security]
        #expect(buffers.map(\.rawValue) == ["main", "system", "radio", "events", "crash", "default", "all", "kernel", "security"])
        let formats: [AdbLogFormat] = [
            .brief, .long, .process, .raw, .tag, .thread, .threadtime, .time, .color, .descriptive, .epoch, .monotonic,
            .printable, .uid, .usec, .utc, .year, .zone,
        ]
        #expect(
            formats.map(\.rawValue) == [
                "brief", "long", "process", "raw", "tag", "thread", "threadtime", "time", "color", "descriptive", "epoch",
                "monotonic", "printable", "uid", "usec", "UTC", "year", "zone",
            ])
    }
}
