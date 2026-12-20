/// Build modes accepted by `flutter build`, `install`, `run`, and `drive`.
public enum FlutterBuildMode: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--debug`.
    case debug
    /// `--profile`.
    case profile
    /// `--release`.
    case release

    /// The flag that selects this mode.
    public var arguments: [String] { ["--\(rawValue)"] }
}

/// How `flutter build ipa` exports the IPA. Flutter accepts one or the other, never both.
public enum FlutterIPAExport: Sendable, Equatable, Hashable {
    /// `--export-method <method>`: Flutter writes the export options for this distribution method.
    case method(FlutterExportMethod)
    /// `--export-options-plist=<path>`: an export options property list you provide. See
    /// `xcodebuild -h` for its keys.
    case optionsPlist(String)

    /// The arguments this export choice renders.
    public var arguments: [String] {
        switch self {
        case .method(let method): ["--export-method", method.rawValue]
        case .optionsPlist(let path): ["--export-options-plist=\(path)"]
        }
    }
}

/// How `flutter build ipa --export-method` distributes the IPA.
public enum FlutterExportMethod: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `app-store`: upload to the App Store (Flutter's default).
    case appStore = "app-store"
    /// `ad-hoc`: test on designated devices without registering them; needs a distribution
    /// certificate.
    case adHoc = "ad-hoc"
    /// `development`: test on devices registered with the developer account.
    case development
    /// `enterprise`: distribute through the Apple Developer Enterprise Program.
    case enterprise
}

/// An Android ABI accepted by `--target-platform` on `flutter build apk`, `appbundle`, and `aar`.
public enum FlutterAndroidTargetPlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `android-arm`: 32-bit ARM.
    case arm = "android-arm"
    /// `android-arm64`: 64-bit ARM.
    case arm64 = "android-arm64"
    /// `android-x64`: 64-bit x86, for emulators.
    case x64 = "android-x64"
}

/// A Linux architecture accepted by `flutter build linux --target-platform`.
public enum FlutterLinuxTargetPlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `linux-arm64`.
    case arm64 = "linux-arm64"
    /// `linux-x64` (Flutter's default on an x64 host).
    case x64 = "linux-x64"
    /// `linux-riscv64`.
    case riscv64 = "linux-riscv64"
}

/// The platform `flutter build swift-package --platform` builds for.
public enum FlutterSwiftPackagePlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `ios` (Flutter's default).
    case ios
    /// `macos`.
    case macos
}

/// Which devices `--device-connection` discovers, for the commands that look for a device.
public enum FlutterDeviceConnection: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `both`: attached and wireless devices (Flutter's default).
    case both
    /// `attached`: devices connected by USB or built in, such as simulators, emulators, desktop,
    /// and Chrome.
    case attached
    /// `wireless`: devices connected over the network only; discovery can take longer.
    case wireless
}

/// How `flutter test --reporter` prints results.
public enum FlutterTestReporter: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `compact`: a single line, updated continuously.
    case compact
    /// `expanded`: a separate line for each update.
    case expanded
    /// `failures-only`: a line for each failing test and nothing for passing ones.
    case failuresOnly = "failures-only"
    /// `github`: annotations for GitHub Actions.
    case github
    /// `json`: newline-delimited JSON events.
    case json
    /// `silent`: no output; only the exit code is meaningful.
    case silent
}

/// An extra `flutter test` reporter that writes to a file: `--file-reporter=<reporter>:<path>`.
public struct FlutterTestFileReporter: Sendable, Equatable, Hashable {
    /// The report format.
    public let reporter: FlutterTestReporter
    /// The file the report is written to.
    public let path: String

    /// Creates a file reporter.
    ///
    /// - Parameters:
    ///   - reporter: The report format.
    ///   - path: The file the report is written to.
    public init(_ reporter: FlutterTestReporter, path: String) {
        self.reporter = reporter
        self.path = path
    }

    /// The arguments this reporter renders.
    public var arguments: [String] { ["--file-reporter=\(reporter.rawValue):\(path)"] }
}

/// The browser `flutter drive --browser-name` runs web tests in.
public enum FlutterDriveBrowser: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `android-chrome`: Chrome on Android.
    case androidChrome = "android-chrome"
    /// `chrome`: Google Chrome on this computer (Flutter's default).
    case chrome
    /// `edge`: Microsoft Edge on this computer (Windows only).
    case edge
    /// `firefox`: Mozilla Firefox on this computer.
    case firefox
    /// `ios-safari`: Safari on an iOS device.
    case iosSafari = "ios-safari"
    /// `safari`: Safari on this computer (macOS only).
    case safari
}

/// What `flutter screenshot --type` captures.
public enum FlutterScreenshotType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `device`: the device's own screenshot of the whole screen (Flutter's default).
    case device
    /// `skia`: the Flutter app rendered as a Skia picture; needs a VM service URL.
    case skia
}

/// The project type `flutter create --template` generates.
///
/// The deprecated `plugin_ffi` and `skeleton` templates are not modelled.
public enum FlutterCreateTemplate: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `app`: a Flutter application (Flutter's default).
    case app
    /// `module`: a Flutter module to add to an existing Android or iOS app.
    case module
    /// `package`: a shareable package of Dart code.
    case package
    /// `package_ffi`: a package with a platform implementation through `dart:ffi`.
    case packageFFI = "package_ffi"
    /// `plugin`: a package with platform implementations through method channels.
    case plugin
}

/// A platform folder `flutter create --platforms` generates.
public enum FlutterCreatePlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `ios`.
    case ios
    /// `android`.
    case android
    /// `windows`.
    case windows
    /// `linux`.
    case linux
    /// `macos`.
    case macos
    /// `web`.
    case web
    /// `darwin`: one shared folder for iOS and macOS, for plugins only.
    case darwin
}

/// The language `flutter create --android-language` uses for Android code.
public enum FlutterAndroidLanguage: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `java`.
    case java
    /// `kotlin` (Flutter's default).
    case kotlin
}

/// How `flutter pub deps --style` prints the dependency graph.
public enum FlutterPubDepsStyle: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `compact`.
    case compact
    /// `tree` (the tool's default).
    case tree
    /// `list`.
    case list
}

/// A `flutter config` setting and its raw arguments.
///
/// Flutter adds feature flags often, so this is open: the static members are the settings
/// `flutter config --help` lists outside the master channel, and ``init(_:_:)`` takes any other.
public struct FlutterConfigSetting: Sendable, Equatable, Hashable {
    /// The arguments this setting renders.
    public let arguments: [String]

    /// Creates a setting the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--list`: lists every setting and its value.
    public static let list = Self("--list")

    /// **Mutating**: `--clear-features`: restores every feature flag to its default.
    public static let clearFeatures = Self("--clear-features")

    /// **Mutating**: `--clear-ios-signing-settings`: forgets the saved iOS development certificate
    /// or provisioning profile choice.
    public static let clearIOSSigningSettings = Self("--clear-ios-signing-settings")

    /// `--android-sdk <path>`: the Android SDK directory; an empty path clears it.
    public static func androidSDK(_ path: String) -> Self {
        Self("--android-sdk", path)
    }

    /// `--android-studio-dir <path>`: the Android Studio installation; an empty path clears it.
    public static func androidStudioDir(_ path: String) -> Self {
        Self("--android-studio-dir", path)
    }

    /// `--jdk-dir <path>`: the JDK installation; an empty path clears it.
    public static func jdkDir(_ path: String) -> Self {
        Self("--jdk-dir", path)
    }

    /// `--build-dir=<path>`: a project build directory relative to the project; an empty path
    /// clears it.
    public static func buildDir(_ path: String) -> Self {
        Self("--build-dir=\(path)")
    }

    /// `--[no-]enable-web`.
    public static func enableWeb(_ enabled: Bool) -> Self { toggle("enable-web", enabled) }

    /// `--[no-]enable-linux-desktop`.
    public static func enableLinuxDesktop(_ enabled: Bool) -> Self { toggle("enable-linux-desktop", enabled) }

    /// `--[no-]enable-macos-desktop`.
    public static func enableMacOSDesktop(_ enabled: Bool) -> Self { toggle("enable-macos-desktop", enabled) }

    /// `--[no-]enable-windows-desktop`.
    public static func enableWindowsDesktop(_ enabled: Bool) -> Self { toggle("enable-windows-desktop", enabled) }

    /// `--[no-]enable-android`.
    public static func enableAndroid(_ enabled: Bool) -> Self { toggle("enable-android", enabled) }

    /// `--[no-]enable-ios`.
    public static func enableIOS(_ enabled: Bool) -> Self { toggle("enable-ios", enabled) }

    /// `--[no-]enable-custom-devices`.
    public static func enableCustomDevices(_ enabled: Bool) -> Self { toggle("enable-custom-devices", enabled) }

    /// `--[no-]cli-animations`: animations in the command-line interface.
    public static func cliAnimations(_ enabled: Bool) -> Self { toggle("cli-animations", enabled) }

    /// `--[no-]enable-native-assets`: native assets compilation and bundling.
    public static func enableNativeAssets(_ enabled: Bool) -> Self { toggle("enable-native-assets", enabled) }

    /// `--[no-]enable-swift-package-manager`: Swift Package Manager support for iOS and macOS.
    public static func enableSwiftPackageManager(_ enabled: Bool) -> Self { toggle("enable-swift-package-manager", enabled) }

    /// `--[no-]omit-legacy-version-file`: stop writing the SDK's legacy `version` file.
    public static func omitLegacyVersionFile(_ enabled: Bool) -> Self { toggle("omit-legacy-version-file", enabled) }

    /// `--[no-]enable-lldb-debugging`: debug physical iOS devices with LLDB instead of Xcode.
    public static func enableLLDBDebugging(_ enabled: Bool) -> Self { toggle("enable-lldb-debugging", enabled) }

    /// `--[no-]enable-uiscene-migration`: migrate apps to the iOS UIScene lifecycle.
    public static func enableUISceneMigration(_ enabled: Bool) -> Self { toggle("enable-uiscene-migration", enabled) }

    /// `--[no-]enable-riscv64`: riscv64 architecture support.
    public static func enableRISCV64(_ enabled: Bool) -> Self { toggle("enable-riscv64", enabled) }

    private static func toggle(_ name: String, _ enabled: Bool) -> Self {
        Self(enabled ? "--\(name)" : "--no-\(name)")
    }
}
