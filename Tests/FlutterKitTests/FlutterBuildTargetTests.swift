import SwiftyShell
import Testing

@testable import FlutterKit

@Suite("Flutter build targets")
struct FlutterBuildTargetTests {
    @Test(
        "Every artifact renders only its subcommand at the tool's defaults",
        arguments: [
            (FlutterBuildTarget.ios(), ["ios"]),
            (.ipa(), ["ipa"]),
            (.iosFramework(), ["ios-framework"]),
            (.macos(), ["macos"]),
            (.macosFramework(), ["macos-framework"]),
            (.swiftPackage(), ["swift-package"]),
            (.apk(), ["apk"]),
            (.appbundle(), ["appbundle"]),
            (.aar(), ["aar"]),
            (.web(), ["web"]),
            (.linux(), ["linux"]),
            (.windows(), ["windows"]),
        ] as [(FlutterBuildTarget, [String])]
    )
    func defaults(artifact: FlutterBuildTarget, expected: [String]) {
        #expect(artifact.arguments == expected)
        #expect(Flutter(context: ShellContext(environment: [:])).build(artifact).command().arguments == ["build"] + expected)
    }

    @Test("ios renders every option it accepts")
    func ios() {
        let artifact = FlutterBuildTarget.ios(
            mode: .release, flavor: "prod", target: "lib/main_prod.dart", buildName: "1.2.0", buildNumber: "7",
            dartDefines: ["B": "2", "A": "1"], dartDefineFromFiles: ["env/prod.json", "env/keys.env"], pub: false, treeShakeIcons: false,
            splitDebugInfo: "build/symbols", obfuscate: true, analyzeSize: false, codeSizeDirectory: "build/size", simulator: false,
            codesign: true, configOnly: true
        )
        #expect(
            artifact.arguments == [
                "ios", "--release", "--flavor", "prod", "--target", "lib/main_prod.dart", "--build-name=1.2.0", "--build-number=7",
                "--dart-define=A=1", "--dart-define=B=2", "--dart-define-from-file=env/prod.json", "--dart-define-from-file=env/keys.env",
                "--no-pub", "--no-tree-shake-icons", "--split-debug-info=build/symbols", "--obfuscate", "--no-analyze-size",
                "--code-size-directory=build/size", "--no-simulator", "--codesign", "--config-only",
            ])
    }

    @Test("ipa renders every option it accepts")
    func ipa() {
        let artifact = FlutterBuildTarget.ipa(
            mode: .profile, flavor: "qa", target: "lib/q.dart", buildName: "2.0.0", buildNumber: "42", dartDefines: ["K": "v"],
            dartDefineFromFiles: ["a.json"], pub: true, treeShakeIcons: true, splitDebugInfo: "s", obfuscate: false, analyzeSize: true,
            codeSizeDirectory: "c", codesign: false, export: .method(.enterprise)
        )
        #expect(
            artifact.arguments == [
                "ipa", "--profile", "--flavor", "qa", "--target", "lib/q.dart", "--build-name=2.0.0", "--build-number=42",
                "--dart-define=K=v",
                "--dart-define-from-file=a.json", "--pub", "--tree-shake-icons", "--split-debug-info=s", "--no-obfuscate", "--analyze-size",
                "--code-size-directory=c", "--no-codesign", "--export-method", "enterprise",
            ])
    }

    @Test("ios-framework renders the per-mode toggles and the framework options")
    func iosFramework() {
        let artifact = FlutterBuildTarget.iosFramework(
            debug: false, profile: true, flavor: "prod", target: "lib/m.dart", output: "Frameworks", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["d.env"], pub: false, treeShakeIcons: false, splitDebugInfo: "s", obfuscate: true, codesign: false,
            codesignIdentity: "Apple Development", cocoapods: true, plugins: false, static: true
        )
        #expect(
            artifact.arguments == [
                "ios-framework", "--no-debug", "--profile", "--flavor", "prod", "--target", "lib/m.dart", "--output=Frameworks",
                "--dart-define=A=1", "--dart-define-from-file=d.env", "--no-pub", "--no-tree-shake-icons", "--split-debug-info=s",
                "--obfuscate", "--no-codesign", "--codesign-identity=Apple Development", "--cocoapods", "--no-plugins", "--static",
            ])
    }

    @Test("macos renders every option it accepts")
    func macos() {
        let artifact = FlutterBuildTarget.macos(
            mode: .debug, flavor: "dev", target: "lib/d.dart", buildName: "1.0", buildNumber: "3", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["d.json"], pub: false, treeShakeIcons: true, splitDebugInfo: "s", obfuscate: true, analyzeSize: true,
            codeSizeDirectory: "c", trackWidgetCreation: false, configOnly: false
        )
        #expect(
            artifact.arguments == [
                "macos", "--debug", "--flavor", "dev", "--target", "lib/d.dart", "--build-name=1.0", "--build-number=3",
                "--dart-define=A=1",
                "--dart-define-from-file=d.json", "--no-pub", "--tree-shake-icons", "--split-debug-info=s", "--obfuscate", "--analyze-size",
                "--code-size-directory=c", "--no-track-widget-creation", "--no-config-only",
            ])
    }

    @Test("macos-framework renders every option it accepts")
    func macosFramework() {
        let artifact = FlutterBuildTarget.macosFramework(
            debug: true, profile: false, release: false, target: "lib/m.dart", output: "out", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["f.json"], pub: true, treeShakeIcons: false, splitDebugInfo: "s", obfuscate: false, codesign: true,
            codesignIdentity: "ID", cocoapods: false, plugins: true, static: false
        )
        #expect(
            artifact.arguments == [
                "macos-framework", "--debug", "--no-profile", "--no-release", "--target", "lib/m.dart", "--output=out", "--dart-define=A=1",
                "--dart-define-from-file=f.json", "--pub", "--no-tree-shake-icons", "--split-debug-info=s", "--no-obfuscate", "--codesign",
                "--codesign-identity=ID", "--no-cocoapods", "--plugins", "--no-static",
            ])
    }

    @Test("swift-package renders the platform, the comma-separated modes, and its options")
    func swiftPackage() {
        let artifact = FlutterBuildTarget.swiftPackage(
            platform: .macos, buildModes: [.debug, .release], flavor: "prod", target: "lib/m.dart", output: "pkg", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["f.json"], pub: false, treeShakeIcons: true, splitDebugInfo: "s", obfuscate: true, codesign: false,
            codesignIdentity: "ID", static: true
        )
        #expect(
            artifact.arguments == [
                "swift-package", "--platform=macos", "--build-mode=debug,release", "--flavor", "prod", "--target", "lib/m.dart",
                "--output=pkg",
                "--dart-define=A=1", "--dart-define-from-file=f.json", "--no-pub", "--tree-shake-icons", "--split-debug-info=s",
                "--obfuscate", "--no-codesign", "--codesign-identity=ID", "--static",
            ])
    }

    @Test("apk renders the ABIs, the Gradle options, and every other option it accepts")
    func apk() {
        let artifact = FlutterBuildTarget.apk(
            mode: .release, flavor: "prod", target: "lib/p.dart", buildName: "1.0.0", buildNumber: "12", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["f.json"], pub: false, treeShakeIcons: false, splitDebugInfo: "s", obfuscate: true, analyzeSize: false,
            codeSizeDirectory: "c", trackWidgetCreation: false, targetPlatforms: [.arm64, .x64], splitPerABI: true, configOnly: false,
            androidSkipBuildDependencyValidation: true, androidProjectArgs: ["b": "2", "a": "1"], androidProjectCacheDir: "cache/gradle",
            ignoreDeprecation: true
        )
        #expect(
            artifact.arguments == [
                "apk", "--release", "--flavor", "prod", "--target", "lib/p.dart", "--build-name=1.0.0", "--build-number=12",
                "--dart-define=A=1", "--dart-define-from-file=f.json", "--no-pub", "--no-tree-shake-icons", "--split-debug-info=s",
                "--obfuscate", "--no-analyze-size", "--code-size-directory=c", "--no-track-widget-creation",
                "--target-platform=android-arm64,android-x64", "--split-per-abi", "--no-config-only",
                "--android-skip-build-dependency-validation", "--android-project-arg=a=1", "--android-project-arg=b=2",
                "--android-project-cache-dir=cache/gradle", "--ignore-deprecation",
            ])
    }

    @Test("appbundle renders the deferred components toggles and every other option it accepts")
    func appbundle() {
        let artifact = FlutterBuildTarget.appbundle(
            mode: .release, flavor: "prod", target: "lib/p.dart", buildName: "1.0.0", buildNumber: "12", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["f.json"], pub: true, treeShakeIcons: true, splitDebugInfo: "s", obfuscate: false, analyzeSize: true,
            codeSizeDirectory: "c", trackWidgetCreation: true, targetPlatforms: [.arm], deferredComponents: false,
            validateDeferredComponents: true, androidSkipBuildDependencyValidation: false, androidProjectArgs: ["k": "v"],
            androidProjectCacheDir: "g"
        )
        #expect(
            artifact.arguments == [
                "appbundle", "--release", "--flavor", "prod", "--target", "lib/p.dart", "--build-name=1.0.0", "--build-number=12",
                "--dart-define=A=1", "--dart-define-from-file=f.json", "--pub", "--tree-shake-icons", "--split-debug-info=s",
                "--no-obfuscate", "--analyze-size", "--code-size-directory=c", "--track-widget-creation", "--target-platform=android-arm",
                "--no-deferred-components", "--validate-deferred-components", "--no-android-skip-build-dependency-validation",
                "--android-project-arg=k=v", "--android-project-cache-dir=g",
            ])
        #expect(FlutterBuildTarget.appbundle(ignoreDeprecation: true).arguments == ["appbundle", "--ignore-deprecation"])
    }

    @Test("aar renders the per-mode toggles and every option it accepts")
    func aar() {
        let artifact = FlutterBuildTarget.aar(
            debug: false, profile: false, release: true, flavor: "prod", buildNumber: "5", output: "/repo", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["f.json"], pub: false, treeShakeIcons: false, splitDebugInfo: "s", obfuscate: true,
            trackWidgetCreation: false, targetPlatforms: [.arm, .arm64], androidSkipBuildDependencyValidation: true,
            androidProjectArgs: ["k": "v"], androidProjectCacheDir: "g"
        )
        #expect(
            artifact.arguments == [
                "aar", "--no-debug", "--no-profile", "--release", "--flavor", "prod", "--build-number=5", "--output=/repo",
                "--dart-define=A=1", "--dart-define-from-file=f.json", "--no-pub", "--no-tree-shake-icons", "--split-debug-info=s",
                "--obfuscate", "--no-track-widget-creation", "--target-platform=android-arm,android-arm64",
                "--android-skip-build-dependency-validation", "--android-project-arg=k=v", "--android-project-cache-dir=g",
            ])
    }

    @Test("web renders the web defines and the web compilation options")
    func web() {
        let artifact = FlutterBuildTarget.web(
            mode: .release, target: "lib/w.dart", buildName: "1.0", buildNumber: "3", output: "public", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["f.json"], webDefines: ["API_URL": "https://api.example.test", "ENV": "prod"], pub: false,
            treeShakeIcons: false, nativeNullAssertions: false, baseHref: "/app/", staticAssetsURL: "https://cdn.example.test/",
            webResourcesCDN: false, optimizationLevel: 4, sourceMaps: true, csp: true, wasm: true, wasmDryRun: false, stripWasm: false
        )
        #expect(
            artifact.arguments == [
                "web", "--release", "--target", "lib/w.dart", "--build-name=1.0", "--build-number=3", "--output=public",
                "--dart-define=A=1",
                "--dart-define-from-file=f.json", "--no-pub", "--no-tree-shake-icons", "--web-define=API_URL=https://api.example.test",
                "--web-define=ENV=prod", "--no-native-null-assertions", "--base-href=/app/",
                "--static-assets-url=https://cdn.example.test/",
                "--no-web-resources-cdn", "--optimization-level=4", "--source-maps", "--csp", "--wasm", "--no-wasm-dry-run",
                "--no-strip-wasm",
            ])
    }

    @Test("linux renders the target platform, the sysroot, and every other option it accepts")
    func linux() {
        let artifact = FlutterBuildTarget.linux(
            mode: .profile, target: "lib/l.dart", buildName: "1.0", buildNumber: "3", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["f.json"], pub: true, treeShakeIcons: true, splitDebugInfo: "s", obfuscate: true, analyzeSize: false,
            codeSizeDirectory: "c", trackWidgetCreation: true, targetPlatform: .arm64, targetSysroot: "/sysroot", configOnly: true
        )
        #expect(
            artifact.arguments == [
                "linux", "--profile", "--target", "lib/l.dart", "--build-name=1.0", "--build-number=3", "--dart-define=A=1",
                "--dart-define-from-file=f.json", "--pub", "--tree-shake-icons", "--split-debug-info=s", "--obfuscate", "--no-analyze-size",
                "--code-size-directory=c", "--track-widget-creation", "--target-platform=linux-arm64", "--target-sysroot=/sysroot",
                "--config-only",
            ])
    }

    @Test("windows renders every option it accepts")
    func windows() {
        let artifact = FlutterBuildTarget.windows(
            mode: .release, target: "lib/w.dart", buildName: "1.0", buildNumber: "3", dartDefines: ["A": "1"],
            dartDefineFromFiles: ["f.json"], pub: false, treeShakeIcons: false, splitDebugInfo: "s", obfuscate: false, analyzeSize: true,
            codeSizeDirectory: "c", trackWidgetCreation: false, configOnly: true
        )
        #expect(
            artifact.arguments == [
                "windows", "--release", "--target", "lib/w.dart", "--build-name=1.0", "--build-number=3", "--dart-define=A=1",
                "--dart-define-from-file=f.json", "--no-pub", "--no-tree-shake-icons", "--split-debug-info=s", "--no-obfuscate",
                "--analyze-size", "--code-size-directory=c", "--no-track-widget-creation", "--config-only",
            ])
    }

    @Test("Empty lists and dictionaries render nothing")
    func emptyCollections() {
        #expect(
            FlutterBuildTarget.apk(dartDefines: [:], dartDefineFromFiles: [], targetPlatforms: [], androidProjectArgs: [:]).arguments == [
                "apk"
            ])
        #expect(FlutterBuildTarget.swiftPackage(buildModes: []).arguments == ["swift-package"])
        #expect(FlutterBuildTarget.web(webDefines: [:]).arguments == ["web"])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            FlutterBuildTarget.ios(target: "-lib/main.dart", splitDebugInfo: "build/debug info", codeSizeDirectory: "-size").arguments == [
                "ios", "--target", "-lib/main.dart", "--split-debug-info=build/debug info", "--code-size-directory=-size",
            ])
        #expect(
            FlutterBuildTarget.apk(androidProjectArgs: ["signing key": "-value with spaces"]).arguments == [
                "apk", "--android-project-arg=signing key=-value with spaces",
            ])
    }

    @Test("The initializer reaches an artifact the factories do not model")
    func unmodelledArtifact() {
        #expect(FlutterBuildTarget("bundle", "--asset-dir", "out").arguments == ["bundle", "--asset-dir", "out"])
        #expect(FlutterBuildTarget("bundle").arguments == ["bundle"])
        #expect(
            Flutter(context: ShellContext(environment: [:])).build(FlutterBuildTarget("bundle", "--depfile", "out.d")).command().arguments
                == ["build", "bundle", "--depfile", "out.d"])
    }

    @Test("Value sets carry the tool's spellings")
    func rawValues() {
        #expect(FlutterAndroidTargetPlatform.allCases.map(\.rawValue) == ["android-arm", "android-arm64", "android-x64"])
        #expect(FlutterLinuxTargetPlatform.allCases.map(\.rawValue) == ["linux-arm64", "linux-x64", "linux-riscv64"])
        #expect(FlutterSwiftPackagePlatform.allCases.map(\.rawValue) == ["ios", "macos"])
    }
}
