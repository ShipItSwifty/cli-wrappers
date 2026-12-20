import Foundation
internal import WrapperSupport

/// A typed `emulator` start option and its raw arguments, added with ``Emulator/option(_:)`` or
/// ``Emulator/options(_:)``.
///
/// The flags ``Emulator/start(avd:noWindow:noAudio:noBootAnim:gpu:snapshot:wipeData:readOnly:port:qemuArguments:)``
/// takes as parameters (`-no-window`, `-no-audio`, `-no-boot-anim`, `-gpu`, the `-no-snapshot`
/// family, `-wipe-data`, `-read-only`, `-port`) are not repeated here.
///
/// ```swift
/// let emulator = Emulator(context: shell)
///     .options([.memory(megabytes: 4096), .cores(4), .netdelay(.umts), .feature("Vulkan", enabled: false)])
///     .start(avd: "Pixel_8", noWindow: true)
/// ```
public struct EmulatorOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, e.g. `EmulatorOption("-net-tap", "tap0")`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    // MARK: - Disk images and directories

    /// `-sysdir <dir>`: search for system disk images in `path`.
    public static func sysdir(_ path: String) -> Self { Self("-sysdir", path) }
    /// `-system <file>`: read the initial system image from `path`.
    public static func system(_ path: String) -> Self { Self("-system", path) }
    /// `-vendor <file>`: read the initial vendor image from `path`.
    public static func vendor(_ path: String) -> Self { Self("-vendor", path) }
    /// `-writable-system`: make the system and vendor images writable after `adb remount`.
    public static let writableSystem = Self("-writable-system")
    /// `-datadir <dir>`: write user data into `path`.
    public static func datadir(_ path: String) -> Self { Self("-datadir", path) }
    /// `-kernel <file>`: use a specific emulated kernel.
    public static func kernel(_ path: String) -> Self { Self("-kernel", path) }
    /// `-ramdisk <file>`: the ramdisk image.
    public static func ramdisk(_ path: String) -> Self { Self("-ramdisk", path) }
    /// `-initdata <file>`: the initial user data image.
    public static func initdata(_ path: String) -> Self { Self("-initdata", path) }
    /// `-data <file>`: the data partition image.
    public static func data(_ path: String) -> Self { Self("-data", path) }
    /// `-encryption-key <file>`: read the initial encryption key image from `path`.
    public static func encryptionKey(_ path: String) -> Self { Self("-encryption-key", path) }
    /// `-partition-size <size>`: the system and data partition size in MB.
    public static func partitionSize(megabytes: Int) -> Self { Self("-partition-size", String(megabytes)) }
    /// `-cache <file>`: the cache partition image; created empty when it does not exist.
    public static func cache(_ path: String) -> Self { Self("-cache", path) }
    /// `-cache-size <size>`: the cache partition size in MB.
    public static func cacheSize(megabytes: Int) -> Self { Self("-cache-size", String(megabytes)) }
    /// `-no-cache`: disable the cache partition.
    public static let noCache = Self("-no-cache")
    /// `-sdcard <file>`: the SD card image.
    public static func sdcard(_ path: String) -> Self { Self("-sdcard", path) }
    /// `-qcow2-for-userdata`: use qcow2 instead of ext4 for user data.
    public static let qcow2ForUserdata = Self("-qcow2-for-userdata")
    /// `-qemu-top-dir <dir>`: use the emulator in `path`.
    public static func qemuTopDir(_ path: String) -> Self { Self("-qemu-top-dir", path) }
    /// `-skindir <dir>`: search skins in `path`. Requires ``skin(_:)``.
    public static func skindir(_ path: String) -> Self { Self("-skindir", path) }
    /// `-skin <name>`: a skin name, or `<width>x<height>` for a bare framebuffer size.
    public static func skin(_ name: String) -> Self { Self("-skin", name) }
    /// `-charmap <file>`: use the key character map in `path`.
    public static func charmap(_ path: String) -> Self { Self("-charmap", path) }

    // MARK: - Boot and snapshots

    /// `-snapshot <name>`: the snapshot to load at start and save on exit (the emulator's default
    /// is `default-boot`).
    public static func snapshot(_ name: String) -> Self { Self("-snapshot", name) }
    /// `-force-snapshot-load`: exit when the snapshot fails to load instead of cold booting.
    public static let forceSnapshotLoad = Self("-force-snapshot-load")
    /// `-no-snapshot-update-time`: do not correct the guest clock after a snapshot restore.
    public static let noSnapshotUpdateTime = Self("-no-snapshot-update-time")
    /// `-delay-adb`: delay adb communication until boot completes.
    public static let delayADB = Self("-delay-adb")
    /// `-quit-after-boot <timeout>`: quit once the guest has booted, or after `seconds`.
    public static func quitAfterBoot(seconds: Int) -> Self { Self("-quit-after-boot", String(seconds)) }
    /// `-bootchart <timeout>`: enable bootcharting for `seconds`.
    public static func bootchart(seconds: Int) -> Self { Self("-bootchart", String(seconds)) }
    /// `-detect-image-hang`: detect system image hangs and report them as crashes.
    public static let detectImageHang = Self("-detect-image-hang")
    /// `-restart-when-stalled`: restart the guest when it stalls.
    public static let restartWhenStalled = Self("-restart-when-stalled")
    /// `-wait-for-debugger`: pause at launch until a debugger attaches to the emulator process.
    public static let waitForDebugger = Self("-wait-for-debugger")

    // MARK: - Hardware

    /// `-memory <size>`: physical RAM size in MB.
    public static func memory(megabytes: Int) -> Self { Self("-memory", String(megabytes)) }
    /// `-cores <number>`: the number of virtual CPU cores.
    public static func cores(_ count: Int) -> Self { Self("-cores", String(count)) }
    /// `-accel <mode>`: CPU acceleration.
    public static func accel(_ mode: EmulatorAccel) -> Self { Self("-accel", mode.rawValue) }
    /// `-id <name>`: an id for this virtual device, separate from the AVD name, for running
    /// clones of one AVD.
    public static func id(_ name: String) -> Self { Self("-id", name) }
    /// `-lowram`: report a low-RAM device.
    public static let lowram = Self("-lowram")
    /// `-no-sim`: the device has no SIM card.
    public static let noSIM = Self("-no-sim")
    /// `-screen <mode>`: touch screen emulation.
    public static func screen(_ mode: EmulatorScreenMode) -> Self { Self("-screen", mode.rawValue) }
    /// `-vsync-rate <rate>`: the guest display's vsync rate in Hz.
    public static func vsyncRate(_ hertz: Int) -> Self { Self("-vsync-rate", String(hertz)) }
    /// `-lcd-scaling-factor <value>`: scale the default display's resolution and density
    /// (experimental).
    public static func lcdScalingFactor(_ factor: Double) -> Self {
        Self("-lcd-scaling-factor", fixedNotation(factor))
    }
    /// `-multidisplay <index>,<width>,<height>,<dpi>,<flag>`: add a display besides the default one.
    public static func multidisplay(index: Int, width: Int, height: Int, dpi: Int, flag: Int) -> Self {
        Self("-multidisplay", "\(index),\(width),\(height),\(dpi),\(flag)")
    }
    /// `-hotplug-multi-display`: implement extra displays with the HAL hotplug display.
    public static let hotplugMultiDisplay = Self("-hotplug-multi-display")
    /// `-no-display-layout`: ignore the display layout from the environment configuration.
    public static let noDisplayLayout = Self("-no-display-layout")
    /// `-usb-passthrough vendorid=<VID>,productid=<PID>[,hostbus=<BUS>,hostport=<PORT>]`: pass a
    /// host USB device through to the guest.
    public static func usbPassthrough(
        vendorID: String,
        productID: String,
        hostBus: String? = nil,
        hostPort: String? = nil
    ) -> Self {
        var parts = ["vendorid=\(vendorID)", "productid=\(productID)"]
        if let hostBus {
            parts.append("hostbus=\(hostBus)")
        }
        if let hostPort {
            parts.append("hostport=\(hostPort)")
        }
        return Self("-usb-passthrough", parts.joined(separator: ","))
    }
    /// `-acpi-config <file>`: ACPI device properties.
    public static func acpiConfig(_ path: String) -> Self { Self("-acpi-config", path) }
    /// `-xts`: use the `android64-xts` CPU profile.
    public static let xts = Self("-xts")
    /// `-hands-in-space`: enable hand input for XR spatial applications.
    public static let handsInSpace = Self("-hands-in-space")
    /// `-systemui-renderer <option>`: the guest-side renderer backend.
    public static func systemuiRenderer(_ renderer: EmulatorSystemUIRenderer) -> Self {
        Self("-systemui-renderer", renderer.rawValue)
    }
    /// `-display-modality <modality>`: the display modality.
    public static func displayModality(_ modality: EmulatorDisplayModality) -> Self {
        Self("-display-modality", modality.rawValue)
    }

    // MARK: - Graphics

    /// `-vulkan-validation <mode>`: Vulkan validation layer behavior.
    public static func vulkanValidation(_ mode: EmulatorVulkanValidation) -> Self {
        Self("-vulkan-validation", mode.rawValue)
    }
    /// `-vulkan-validation-include-filter <filters>`: app or engine filters to include in Vulkan
    /// validation, joined with commas.
    public static func vulkanValidationIncludeFilter(_ filters: [String]) -> Self {
        Self("-vulkan-validation-include-filter", filters.joined(separator: ","))
    }
    /// `-vulkan-validation-exclude-filter <filters>`: app or engine filters to exclude from Vulkan
    /// validation, joined with commas.
    public static func vulkanValidationExcludeFilter(_ filters: [String]) -> Self {
        Self("-vulkan-validation-exclude-filter", filters.joined(separator: ","))
    }

    // MARK: - Window

    /// `-qt-hide-window`: start the Qt window but hide it.
    public static let qtHideWindow = Self("-qt-hide-window")
    /// `-fixed-scale`: keep the initial window at 1:1 scale even when it does not fit the screen.
    public static let fixedScale = Self("-fixed-scale")
    /// `-no-hidpi-scaling`: disable HiDPI scaling of the guest display on macOS.
    public static let noHiDPIScaling = Self("-no-hidpi-scaling")
    /// `-no-mouse-reposition`: do not recenter the mouse when it leaves the window.
    public static let noMouseReposition = Self("-no-mouse-reposition")
    /// `-no-location-ui`: disable the location UI in the extended window.
    public static let noLocationUI = Self("-no-location-ui")
    /// `-no-nested-warnings`: disable the warning dialog under nested virtualization.
    public static let noNestedWarnings = Self("-no-nested-warnings")
    /// `-use-keycode-forwarding`: forward keycodes instead of translating through the host charmap.
    public static let useKeycodeForwarding = Self("-use-keycode-forwarding")
    /// `-onion <image>`: overlay a PNG image over the screen.
    public static func onion(_ path: String) -> Self { Self("-onion", path) }
    /// `-onion-alpha <percent>`: the overlay's translucency, from 0 to 100.
    public static func onionAlpha(_ percent: Int) -> Self { Self("-onion-alpha", String(percent)) }
    /// `-onion-rotation <rotation>`: the overlay's rotation.
    public static func onionRotation(_ rotation: EmulatorOnionRotation) -> Self {
        Self("-onion-rotation", rotation.rawValue)
    }
    /// `-save-path <path>`: where screenshots and bug reports are saved, for this session only.
    public static func savePath(_ path: String) -> Self { Self("-save-path", path) }
    /// `-record-session <file>,<delay>[,<duration>]`: screen-record the session, starting after
    /// `delaySeconds` and, when `durationSeconds` is set, stopping after it.
    public static func recordSession(path: String, delaySeconds: Int, durationSeconds: Int? = nil) -> Self {
        var value = "\(path),\(delaySeconds)"
        if let durationSeconds {
            value += ",\(durationSeconds)"
        }
        return Self("-record-session", value)
    }
    /// `-share-vid`: share the video state in a shared memory region.
    public static let shareVid = Self("-share-vid")

    // MARK: - Audio

    /// `-audio <backend>`: the audio backend, e.g. `none`.
    public static func audio(_ backend: String) -> Self { Self("-audio", backend) }
    /// `-allow-host-audio`: send audio from host input devices instead of silence.
    public static let allowHostAudio = Self("-allow-host-audio")

    // MARK: - Camera

    /// `-camera-back <mode>`: the back-facing camera.
    public static func cameraBack(_ mode: EmulatorCamera) -> Self { Self("-camera-back", mode.rawValue) }
    /// `-camera-front <mode>`: the front-facing camera.
    public static func cameraFront(_ mode: EmulatorCamera) -> Self { Self("-camera-front", mode.rawValue) }
    /// `-virtualscene-poster <name>=<filename>`: load an image as a poster in the virtual scene;
    /// every scene accepts the names `wall` and `table`.
    public static func virtualScenePoster(name: String, path: String) -> Self {
        Self("-virtualscene-poster", "\(name)=\(path)")
    }
    /// `-legacy-fake-camera`: emulate the fake camera with the legacy camera HAL.
    public static let legacyFakeCamera = Self("-legacy-fake-camera")
    /// `-camera-hq-edge`: high-quality edge processing for the emulated camera.
    public static let cameraHQEdge = Self("-camera-hq-edge")

    // MARK: - Locale and identity

    /// `-timezone <timezone>`: a zoneinfo time zone such as `Europe/Paris`.
    public static func timezone(_ zone: String) -> Self { Self("-timezone", zone) }
    /// `-change-language <language>`: change the device language; cold boots and overwrites the
    /// quick-boot snapshot unless snapshot saving is off.
    public static func changeLanguage(_ language: String) -> Self { Self("-change-language", language) }
    /// `-change-country <country>`: change the device country; cold boots and overwrites the
    /// quick-boot snapshot unless snapshot saving is off.
    public static func changeCountry(_ country: String) -> Self { Self("-change-country", country) }
    /// `-change-locale <locale>`: change the device locale; cold boots and overwrites the
    /// quick-boot snapshot unless snapshot saving is off.
    public static func changeLocale(_ locale: String) -> Self { Self("-change-locale", locale) }
    /// `-phone-number <number>`: the emulated device's phone number.
    public static func phoneNumber(_ number: String) -> Self { Self("-phone-number", number) }
    /// `-android-serialno <serial>`: the `ro.serialno` the guest reports.
    public static func androidSerialno(_ serial: String) -> Self { Self("-android-serialno", serial) }
    /// `-icc-profile <file>`: the SIM card ICC configuration.
    public static func iccProfile(_ path: String) -> Self { Self("-icc-profile", path) }
    /// `-sim-access-rules-file <file>`: a textproto that overrides the SIM access rules.
    public static func simAccessRulesFile(_ path: String) -> Self { Self("-sim-access-rules-file", path) }

    // MARK: - System properties and features

    /// `-prop <name>=<value>`: set a boot-time system property. Repeat it for several.
    public static func prop(_ name: String, _ value: String) -> Self { Self("-prop", "\(name)=\(value)") }
    /// `-feature <name>` or `-feature -<name>`: force-enable or force-disable an emulator feature.
    public static func feature(_ name: String, enabled: Bool = true) -> Self {
        Self("-feature", enabled ? name : "-\(name)")
    }
    /// `-append-userspace-opt <key>=<value>`: append a property passed to the guest userspace.
    public static func appendUserspaceOpt(key: String, value: String) -> Self {
        Self("-append-userspace-opt", "\(key)=\(value)")
    }
    /// `-selinux <mode>`: SELinux enforcement.
    public static func selinux(_ mode: EmulatorSELinuxMode) -> Self { Self("-selinux", mode.rawValue) }
    /// `-dalvik-vm-checkjni`: set `dalvik.vm.checkjni`.
    public static let dalvikVMCheckJNI = Self("-dalvik-vm-checkjni")

    // MARK: - Ports and adb

    /// `-ports <consoleport>,<adbport>`: the console and adb ports; adb may not see the instance.
    public static func ports(console: Int, adb: Int) -> Self { Self("-ports", "\(console),\(adb)") }
    /// `-modem-simulator-port <port>`: the modem simulator port.
    public static func modemSimulatorPort(_ port: Int) -> Self { Self("-modem-simulator-port", String(port)) }
    /// `-report-console <socket>`: report the console port to `tcp:<port>[,…]` or `unix:<path>[,…]`.
    public static func reportConsole(_ socket: String) -> Self { Self("-report-console", socket) }
    /// `-adb-path <path>`: the adb binary the emulator uses.
    public static func adbPath(_ path: String) -> Self { Self("-adb-path", path) }
    /// `-no-direct-adb`: use the external adb executable for internal communication.
    public static let noDirectADB = Self("-no-direct-adb")
    /// `-skip-adb-auth`: skip the adb authentication dialog.
    public static let skipADBAuth = Self("-skip-adb-auth")
    /// `-monitor-adb <verbose_level>`: log the adb traffic between guest and host.
    public static func monitorADB(_ level: Int) -> Self { Self("-monitor-adb", String(level)) }

    // MARK: - Network

    /// `-netspeed <speed>`: the maximum network speed.
    public static func netspeed(_ speed: EmulatorNetworkSpeed) -> Self { Self("-netspeed", speed.rawValue) }
    /// `-netdelay <delay>`: the network latency.
    public static func netdelay(_ delay: EmulatorNetworkDelay) -> Self { Self("-netdelay", delay.rawValue) }
    /// `-netfast`: disable network shaping.
    public static let netfast = Self("-netfast")
    /// `-http-proxy <proxy>`: route TCP connections through an HTTP or HTTPS proxy,
    /// `[http://][<username>:<password>@]<server>:<port>`.
    ///
    /// A password in the proxy URL is visible to other local users in the process list.
    public static func httpProxy(_ proxy: String) -> Self { Self("-http-proxy", proxy) }
    /// `-dns-server <servers>`: up to four DNS servers, joined with commas.
    public static func dnsServer(_ servers: [String]) -> Self { Self("-dns-server", servers.joined(separator: ",")) }
    /// `-shared-net-id <number>`: join the shared network as `10.1.2.<number>`.
    public static func sharedNetID(_ number: Int) -> Self { Self("-shared-net-id", String(number)) }
    /// `-tcpdump <file>`: capture network packets to `path`.
    public static func tcpdump(_ path: String) -> Self { Self("-tcpdump", path) }
    /// `-net-tap <interface>`: use a TAP interface for networking.
    public static func netTap(_ interface: String) -> Self { Self("-net-tap", interface) }
    /// `-net-tap-script-up <script>`: run `path` when the TAP interface goes up.
    public static func netTapScriptUp(_ path: String) -> Self { Self("-net-tap-script-up", path) }
    /// `-net-tap-script-down <script>`: run `path` when the TAP interface goes down.
    public static func netTapScriptDown(_ path: String) -> Self { Self("-net-tap-script-down", path) }
    /// `-net-socket <option>`: use a socket interface for networking (`fd=`, `listen=`, or `connect=`).
    public static func netSocket(_ option: String) -> Self { Self("-net-socket", option) }
    /// `-network-user-mode-options <option list>`: override the user-mode networking options.
    public static func networkUserModeOptions(_ options: String) -> Self {
        Self("-network-user-mode-options", options)
    }
    /// `-no-ethernet`: disable the virtual Ethernet interface on Android TV devices.
    public static let noEthernet = Self("-no-ethernet")
    /// `-wifi-client-port <port>`: connect to another emulator for Wi-Fi forwarding.
    public static func wifiClientPort(_ port: Int) -> Self { Self("-wifi-client-port", String(port)) }
    /// `-wifi-server-port <port>`: listen for another emulator for Wi-Fi forwarding.
    public static func wifiServerPort(_ port: Int) -> Self { Self("-wifi-server-port", String(port)) }
    /// `-wifi-tap <interface>`: use a TAP interface for Virtio Wi-Fi.
    public static func wifiTap(_ interface: String) -> Self { Self("-wifi-tap", interface) }
    /// `-wifi-tap-script-up <script>`: run `path` when the Wi-Fi TAP interface goes up.
    public static func wifiTapScriptUp(_ path: String) -> Self { Self("-wifi-tap-script-up", path) }
    /// `-wifi-tap-script-down <script>`: run `path` when the Wi-Fi TAP interface goes down.
    public static func wifiTapScriptDown(_ path: String) -> Self { Self("-wifi-tap-script-down", path) }
    /// `-wifi-socket <option>`: use a socket interface for Virtio Wi-Fi (`fd=`, `listen=`, or `connect=`).
    public static func wifiSocket(_ option: String) -> Self { Self("-wifi-socket", option) }
    /// `-wifi-user-mode-options <option list>`: override the Wi-Fi user-mode networking options.
    public static func wifiUserModeOptions(_ options: String) -> Self { Self("-wifi-user-mode-options", options) }
    /// `-wifi-mac-address <mac address>`: the `wlan0` MAC address of a read-only AVD loaded from a
    /// snapshot.
    public static func wifiMACAddress(_ address: String) -> Self { Self("-wifi-mac-address", address) }
    /// `-vmnet-bridged <interface>`: use vmnet in bridged mode on macOS with a host interface.
    public static func vmnetBridged(_ interface: String) -> Self { Self("-vmnet-bridged", interface) }
    /// `-vmnet-shared`: use vmnet in shared mode on macOS.
    public static let vmnetShared = Self("-vmnet-shared")
    /// `-vmnet-start-address <ipv4 address>`: the first DHCP address in vmnet shared mode.
    public static func vmnetStartAddress(_ address: String) -> Self { Self("-vmnet-start-address", address) }
    /// `-vmnet-end-address <ipv4 address>`: the last DHCP address in vmnet shared mode.
    public static func vmnetEndAddress(_ address: String) -> Self { Self("-vmnet-end-address", address) }
    /// `-vmnet-subnet-mask <ipv4 address>`: the DHCP netmask in vmnet shared mode.
    public static func vmnetSubnetMask(_ mask: String) -> Self { Self("-vmnet-subnet-mask", mask) }
    /// `-vmnet-isolated`: isolate the vmnet interface from other vmnet interfaces.
    public static let vmnetIsolated = Self("-vmnet-isolated")
    /// `-packet-streamer-endpoint <uri>`: use the packet streamer at a gRPC endpoint.
    public static func packetStreamerEndpoint(_ uri: String) -> Self { Self("-packet-streamer-endpoint", uri) }
    /// `-netsim-args <args>`: extra `netsimd` arguments, joined with spaces into one argument.
    public static func netsimArgs(_ arguments: [String]) -> Self {
        Self("-netsim-args", arguments.joined(separator: " "))
    }
    /// `-unix-pipe <path>`: allow the guest to connect to a host Unix socket. Repeat it for several.
    public static func unixPipe(_ path: String) -> Self { Self("-unix-pipe", path) }

    // MARK: - Location

    /// `-no-passive-gps`: disable passive GPS updates.
    public static let noPassiveGPS = Self("-no-passive-gps")
    /// `-gnss-file-path <path>`: read GNSS data from `path`.
    public static func gnssFilePath(_ path: String) -> Self { Self("-gnss-file-path", path) }
    /// `-gnss-grpc-port <port>`: receive GNSS data on a gRPC port.
    public static func gnssGRPCPort(_ port: Int) -> Self { Self("-gnss-grpc-port", String(port)) }
    /// `-google-maps-key <API key>`: the API key for the Google Maps UI.
    ///
    /// The key is visible to other local users in the process list.
    public static func googleMapsKey(_ key: String) -> Self { Self("-google-maps-key", key) }

    // MARK: - gRPC

    /// `-grpc <port>`: start the gRPC control service on `port`.
    public static func grpc(port: Int) -> Self { Self("-grpc", String(port)) }
    /// `-grpc-tls-key <pem>`: the private key that enables gRPC TLS.
    public static func grpcTLSKey(_ path: String) -> Self { Self("-grpc-tls-key", path) }
    /// `-grpc-tls-cer <pem>`: the X.509 certificate that enables gRPC TLS.
    public static func grpcTLSCer(_ path: String) -> Self { Self("-grpc-tls-cer", path) }
    /// `-grpc-tls-ca <pem>`: the certificate authorities that validate client certificates.
    public static func grpcTLSCA(_ path: String) -> Self { Self("-grpc-tls-ca", path) }
    /// `-grpc-use-token`: require the console token for gRPC calls.
    public static let grpcUseToken = Self("-grpc-use-token")
    /// `-grpc-use-jwt`: require a signed JWT for gRPC calls.
    public static let grpcUseJWT = Self("-grpc-use-jwt")
    /// `-grpc-allowlist <file>`: the JSON access rules for gRPC methods.
    public static func grpcAllowlist(_ path: String) -> Self { Self("-grpc-allowlist", path) }
    /// `-idle-grpc-timeout <timeout>`: terminate after `seconds` without gRPC activity.
    public static func idleGRPCTimeout(seconds: Int) -> Self { Self("-idle-grpc-timeout", String(seconds)) }
    /// `-grpc-ui`: use the experimental gRPC-based UI.
    public static let grpcUI = Self("-grpc-ui")
    /// `-waterfall <mode>`: how the waterfall gRPC endpoint runs.
    public static func waterfall(_ mode: EmulatorWaterfallMode) -> Self { Self("-waterfall", mode.rawValue) }

    // MARK: - Logging and diagnostics

    /// `-logcat <tags>`: print guest log messages matching the filters (`<component>:<level>`),
    /// joined with commas.
    public static func logcat(_ filters: [String]) -> Self { Self("-logcat", filters.joined(separator: ",")) }
    /// `-logcat-output <file>`: write logcat output to `path`.
    public static func logcatOutput(_ path: String) -> Self { Self("-logcat-output", path) }
    /// `-log-detailed`: detailed logging.
    public static let logDetailed = Self("-log-detailed")
    /// `-show-kernel`: print kernel messages to the terminal.
    public static let showKernel = Self("-show-kernel")
    /// `-shell`: open a root shell on the current terminal.
    public static let shell = Self("-shell")
    /// `-shell-serial <device>`: open the root shell on a character device, e.g. `stdio`.
    public static func shellSerial(_ device: String) -> Self { Self("-shell-serial", device) }
    /// `-virtio-console`: use the virtio console instead of the serial line.
    public static let virtioConsole = Self("-virtio-console")
    /// `-verbose`: the same as `-debug-init`.
    public static let verbose = Self("-verbose")
    /// `-debug <tags>`: enable or disable debug messages for the tags, joined with commas
    /// (`emulator -help-debug-tags` lists them).
    public static func debug(_ tags: [String]) -> Self { Self("-debug", tags.joined(separator: ",")) }
    /// `-debug-<tag>` or `-debug-no-<tag>`: enable or disable one debug tag.
    public static func debugTag(_ tag: String, enabled: Bool = true) -> Self {
        Self(enabled ? "-debug-\(tag)" : "-debug-no-\(tag)")
    }
    /// `-perf-stat <file>`: write periodic perf stat reports to `path`.
    public static func perfStat(_ path: String) -> Self { Self("-perf-stat", path) }
    /// `-crash-report-mode <mode>`: override crash reporting.
    public static func crashReportMode(_ mode: EmulatorCrashReportMode) -> Self {
        Self("-crash-report-mode", mode.rawValue)
    }

    // MARK: - Metrics

    /// `-metrics-to-console`: print usage metrics to stdout.
    public static let metricsToConsole = Self("-metrics-to-console")
    /// `-metrics-collection`: send usage metrics and crash reports to Google.
    public static let metricsCollection = Self("-metrics-collection")
    /// `-metrics-to-file <file>`: write usage metrics to `path`.
    public static func metricsToFile(_ path: String) -> Self { Self("-metrics-to-file", path) }
    /// `-no-metrics`: disable metrics collection and skip any metrics prompt.
    public static let noMetrics = Self("-no-metrics")
}

/// CPU acceleration for ``EmulatorOption/accel(_:)``.
public enum EmulatorAccel: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `auto`: use acceleration when it is available (the emulator's default).
    case auto
    /// `on`: require acceleration and refuse to start without it.
    case on
    /// `off`: software emulation, which current emulators reject unless
    /// `ANDROID_I_WANT_MY_TCG=yes` is set.
    case off
}

/// A network speed for ``EmulatorOption/netspeed(_:)``.
public struct EmulatorNetworkSpeed: Sendable, Equatable, Hashable {
    /// The value passed to `-netspeed`.
    public let rawValue: String

    /// Creates a speed the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `gsm`.
    public static let gsm = Self("gsm")
    /// `hscsd`.
    public static let hscsd = Self("hscsd")
    /// `gprs`.
    public static let gprs = Self("gprs")
    /// `umts`.
    public static let umts = Self("umts")
    /// `edge`.
    public static let edge = Self("edge")
    /// `hsdpa`.
    public static let hsdpa = Self("hsdpa")
    /// `lte`.
    public static let lte = Self("lte")
    /// `evdo`.
    public static let evdo = Self("evdo")
    /// `5g`: no limit.
    public static let fiveG = Self("5g")
    /// `full`: no limit (the emulator's default).
    public static let full = Self("full")

    /// `<num>`: the same upload and download speed in kbit/s.
    public static func kbps(_ speed: Int) -> Self { Self(String(speed)) }

    /// `<up>:<down>`: separate upload and download speeds in kbit/s.
    public static func kbps(up: Int, down: Int) -> Self { Self("\(up):\(down)") }
}

/// A network latency for ``EmulatorOption/netdelay(_:)``.
public struct EmulatorNetworkDelay: Sendable, Equatable, Hashable {
    /// The value passed to `-netdelay`.
    public let rawValue: String

    /// Creates a latency the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `gsm`.
    public static let gsm = Self("gsm")
    /// `hscsd`.
    public static let hscsd = Self("hscsd")
    /// `gprs`.
    public static let gprs = Self("gprs")
    /// `umts`.
    public static let umts = Self("umts")
    /// `edge`.
    public static let edge = Self("edge")
    /// `hsdpa`.
    public static let hsdpa = Self("hsdpa")
    /// `lte`.
    public static let lte = Self("lte")
    /// `evdo`.
    public static let evdo = Self("evdo")
    /// `5g`: no latency.
    public static let fiveG = Self("5g")
    /// `none`: no latency (the emulator's default).
    public static let none = Self("none")

    /// `<num>`: an exact latency in milliseconds.
    public static func milliseconds(_ latency: Int) -> Self { Self(String(latency)) }

    /// `<min>:<max>`: a latency range in milliseconds.
    public static func milliseconds(min: Int, max: Int) -> Self { Self("\(min):\(max)") }
}

/// A rotation for ``EmulatorOption/onionRotation(_:)``.
public enum EmulatorOnionRotation: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `0`: no rotation.
    case noRotation = "0"
    /// `1`: 90 degrees clockwise.
    case clockwise90 = "1"
    /// `2`: 180 degrees.
    case rotate180 = "2"
    /// `3`: 270 degrees clockwise.
    case clockwise270 = "3"
}

/// A Vulkan validation mode for ``EmulatorOption/vulkanValidation(_:)``.
public enum EmulatorVulkanValidation: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `off`: validation layers disabled (the emulator's default).
    case off
    /// `print`: log validation messages to the host console.
    case print
    /// `fail`: return `VK_ERROR_VALIDATION_FAILED_EXT` on validation errors.
    case fail
    /// `crash`: crash the host process on validation errors.
    case crash
}

/// A camera mode for ``EmulatorOption/cameraBack(_:)`` and ``EmulatorOption/cameraFront(_:)``.
public struct EmulatorCamera: Sendable, Equatable, Hashable {
    /// The value passed to `-camera-back` or `-camera-front`.
    public let rawValue: String

    /// Creates a mode the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `emulated`: software ("fake") camera emulation.
    public static let emulated = Self("emulated")
    /// `environment`: render the virtual scene defined by the AVD's `environment.ini`.
    public static let environment = Self("environment")
    /// `none`: no camera.
    public static let none = Self("none")

    /// `webcam<N>`: a host web camera, as listed by ``Emulator/listWebcams(avd:)``.
    public static func webcam(_ index: Int) -> Self { Self("webcam\(index)") }

    /// `imagefile:<filename>`: render an image file.
    public static func imageFile(_ path: String) -> Self { Self("imagefile:\(path)") }

    /// `videofile:<filename>`: render a video file.
    public static func videoFile(_ path: String) -> Self { Self("videofile:\(path)") }

    /// `image360:<filename>`: render a panoramic image file.
    public static func image360(_ path: String) -> Self { Self("image360:\(path)") }
}

/// A screen mode for ``EmulatorOption/screen(_:)``.
public enum EmulatorScreenMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `touch`: a touch screen.
    case touch
    /// `multi-touch`: a multi-touch screen (the emulator's default).
    case multiTouch = "multi-touch"
    /// `no-touch`: no touch emulation.
    case noTouch = "no-touch"
}

/// An SELinux mode for ``EmulatorOption/selinux(_:)``. The emulator's default is enforcing.
public enum EmulatorSELinuxMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `disabled`: disable kernel SELinux support.
    case disabled
    /// `permissive`: load the policy but only log violations.
    case permissive
}

/// A waterfall mode for ``EmulatorOption/waterfall(_:)``.
public enum EmulatorWaterfallMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `fwd`: forward commands to the waterfall service in the guest.
    case forward = "fwd"
    /// `adb`: translate commands to adb.
    case adb
}

/// A guest renderer backend for ``EmulatorOption/systemuiRenderer(_:)``.
public enum EmulatorSystemUIRenderer: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `skiagl`.
    case skiagl
    /// `skiavk`.
    case skiavk
}

/// A display modality for ``EmulatorOption/displayModality(_:)``.
public enum EmulatorDisplayModality: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `ost`.
    case ost
    /// `vst`.
    case vst
}

/// A crash reporting mode for ``EmulatorOption/crashReportMode(_:)``.
public enum EmulatorCrashReportMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `disabled`.
    case disabled
    /// `never`.
    case never
    /// `always`.
    case always
    /// `ask`.
    case ask
}

/// A topic for ``Emulator/help(_:)``, rendered as `-help-<topic>`.
public struct EmulatorHelpTopic: Sendable, Equatable, Hashable {
    /// The topic name after `-help-`.
    public let rawValue: String

    /// Creates a topic the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `all`: every help topic and option.
    public static let all = Self("all")
    /// `disk-images`: about disk images.
    public static let diskImages = Self("disk-images")
    /// `debug-tags`: the tags `-debug` accepts.
    public static let debugTags = Self("debug-tags")
    /// `char-devices`: character device specifications.
    public static let charDevices = Self("char-devices")
    /// `environment`: environment variables.
    public static let environment = Self("environment")
    /// `virtual-device`: virtual device management.
    public static let virtualDevice = Self("virtual-device")
    /// `sdk-images`: disk images when using the SDK.
    public static let sdkImages = Self("sdk-images")
    /// `build-images`: disk images when building Android.
    public static let buildImages = Self("build-images")

    /// One option's help, e.g. `option("gpu")` for `-help-gpu`.
    public static func option(_ name: String) -> Self { Self(name) }
}
