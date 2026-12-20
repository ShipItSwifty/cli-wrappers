internal import WrapperSupport

/// What `flutter build` produces, with the options that artifact accepts.
///
/// Each factory takes exactly the options `flutter build <artifact> --help` lists for that
/// artifact, so a combination Flutter rejects, such as `--simulator` with `apk`, `--flavor` with
/// `web`, or `--target` with `aar`, does not compile. Every parameter defaults to Flutter's own
/// default and renders nothing at that default. The shared ones mean the same for every artifact
/// that takes them:
///
/// - `mode`: `--debug`, `--profile`, or `--release`; `nil` leaves Flutter's default (release, or
///   debug for an iOS simulator build).
/// - `debug`, `profile`, `release`: for the framework and AAR artifacts, which build every mode
///   unless told otherwise; `false` skips that mode (`--no-debug`), `true` passes `--debug`.
/// - `flavor`: A custom app flavor (`--flavor`).
/// - `target`: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
/// - `buildName`: Overrides the `pubspec.yaml` version name (`--build-name`).
/// - `buildNumber`: Overrides the `pubspec.yaml` build number (`--build-number`).
/// - `output`: The directory that receives the artifact (`--output`).
/// - `dartDefines`: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in
///   key order.
/// - `dartDefineFromFiles`: `.json` or `.env` files of compile-time constants, one
///   `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
/// - `pub`: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
/// - `treeShakeIcons`: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
/// - `splitDebugInfo`: A directory that receives the Dart symbols instead of the app
///   (`--split-debug-info`); `flutter symbolize` needs them. Flutter rejects it together with
///   `analyzeSize`.
/// - `obfuscate`: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with
///   it.
/// - `analyzeSize`: Write size analysis for a release build (`--analyze-size`).
/// - `codeSizeDirectory`: Where `analyzeSize` writes its files (`--code-size-directory`).
/// - `trackWidgetCreation`: `false` stops tracking widget creation locations in debug builds
///   (`--no-track-widget-creation`).
/// - `targetPlatforms`: The Android ABIs to compile for (`--target-platform`), comma-separated;
///   empty leaves Flutter's default.
/// - `configOnly`: Generate the platform project configuration without building
///   (`--config-only`).
/// - `codesign`: `false` skips code signing (`--no-codesign`).
/// - `codesignIdentity`: The identity that signs the XCFrameworks (`--codesign-identity`).
/// - `cocoapods`: Produce a `Flutter.podspec` instead of an engine XCFramework (`--cocoapods`).
/// - `plugins`: `false` skips the plugin frameworks (`--no-plugins`).
/// - `static`: Build plugins as static frameworks (`--static`).
/// - `androidSkipBuildDependencyValidation`: Skip the Java, Gradle, AGP, and KGP version checks
///   (`--android-skip-build-dependency-validation`).
/// - `androidProjectArgs`: Gradle project properties, one `--android-project-arg=<key>=<value>`
///   each (Gradle's `-P`), rendered in key order.
/// - `androidProjectCacheDir`: The Gradle project cache directory (`--android-project-cache-dir`).
/// - `ignoreDeprecation`: Keep building with deprecated Android APIs (`--ignore-deprecation`).
///
/// `flutter build bundle`, an assets-only step that Flutter's own Gradle and Xcode builds run, is
/// reachable through ``init(_:_:)``.
public struct FlutterBuildTarget: Sendable, Equatable, Hashable {
    /// The arguments this artifact renders after `build`: the subcommand, then its options.
    public let arguments: [String]

    /// Creates an artifact the factories below do not model: the `flutter build` subcommand and
    /// its raw options.
    public init(_ subcommand: String, _ options: String...) {
        self.arguments = [subcommand] + options
    }

    private init(arguments: [String]) {
        self.arguments = arguments
    }

    // MARK: - iOS and macOS

    /// `flutter build ios`: an iOS application bundle.
    ///
    /// - Parameters:
    ///   - mode: The build mode (`--debug`, `--profile`, or `--release`); `nil` leaves Flutter's default.
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - buildName: Overrides the `pubspec.yaml` version name (`--build-name`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - analyzeSize: Write size analysis for a release build (`--analyze-size`).
    ///   - codeSizeDirectory: Where `analyzeSize` writes its files (`--code-size-directory`).
    ///   - simulator: `true` builds for the iOS Simulator (`--simulator`), `false` passes `--no-simulator`,
    ///     and `nil` leaves Flutter's default (a device build).
    ///   - codesign: `false` skips code signing (`--no-codesign`), `true` passes `--codesign`, and `nil`
    ///     leaves Flutter's default (signed).
    ///   - configOnly: `true` updates the project configuration without building (`--config-only`), `false`
    ///     passes `--no-config-only`, and `nil` leaves Flutter's default.
    public static func ios(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        target: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        analyzeSize: Bool? = nil,
        codeSizeDirectory: String? = nil,
        simulator: Bool? = nil,
        codesign: Bool? = nil,
        configOnly: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["ios"])
        args.app(mode: mode, flavor: flavor, target: target, buildName: buildName, buildNumber: buildNumber)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.size(analyzeSize: analyzeSize, codeSizeDirectory: codeSizeDirectory)
        args.toggle("simulator", simulator)
        args.toggle("codesign", codesign)
        args.toggle("config-only", configOnly)
        return Self(arguments: args.arguments)
    }

    /// `flutter build ipa`: an Xcode archive and an IPA for distribution.
    ///
    /// - Parameters:
    ///   - mode: The build mode (`--debug`, `--profile`, or `--release`); `nil` leaves Flutter's default.
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - buildName: Overrides the `pubspec.yaml` version name (`--build-name`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - analyzeSize: Write size analysis for a release build (`--analyze-size`).
    ///   - codeSizeDirectory: Where `analyzeSize` writes its files (`--code-size-directory`).
    ///   - codesign: `false` skips code signing (`--no-codesign`), `true` passes `--codesign`, and `nil`
    ///     leaves Flutter's default (signed).
    ///   - export: How the IPA is exported; `nil` leaves Flutter's default (App Store).
    public static func ipa(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        target: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        analyzeSize: Bool? = nil,
        codeSizeDirectory: String? = nil,
        codesign: Bool? = nil,
        export: FlutterIPAExport? = nil
    ) -> Self {
        var args = ArgumentList(["ipa"])
        args.app(mode: mode, flavor: flavor, target: target, buildName: buildName, buildNumber: buildNumber)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.size(analyzeSize: analyzeSize, codeSizeDirectory: codeSizeDirectory)
        args.toggle("codesign", codesign)
        args.append(contentsOf: export?.arguments ?? [])
        return Self(arguments: args.arguments)
    }

    /// `flutter build ios-framework`: XCFrameworks for embedding Flutter in an existing iOS
    /// project. It builds every mode unless `debug`, `profile`, or `release` is `false`.
    ///
    /// - Parameters:
    ///   - debug: `false` skips the debug mode (`--no-debug`), `true` passes `--debug`, and `nil` leaves
    ///     Flutter's default (included).
    ///   - profile: `false` skips the profile mode (`--no-profile`), `true` passes `--profile`, and `nil`
    ///     leaves Flutter's default (included).
    ///   - release: `false` skips the release mode (`--no-release`), `true` passes `--release`, and `nil`
    ///     leaves Flutter's default (included).
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - output: The directory that receives the frameworks (`--output`); Flutter defaults to
    ///     `build/ios/framework`.
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - codesign: `false` skips code signing (`--no-codesign`), `true` passes `--codesign`, and `nil`
    ///     leaves Flutter's default (signed).
    ///   - codesignIdentity: The identity that signs the XCFrameworks (`--codesign-identity`).
    ///   - cocoapods: Produce a `Flutter.podspec` instead of an engine XCFramework (`--cocoapods`).
    ///   - plugins: `false` skips the plugin frameworks (`--no-plugins`).
    ///   - static: Build plugins as static frameworks (`--static`).
    public static func iosFramework(
        debug: Bool? = nil,
        profile: Bool? = nil,
        release: Bool? = nil,
        flavor: String? = nil,
        target: String? = nil,
        output: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        codesign: Bool? = nil,
        codesignIdentity: String? = nil,
        cocoapods: Bool? = nil,
        plugins: Bool? = nil,
        static: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["ios-framework"])
        args.modes(debug: debug, profile: profile, release: release)
        args.option("--flavor", flavor)
        args.option("--target", target)
        args.equalsOption("--output", output)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.framework(codesign: codesign, codesignIdentity: codesignIdentity, cocoapods: cocoapods, plugins: plugins, static: `static`)
        return Self(arguments: args.arguments)
    }

    /// `flutter build macos`: a macOS desktop application.
    ///
    /// - Parameters:
    ///   - mode: The build mode (`--debug`, `--profile`, or `--release`); `nil` leaves Flutter's default.
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - buildName: Overrides the `pubspec.yaml` version name (`--build-name`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - analyzeSize: Write size analysis for a release build (`--analyze-size`).
    ///   - codeSizeDirectory: Where `analyzeSize` writes its files (`--code-size-directory`).
    ///   - trackWidgetCreation: `false` stops tracking widget creation locations in debug builds
    ///     (`--no-track-widget-creation`).
    ///   - configOnly: `true` updates the project configuration without building (`--config-only`), `false`
    ///     passes `--no-config-only`, and `nil` leaves Flutter's default.
    public static func macos(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        target: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        analyzeSize: Bool? = nil,
        codeSizeDirectory: String? = nil,
        trackWidgetCreation: Bool? = nil,
        configOnly: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["macos"])
        args.app(mode: mode, flavor: flavor, target: target, buildName: buildName, buildNumber: buildNumber)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.size(analyzeSize: analyzeSize, codeSizeDirectory: codeSizeDirectory)
        args.toggle("track-widget-creation", trackWidgetCreation)
        args.toggle("config-only", configOnly)
        return Self(arguments: args.arguments)
    }

    /// `flutter build macos-framework`: XCFrameworks for embedding Flutter in an existing macOS
    /// project. It builds every mode unless `debug`, `profile`, or `release` is `false`, and takes
    /// no flavor.
    ///
    /// - Parameters:
    ///   - debug: `false` skips the debug mode (`--no-debug`), `true` passes `--debug`, and `nil` leaves
    ///     Flutter's default (included).
    ///   - profile: `false` skips the profile mode (`--no-profile`), `true` passes `--profile`, and `nil`
    ///     leaves Flutter's default (included).
    ///   - release: `false` skips the release mode (`--no-release`), `true` passes `--release`, and `nil`
    ///     leaves Flutter's default (included).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - output: The directory that receives the frameworks (`--output`); Flutter defaults to
    ///     `build/macos/framework`.
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - codesign: `false` skips code signing (`--no-codesign`), `true` passes `--codesign`, and `nil`
    ///     leaves Flutter's default (signed).
    ///   - codesignIdentity: The identity that signs the XCFrameworks (`--codesign-identity`).
    ///   - cocoapods: Produce a `FlutterMacOS.podspec` instead of an engine XCFramework (`--cocoapods`).
    ///   - plugins: `false` skips the plugin frameworks (`--no-plugins`).
    ///   - static: Build plugins as static frameworks (`--static`).
    public static func macosFramework(
        debug: Bool? = nil,
        profile: Bool? = nil,
        release: Bool? = nil,
        target: String? = nil,
        output: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        codesign: Bool? = nil,
        codesignIdentity: String? = nil,
        cocoapods: Bool? = nil,
        plugins: Bool? = nil,
        static: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["macos-framework"])
        args.modes(debug: debug, profile: profile, release: release)
        args.option("--target", target)
        args.equalsOption("--output", output)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.framework(codesign: codesign, codesignIdentity: codesignIdentity, cocoapods: cocoapods, plugins: plugins, static: `static`)
        return Self(arguments: args.arguments)
    }

    /// `flutter build swift-package`: Swift packages and scripts for embedding Flutter in an
    /// existing iOS or macOS project.
    ///
    /// - Parameters:
    ///   - platform: The platform to build for (`--platform`); `nil` leaves Flutter's default, iOS.
    ///   - buildModes: The modes to include (`--build-mode`), comma-separated; empty leaves Flutter's default,
    ///     every mode.
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - output: The directory that receives the artifact (`--output`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - codesign: `false` skips code signing (`--no-codesign`), `true` passes `--codesign`, and `nil`
    ///     leaves Flutter's default (signed).
    ///   - codesignIdentity: The identity that signs the XCFrameworks (`--codesign-identity`).
    ///   - static: Build plugins as static frameworks (`--static`).
    public static func swiftPackage(
        platform: FlutterSwiftPackagePlatform? = nil,
        buildModes: [FlutterBuildMode] = [],
        flavor: String? = nil,
        target: String? = nil,
        output: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        codesign: Bool? = nil,
        codesignIdentity: String? = nil,
        static: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["swift-package"])
        args.equalsOption("--platform", platform?.rawValue)
        args.list("--build-mode", buildModes.map(\.rawValue))
        args.option("--flavor", flavor)
        args.option("--target", target)
        args.equalsOption("--output", output)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.framework(codesign: codesign, codesignIdentity: codesignIdentity, cocoapods: nil, plugins: nil, static: `static`)
        return Self(arguments: args.arguments)
    }

    // MARK: - Android

    /// `flutter build apk`: an Android APK.
    ///
    /// - Parameters:
    ///   - mode: The build mode (`--debug`, `--profile`, or `--release`); `nil` leaves Flutter's default.
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - buildName: Overrides the `pubspec.yaml` version name (`--build-name`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - analyzeSize: Write size analysis for a release build (`--analyze-size`).
    ///   - codeSizeDirectory: Where `analyzeSize` writes its files (`--code-size-directory`).
    ///   - trackWidgetCreation: `false` stops tracking widget creation locations in debug builds
    ///     (`--no-track-widget-creation`).
    ///   - targetPlatforms: The Android ABIs to compile for (`--target-platform`), comma-separated; empty
    ///     leaves Flutter's default.
    ///   - splitPerABI: Produce one APK per ABI (`--split-per-abi`).
    ///   - configOnly: `true` updates the project configuration without building (`--config-only`), `false`
    ///     passes `--no-config-only`, and `nil` leaves Flutter's default.
    ///   - androidSkipBuildDependencyValidation: Skip the Java, Gradle, AGP, and KGP version checks
    ///     (`--android-skip-build-dependency-validation`).
    ///   - androidProjectArgs: Gradle project properties, one `--android-project-arg=<key>=<value>` each,
    ///     rendered in key order.
    ///   - androidProjectCacheDir: The Gradle project cache directory (`--android-project-cache-dir`).
    ///   - ignoreDeprecation: Keep building with deprecated Android APIs (`--ignore-deprecation`).
    public static func apk(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        target: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        analyzeSize: Bool? = nil,
        codeSizeDirectory: String? = nil,
        trackWidgetCreation: Bool? = nil,
        targetPlatforms: [FlutterAndroidTargetPlatform] = [],
        splitPerABI: Bool = false,
        configOnly: Bool? = nil,
        androidSkipBuildDependencyValidation: Bool? = nil,
        androidProjectArgs: [String: String] = [:],
        androidProjectCacheDir: String? = nil,
        ignoreDeprecation: Bool = false
    ) -> Self {
        var args = ArgumentList(["apk"])
        args.app(mode: mode, flavor: flavor, target: target, buildName: buildName, buildNumber: buildNumber)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.size(analyzeSize: analyzeSize, codeSizeDirectory: codeSizeDirectory)
        args.toggle("track-widget-creation", trackWidgetCreation)
        args.list("--target-platform", targetPlatforms.map(\.rawValue))
        args.flag("--split-per-abi", splitPerABI)
        args.toggle("config-only", configOnly)
        args.android(
            skipBuildDependencyValidation: androidSkipBuildDependencyValidation,
            projectArgs: androidProjectArgs,
            projectCacheDir: androidProjectCacheDir
        )
        args.flag("--ignore-deprecation", ignoreDeprecation)
        return Self(arguments: args.arguments)
    }

    /// `flutter build appbundle`: an Android App Bundle.
    ///
    /// - Parameters:
    ///   - mode: The build mode (`--debug`, `--profile`, or `--release`); `nil` leaves Flutter's default.
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - buildName: Overrides the `pubspec.yaml` version name (`--build-name`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - analyzeSize: Write size analysis for a release build (`--analyze-size`).
    ///   - codeSizeDirectory: Where `analyzeSize` writes its files (`--code-size-directory`).
    ///   - trackWidgetCreation: `false` stops tracking widget creation locations in debug builds
    ///     (`--no-track-widget-creation`).
    ///   - targetPlatforms: The Android ABIs to compile for (`--target-platform`), comma-separated; empty
    ///     leaves Flutter's default.
    ///   - deferredComponents: `false` compiles deferred components into the base app
    ///     (`--no-deferred-components`).
    ///   - validateDeferredComponents: `false` skips the deferred components setup checks
    ///     (`--no-validate-deferred-components`).
    ///   - androidSkipBuildDependencyValidation: Skip the Java, Gradle, AGP, and KGP version checks
    ///     (`--android-skip-build-dependency-validation`).
    ///   - androidProjectArgs: Gradle project properties, one `--android-project-arg=<key>=<value>` each,
    ///     rendered in key order.
    ///   - androidProjectCacheDir: The Gradle project cache directory (`--android-project-cache-dir`).
    ///   - ignoreDeprecation: Keep building with deprecated Android APIs (`--ignore-deprecation`).
    public static func appbundle(
        mode: FlutterBuildMode? = nil,
        flavor: String? = nil,
        target: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        analyzeSize: Bool? = nil,
        codeSizeDirectory: String? = nil,
        trackWidgetCreation: Bool? = nil,
        targetPlatforms: [FlutterAndroidTargetPlatform] = [],
        deferredComponents: Bool? = nil,
        validateDeferredComponents: Bool? = nil,
        androidSkipBuildDependencyValidation: Bool? = nil,
        androidProjectArgs: [String: String] = [:],
        androidProjectCacheDir: String? = nil,
        ignoreDeprecation: Bool = false
    ) -> Self {
        var args = ArgumentList(["appbundle"])
        args.app(mode: mode, flavor: flavor, target: target, buildName: buildName, buildNumber: buildNumber)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.size(analyzeSize: analyzeSize, codeSizeDirectory: codeSizeDirectory)
        args.toggle("track-widget-creation", trackWidgetCreation)
        args.list("--target-platform", targetPlatforms.map(\.rawValue))
        args.toggle("deferred-components", deferredComponents)
        args.toggle("validate-deferred-components", validateDeferredComponents)
        args.android(
            skipBuildDependencyValidation: androidSkipBuildDependencyValidation,
            projectArgs: androidProjectArgs,
            projectCacheDir: androidProjectCacheDir
        )
        args.flag("--ignore-deprecation", ignoreDeprecation)
        return Self(arguments: args.arguments)
    }

    /// `flutter build aar`: a Maven repository with an AAR and a POM for embedding a Flutter
    /// module in an existing Android app. It builds every mode unless `debug`, `profile`, or
    /// `release` is `false`, and takes no entry point or version name.
    ///
    /// - Parameters:
    ///   - debug: `false` skips the debug mode (`--no-debug`), `true` passes `--debug`, and `nil` leaves
    ///     Flutter's default (included).
    ///   - profile: `false` skips the profile mode (`--no-profile`), `true` passes `--profile`, and `nil`
    ///     leaves Flutter's default (included).
    ///   - release: `false` skips the release mode (`--no-release`), `true` passes `--release`, and `nil`
    ///     leaves Flutter's default (included).
    ///   - flavor: A custom app flavor (`--flavor`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    ///   - output: The absolute directory that receives the repository (`--output`); Flutter
    ///     defaults to `build/` under the current directory.
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - trackWidgetCreation: `false` stops tracking widget creation locations in debug builds
    ///     (`--no-track-widget-creation`).
    ///   - targetPlatforms: The Android ABIs to compile for (`--target-platform`), comma-separated; empty
    ///     leaves Flutter's default.
    ///   - androidSkipBuildDependencyValidation: Skip the Java, Gradle, AGP, and KGP version checks
    ///     (`--android-skip-build-dependency-validation`).
    ///   - androidProjectArgs: Gradle project properties, one `--android-project-arg=<key>=<value>` each,
    ///     rendered in key order.
    ///   - androidProjectCacheDir: The Gradle project cache directory (`--android-project-cache-dir`).
    public static func aar(
        debug: Bool? = nil,
        profile: Bool? = nil,
        release: Bool? = nil,
        flavor: String? = nil,
        buildNumber: String? = nil,
        output: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        trackWidgetCreation: Bool? = nil,
        targetPlatforms: [FlutterAndroidTargetPlatform] = [],
        androidSkipBuildDependencyValidation: Bool? = nil,
        androidProjectArgs: [String: String] = [:],
        androidProjectCacheDir: String? = nil
    ) -> Self {
        var args = ArgumentList(["aar"])
        args.modes(debug: debug, profile: profile, release: release)
        args.option("--flavor", flavor)
        args.equalsOption("--build-number", buildNumber)
        args.equalsOption("--output", output)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.toggle("track-widget-creation", trackWidgetCreation)
        args.list("--target-platform", targetPlatforms.map(\.rawValue))
        args.android(
            skipBuildDependencyValidation: androidSkipBuildDependencyValidation,
            projectArgs: androidProjectArgs,
            projectCacheDir: androidProjectCacheDir
        )
        return Self(arguments: args.arguments)
    }

    // MARK: - Web and desktop

    /// `flutter build web`: a web application bundle. Flutter has no flavors or split debug info
    /// for web builds.
    ///
    /// - Parameters:
    ///   - mode: The build mode (`--debug`, `--profile`, or `--release`); `nil` leaves Flutter's default.
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - buildName: Overrides the `pubspec.yaml` version name (`--build-name`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    ///   - output: The directory that receives the artifact (`--output`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - webDefines: Template variables for `web/index.html` and `web/flutter_bootstrap.js`, one
    ///     `--web-define=<name>=<value>` each, rendered in key order.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - nativeNullAssertions: `false` drops the runtime null checks on native and external types
    ///     (`--no-native-null-assertions`).
    ///   - baseHref: The `href` of the `<base>` tag in `web/index.html` (`--base-href`); it must start and end
    ///     with `/`.
    ///   - staticAssetsURL: The URL static assets are served from (`--static-assets-url`); it must end with
    ///     `/`.
    ///   - webResourcesCDN: `false` serves Flutter's web resources locally instead of from a CDN
    ///     (`--no-web-resources-cdn`).
    ///   - optimizationLevel: The JavaScript or Wasm optimization level, `0` through `4`
    ///     (`--optimization-level`).
    ///   - sourceMaps: Generate source maps (`--source-maps`).
    ///   - csp: Avoid dynamic code generation, for Content Security Policy (`--csp`).
    ///   - wasm: Compile to WebAssembly with a JavaScript fallback (`--wasm`).
    ///   - wasmDryRun: `false` skips the Wasm dry run during JavaScript-only builds (`--no-wasm-dry-run`).
    ///   - stripWasm: `false` keeps static symbol names in the Wasm output (`--no-strip-wasm`).
    public static func web(
        mode: FlutterBuildMode? = nil,
        target: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        output: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        webDefines: [String: String] = [:],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        nativeNullAssertions: Bool? = nil,
        baseHref: String? = nil,
        staticAssetsURL: String? = nil,
        webResourcesCDN: Bool? = nil,
        optimizationLevel: Int? = nil,
        sourceMaps: Bool? = nil,
        csp: Bool = false,
        wasm: Bool = false,
        wasmDryRun: Bool? = nil,
        stripWasm: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["web"])
        args.app(mode: mode, flavor: nil, target: target, buildName: buildName, buildNumber: buildNumber)
        args.equalsOption("--output", output)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.pairs("--web-define", webDefines)
        args.toggle("native-null-assertions", nativeNullAssertions)
        args.equalsOption("--base-href", baseHref)
        args.equalsOption("--static-assets-url", staticAssetsURL)
        args.toggle("web-resources-cdn", webResourcesCDN)
        args.equalsOption("--optimization-level", optimizationLevel)
        args.toggle("source-maps", sourceMaps)
        args.flag("--csp", csp)
        args.flag("--wasm", wasm)
        args.toggle("wasm-dry-run", wasmDryRun)
        args.toggle("strip-wasm", stripWasm)
        return Self(arguments: args.arguments)
    }

    /// `flutter build linux`: a Linux desktop application. Flutter has no flavors for Linux.
    ///
    /// - Parameters:
    ///   - mode: The build mode (`--debug`, `--profile`, or `--release`); `nil` leaves Flutter's default.
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - buildName: Overrides the `pubspec.yaml` version name (`--build-name`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - analyzeSize: Write size analysis for a release build (`--analyze-size`).
    ///   - codeSizeDirectory: Where `analyzeSize` writes its files (`--code-size-directory`).
    ///   - trackWidgetCreation: `false` stops tracking widget creation locations in debug builds
    ///     (`--no-track-widget-creation`).
    ///   - targetPlatform: The architecture to compile for (`--target-platform`); `nil` leaves Flutter's
    ///     default, the host's.
    ///   - targetSysroot: The target's root file system, for a cross build (`--target-sysroot`).
    ///   - configOnly: `true` updates the project configuration without building (`--config-only`), `false`
    ///     passes `--no-config-only`, and `nil` leaves Flutter's default.
    public static func linux(
        mode: FlutterBuildMode? = nil,
        target: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        analyzeSize: Bool? = nil,
        codeSizeDirectory: String? = nil,
        trackWidgetCreation: Bool? = nil,
        targetPlatform: FlutterLinuxTargetPlatform? = nil,
        targetSysroot: String? = nil,
        configOnly: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["linux"])
        args.app(mode: mode, flavor: nil, target: target, buildName: buildName, buildNumber: buildNumber)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.size(analyzeSize: analyzeSize, codeSizeDirectory: codeSizeDirectory)
        args.toggle("track-widget-creation", trackWidgetCreation)
        args.equalsOption("--target-platform", targetPlatform?.rawValue)
        args.equalsOption("--target-sysroot", targetSysroot)
        args.toggle("config-only", configOnly)
        return Self(arguments: args.arguments)
    }

    /// `flutter build windows`: a Windows desktop application. Flutter has no flavors for Windows.
    ///
    /// - Parameters:
    ///   - mode: The build mode (`--debug`, `--profile`, or `--release`); `nil` leaves Flutter's default.
    ///   - target: The Dart entry point (`--target`); Flutter defaults to `lib/main.dart`.
    ///   - buildName: Overrides the `pubspec.yaml` version name (`--build-name`).
    ///   - buildNumber: Overrides the `pubspec.yaml` build number (`--build-number`).
    ///   - dartDefines: Compile-time constants, one `--dart-define=<name>=<value>` each, rendered in key
    ///     order.
    ///   - dartDefineFromFiles: .json or .env files of compile-time constants, one
    ///     `--dart-define-from-file=<path>` each, in order. `dartDefines` win over the files.
    ///   - pub: `false` skips the `flutter pub get` Flutter runs first (`--no-pub`).
    ///   - treeShakeIcons: `false` keeps every glyph of icon fonts (`--no-tree-shake-icons`).
    ///   - splitDebugInfo: A directory that receives the Dart symbols instead of the app
    ///     (`--split-debug-info`).
    ///   - obfuscate: Rename Dart identifiers (`--obfuscate`); Flutter requires `splitDebugInfo` with it.
    ///   - analyzeSize: Write size analysis for a release build (`--analyze-size`).
    ///   - codeSizeDirectory: Where `analyzeSize` writes its files (`--code-size-directory`).
    ///   - trackWidgetCreation: `false` stops tracking widget creation locations in debug builds
    ///     (`--no-track-widget-creation`).
    ///   - configOnly: `true` updates the project configuration without building (`--config-only`), `false`
    ///     passes `--no-config-only`, and `nil` leaves Flutter's default.
    public static func windows(
        mode: FlutterBuildMode? = nil,
        target: String? = nil,
        buildName: String? = nil,
        buildNumber: String? = nil,
        dartDefines: [String: String] = [:],
        dartDefineFromFiles: [String] = [],
        pub: Bool? = nil,
        treeShakeIcons: Bool? = nil,
        splitDebugInfo: String? = nil,
        obfuscate: Bool? = nil,
        analyzeSize: Bool? = nil,
        codeSizeDirectory: String? = nil,
        trackWidgetCreation: Bool? = nil,
        configOnly: Bool? = nil
    ) -> Self {
        var args = ArgumentList(["windows"])
        args.app(mode: mode, flavor: nil, target: target, buildName: buildName, buildNumber: buildNumber)
        args.dart(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles, pub: pub, treeShakeIcons: treeShakeIcons)
        args.symbols(splitDebugInfo: splitDebugInfo, obfuscate: obfuscate)
        args.size(analyzeSize: analyzeSize, codeSizeDirectory: codeSizeDirectory)
        args.toggle("track-widget-creation", trackWidgetCreation)
        args.toggle("config-only", configOnly)
        return Self(arguments: args.arguments)
    }
}

extension ArgumentList {
    /// The mode, flavor, entry point, and version every app artifact takes.
    fileprivate mutating func app(mode: FlutterBuildMode?, flavor: String?, target: String?, buildName: String?, buildNumber: String?) {
        append(contentsOf: mode?.arguments ?? [])
        option("--flavor", flavor)
        option("--target", target)
        equalsOption("--build-name", buildName)
        equalsOption("--build-number", buildNumber)
    }

    /// The per-mode toggles of the framework and AAR artifacts.
    fileprivate mutating func modes(debug: Bool?, profile: Bool?, release: Bool?) {
        toggle("debug", debug)
        toggle("profile", profile)
        toggle("release", release)
    }

    /// The Dart compilation options every artifact takes.
    fileprivate mutating func dart(dartDefines: [String: String], dartDefineFromFiles: [String], pub: Bool?, treeShakeIcons: Bool?) {
        dartOptions(dartDefines: dartDefines, dartDefineFromFiles: dartDefineFromFiles)
        toggle("pub", pub)
        toggle("tree-shake-icons", treeShakeIcons)
    }

    /// `--split-debug-info` and `--[no-]obfuscate`.
    fileprivate mutating func symbols(splitDebugInfo: String?, obfuscate: Bool?) {
        equalsOption("--split-debug-info", splitDebugInfo)
        toggle("obfuscate", obfuscate)
    }

    /// `--[no-]analyze-size` and `--code-size-directory`.
    fileprivate mutating func size(analyzeSize: Bool?, codeSizeDirectory: String?) {
        toggle("analyze-size", analyzeSize)
        equalsOption("--code-size-directory", codeSizeDirectory)
    }

    /// The signing and plugin options of the XCFramework and Swift package artifacts.
    fileprivate mutating func framework(codesign: Bool?, codesignIdentity: String?, cocoapods: Bool?, plugins: Bool?, static: Bool?) {
        toggle("codesign", codesign)
        equalsOption("--codesign-identity", codesignIdentity)
        toggle("cocoapods", cocoapods)
        toggle("plugins", plugins)
        toggle("static", `static`)
    }
}
