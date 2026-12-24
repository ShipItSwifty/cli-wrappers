import SwiftyShell
import Testing

@testable import AndroidCLIKit

@Suite("AndroidCLI")
struct AndroidCLITests {
    private static func cli() -> AndroidCLI {
        AndroidCLI(context: ShellContext(environment: [:]), executablePath: "android")
    }

    // MARK: - Executable and global options

    @Test("The bare default resolves cmdline-tools/latest under the SDK, then PATH")
    func executableResolution() {
        let exists: (String) -> Bool = { $0 == "/sdk/cmdline-tools/latest/bin/android" }
        #expect(
            AndroidCLI.resolveExecutable(environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/sdk/cmdline-tools/latest/bin/android")
        #expect(
            AndroidCLI.resolveExecutable(environment: ["ANDROID_SDK_ROOT": "/sdk"], fileExists: exists)
                == "/sdk/cmdline-tools/latest/bin/android")
        #expect(AndroidCLI.resolveExecutable(environment: ["ANDROID_HOME": "/other"], fileExists: exists) == "android")
        #expect(AndroidCLI.resolveExecutable(environment: [:], fileExists: exists) == "android")
    }

    @Test("An explicit executable path is used unchanged")
    func executablePath() {
        #expect(Self.cli().version().command().executableName == "android")
        #expect(
            AndroidCLI.resolveExecutable("/opt/android", environment: ["ANDROID_HOME": "/sdk"], fileExists: { _ in true })
                == "/opt/android")
        #expect(
            AndroidCLI(context: ShellContext(environment: [:]), executablePath: "/opt/android").version().command().executableName
                == "/opt/android")
    }

    @Test("Global options precede the operation and persist in either call order")
    func globalOptions() {
        #expect(
            Self.cli().sdk("/opt/sdk").verbose().describe(projectDir: "/tmp/project").command().arguments == [
                "--sdk=/opt/sdk", "--verbose", "describe", "--project_dir=/tmp/project",
            ])
        #expect(Self.cli().studioCheck().sdk("/sdk").command().arguments == ["--sdk=/sdk", "studio", "check"])
        #expect(Self.cli().verbose().version().emulatorList().command().arguments == ["--verbose", "emulator", "list"])
    }

    @Test("Setters are idempotent; nil and false remove the option")
    func settersTwice() {
        #expect(Self.cli().sdk("/a").sdk("/b").version().command().arguments == ["--sdk=/b", "--version"])
        #expect(Self.cli().sdk("/a").sdk(nil).version().command().arguments == ["--version"])
        #expect(Self.cli().verbose().verbose().version().command().arguments == ["--verbose", "--version"])
        #expect(Self.cli().verbose().verbose(false).version().command().arguments == ["--version"])
    }

    @Test("Updating the configuration keeps the options")
    func keepsConfiguration() {
        let command = Self.cli()
            .sdk("/sdk")
            .updatingConfiguration { $0.env("A", "1") }
            .update(url: "https://api.example.test/feed")
            .command()
        #expect(command.environmentOverrides == ["A": "1"])
        #expect(command.arguments == ["--sdk=/sdk", "update", "--url=https://api.example.test/feed"])
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.version() }, ["--version"]),
            ({ @Sendable in $0.help() }, ["help"]),
            ({ @Sendable in $0.help("emulator") }, ["help", "emulator"]),
            ({ @Sendable in $0.custom(["emulator", "start", "--help"]) }, ["emulator", "start", "--help"]),
            ({ @Sendable in $0.update() }, ["update"]),
            ({ @Sendable in $0.create() }, ["create"]),
            (
                { @Sendable in
                    $0.create(
                        name: "My Application", output: "/tmp/app", template: "empty-activity", package: "com.example.app",
                        namespace: "com.example.app", minSDK: 26, force: true)
                },
                [
                    "create", "--name=My Application", "--output=/tmp/app", "--application-id=com.example.app",
                    "--namespace=com.example.app", "--min-sdk=26", "--force", "empty-activity",
                ]
            ),
            ({ @Sendable in $0.listTemplates() }, ["create", "--list"]),
            ({ @Sendable in $0.describe() }, ["describe"]),
            ({ @Sendable in $0.info() }, ["info"]),
            ({ @Sendable in $0.info(field: .launcherVersion) }, ["info", "launcher_version"]),
            ({ @Sendable in $0.initialize() }, ["init"]),
            ({ @Sendable in $0.docsSearch("compose performance") }, ["docs", "search", "compose performance"]),
            ({ @Sendable in $0.docsFetch("kb://android/topic") }, ["docs", "fetch", "kb://android/topic"]),
            ({ @Sendable in $0.install(.apks(["app.apk"])) }, ["install", "--apks=app.apk"]),
            (
                { @Sendable in
                    $0.install(
                        .apks(["base.apk", "split.apk"]), device: "emulator-5554", installOptions: ["-g", "-d"], useDeltaInstall: true)
                },
                ["install", "--apks=base.apk,split.apk", "--device=emulator-5554", "--install-options=-g,-d", "--use-delta-install"]
            ),
            (
                { @Sendable in $0.install(.apks(["app.apk"]), useDeltaInstall: false) },
                ["install", "--apks=app.apk", "--use-delta-install=false"]
            ),
            ({ @Sendable in $0.install(.build()) }, ["install"]),
            (
                { @Sendable in
                    $0.install(.build(AndroidCLIBuildReference(path: "/work/my app", target: ":app@debug"), buildArguments: ["--offline"]))
                },
                ["install", "/work/my app?:app@debug", "--", "--offline"]
            ),
            ({ @Sendable in $0.runApp(.apks(["app.apk"])) }, ["run", "--apks=app.apk"]),
            (
                { @Sendable in
                    $0.runApp(
                        .apks(["base.apk", "split.apk"]), device: "emulator-5554", activity: ".MainActivity", type: .activity,
                        installOptions: ["-g"], useDeltaInstall: true, debug: true)
                },
                [
                    "run", "--apks=base.apk,split.apk", "--device=emulator-5554", "--activity=.MainActivity", "--type=ACTIVITY",
                    "--install-options=-g", "--use-delta-install", "--debug",
                ]
            ),
            (
                { @Sendable in
                    $0.runApp(.build(AndroidCLIBuildReference(target: ":app")), activity: ".MainActivity", useDeltaInstall: false)
                },
                ["run", "--activity=.MainActivity", "--use-delta-install=false", ":app"]
            ),
            ({ @Sendable in $0.layout() }, ["layout"]),
            (
                { @Sendable in $0.layout(device: "emulator-5554", output: "ui.json", pretty: true, flat: true, full: true, noIdle: true) },
                ["layout", "--pretty", "--flat", "--full", "--no-idle", "--device=emulator-5554", "--output=ui.json"]
            ),
            ({ @Sendable in $0.screenCapture() }, ["screen", "capture"]),
            (
                { @Sendable in $0.screenCapture(device: "emulator-5554", output: "screen.png", annotate: .defaults) },
                ["screen", "capture", "--annotate", "--device=emulator-5554", "--output=screen.png"]
            ),
            (
                { @Sendable in
                    $0.screenCapture(
                        annotate: AndroidCLIScreenAnnotation(
                            distance: .minAnisotropic, edgeThreshStrong: 0.1, edgeThreshWeak: 0.00005, features: .greedy, minArea: 5,
                            minNestedArea: 3600, minRect: 0.2, minRound: 0.25, threshold: 15),
                        debug: true)
                },
                [
                    "screen", "capture", "--annotate", "--distance=MIN_ANISOTROPIC", "--edge-thresh-strong=0.1",
                    "--edge-thresh-weak=0.00005", "--features=GREEDY", "--min-area=5.0", "--min-nested-area=3600.0", "--min-rect=0.2",
                    "--min-round=0.25", "--threshold=15.0", "--debug",
                ]
            ),
            (
                { @Sendable in $0.screenResolve(screenshot: "screen.png", string: "input tap #3") },
                ["screen", "resolve", "--screenshot=screen.png", "--string=input tap #3"]
            ),
            ({ @Sendable in $0.emulatorCreate() }, ["emulator", "create"]),
            ({ @Sendable in $0.emulatorCreate(profile: "pixel_8") }, ["emulator", "create", "pixel_8"]),
            ({ @Sendable in $0.emulatorListProfiles() }, ["emulator", "create", "--list-profiles"]),
            ({ @Sendable in $0.emulatorStart(device: "Pixel_8") }, ["emulator", "start", "Pixel_8"]),
            (
                { @Sendable in $0.emulatorStart(device: "Pixel 8", cold: true, headless: true) },
                ["emulator", "start", "--cold", "--headless", "Pixel 8"]
            ),
            ({ @Sendable in $0.emulatorStop() }, ["emulator", "stop"]),
            ({ @Sendable in $0.emulatorStop(device: "Pixel_8") }, ["emulator", "stop", "Pixel_8"]),
            ({ @Sendable in $0.emulatorList() }, ["emulator", "list"]),
            ({ @Sendable in $0.emulatorList(long: true) }, ["emulator", "list", "--long"]),
            ({ @Sendable in $0.emulatorRemove(device: "Pixel_8") }, ["emulator", "remove", "Pixel_8"]),
            ({ @Sendable in $0.emulatorRemove(device: "-odd", force: true) }, ["emulator", "remove", "--force", "--", "-odd"]),
            ({ @Sendable in $0.emulatorStart(device: "-odd", cold: true) }, ["emulator", "start", "--cold", "--", "-odd"]),
            ({ @Sendable in $0.emulatorStop(device: "-odd") }, ["emulator", "stop", "--", "-odd"]),
            ({ @Sendable in $0.emulatorCreate(profile: "-odd") }, ["emulator", "create", "--", "-odd"]),
            ({ @Sendable in $0.sdkInstall(packages: ["platforms/android-35"]) }, ["sdk", "install", "platforms/android-35"]),
            (
                { @Sendable in
                    $0.sdkInstall(
                        packages: ["platforms/android-35", "build-tools@35.0.0"], beta: true, canary: true, force: true,
                        noDowngrade: true, platform: "linux_x86_64", ignoreOutdatedXMLs: true)
                },
                [
                    "sdk", "--ignore-outdated-xmls", "--platform=linux_x86_64", "install", "--beta", "--canary", "--force",
                    "--no-downgrade", "platforms/android-35", "build-tools@35.0.0",
                ]
            ),
            ({ @Sendable in $0.sdkUpdate() }, ["sdk", "update"]),
            (
                { @Sendable in $0.sdkUpdate(package: "emulator", noDowngrade: true, platform: "mac_arm64") },
                ["sdk", "--platform=mac_arm64", "update", "--no-downgrade", "emulator"]
            ),
            ({ @Sendable in $0.sdkRemove(packages: ["platforms/android-34"]) }, ["sdk", "remove", "platforms/android-34"]),
            (
                { @Sendable in $0.sdkRemove(packages: ["platforms/android-34", "build-tools/30.0.3"], platform: "linux_x86_64") },
                ["sdk", "--platform=linux_x86_64", "remove", "platforms/android-34", "build-tools/30.0.3"]
            ),
            ({ @Sendable in $0.sdkList() }, ["sdk", "list"]),
            (
                { @Sendable in
                    $0.sdkList(pattern: "build-tools", all: true, allVersions: true, beta: true, canary: true, platform: "mac_arm64")
                },
                ["sdk", "--platform=mac_arm64", "list", "--all", "--all-versions", "--beta", "--canary", "build-tools"]
            ),
            ({ @Sendable in $0.skillsAdd(all: true) }, ["skills", "add", "--all"]),
            (
                { @Sendable in $0.skillsAdd(skill: "compose", agents: ["claude", "gemini"], project: "/tmp/app") },
                ["skills", "add", "--agent=claude,gemini", "--project=/tmp/app", "compose"]
            ),
            ({ @Sendable in $0.skillsUpdate(all: true) }, ["skills", "update", "--all"]),
            ({ @Sendable in $0.skillsUpdate(skill: "compose", agents: ["claude"]) }, ["skills", "update", "--agent=claude", "compose"]),
            ({ @Sendable in $0.skillsRemove(skill: "compose") }, ["skills", "remove", "compose"]),
            (
                { @Sendable in $0.skillsRemove(skill: "compose", agents: ["claude"], project: "/tmp/app") },
                ["skills", "remove", "--agent=claude", "--project=/tmp/app", "compose"]
            ),
            ({ @Sendable in $0.skillsList() }, ["skills", "list"]),
            (
                { @Sendable in $0.skillsList(long: true, agents: ["claude"], project: "/tmp/app") },
                ["skills", "list", "--long", "--agent=claude", "--project=/tmp/app"]
            ),
            ({ @Sendable in $0.skillsFind("performance") }, ["skills", "find", "performance"]),
            ({ @Sendable in $0.studioCheck() }, ["studio", "check"]),
            ({ @Sendable in $0.studioAnalyzeFile(path: "Main.kt") }, ["studio", "analyze-file", "Main.kt"]),
            (
                { @Sendable in $0.studioAnalyzeFile(path: "Main.kt", pid: 42, project: "ExampleApp") },
                ["studio", "analyze-file", "--pid=42", "--project=ExampleApp", "Main.kt"]
            ),
            (
                { @Sendable in $0.studioFindDeclaration(symbol: "MainActivity", contextFile: "Main.kt", short: true, pid: 42) },
                ["studio", "find-declaration", "--pid=42", "--short", "--context-file=Main.kt", "MainActivity"]
            ),
            ({ @Sendable in $0.studioFindUsages(symbol: "MainActivity") }, ["studio", "find-usages", "MainActivity"]),
            (
                { @Sendable in $0.studioFindUsages(symbol: "MainActivity", contextFile: "Main.kt", short: true, project: "ExampleApp") },
                ["studio", "find-usages", "--project=ExampleApp", "--short", "--context-file=Main.kt", "MainActivity"]
            ),
            ({ @Sendable in $0.studioOpenFile(path: "Main.kt") }, ["studio", "open-file", "Main.kt"]),
            (
                { @Sendable in
                    $0.studioRenderComposePreview(
                        path: "Preview.kt", composable: "GreetingPreview", outputImageFile: "out.png", printSemantics: true)
                },
                [
                    "studio", "render-compose-preview", "--print-semantics", "--output-image-file=out.png", "Preview.kt",
                    "GreetingPreview",
                ]
            ),
            (
                { @Sendable in $0.studioVersionLookup(artifacts: ["androidx.compose.ui:ui", "androidx.core:core-ktx"]) },
                ["studio", "version-lookup", "androidx.compose.ui:ui", "androidx.core:core-ktx"]
            ),
        ] as [(@Sendable (AndroidCLI) -> AndroidCLI, [String])]
    )
    func operations(build: @Sendable (AndroidCLI) -> AndroidCLI, expected: [String]) {
        let command = build(Self.cli()).command()
        #expect(command.executableName == "android")
        #expect(command.arguments == expected)
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationsReplace() {
        #expect(Self.cli().runApp(.apks(["a.apk"]), debug: true).emulatorList().command().arguments == ["emulator", "list"])
        #expect(Self.cli().layout().trailingArguments(["--diff"]).studioCheck().command().arguments == ["studio", "check"])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled operation and keeps global options")
    func custom() {
        #expect(Self.cli().sdk("/sdk").custom(["device", "list"]).command().arguments == ["--sdk=/sdk", "device", "list"])
        #expect(Self.cli().custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments follow the operation and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.cli().screenCapture(annotate: .defaults).trailingArguments(["--threshold=20"]).command().arguments == [
                "screen", "capture", "--annotate", "--threshold=20",
            ])
        #expect(Self.cli().layout().trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == ["layout", "-b"])
        #expect(Self.cli().layout().trailingArguments([]).command().arguments == ["layout"])
    }

    // MARK: - Values and output

    @Test("Info fields and component types carry the tool's values")
    func values() {
        #expect(AndroidCLIInfoField.allCases.map(\.rawValue) == ["sdk", "version", "launcher_version"])
        #expect(
            AndroidComponentType.allCases.map(\.rawValue) == [
                "ACTIVITY", "WATCH_FACE", "TILE", "COMPLICATION", "DECLARATIVE_WATCH_FACE", "WEAR_WIDGET",
            ])
    }

    @Test("The layout parser decodes windows with nested elements and the tool's key names")
    func layoutParser() throws {
        let windows = try AndroidCLIOutputParser.layoutWindows(
            from: """
                [
                  {
                    "window-title": "ExampleApp",
                    "type": "APPLICATION",
                    "active": true,
                    "focused": true,
                    "layer": 1,
                    "bounds": "[0,0][1080,2400]",
                    "content": [
                      {
                        "class": "android.widget.FrameLayout",
                        "bounds": "[0,0][1080,2400]",
                        "center": "[540,1200]",
                        "children": [
                          {
                            "class": "android.widget.Button",
                            "resource-id": "com.example.app:id/sign_in",
                            "text": "Sign in",
                            "content-desc": "Sign in, button",
                            "interactions": ["clickable", "focusable"],
                            "state": ["focused"],
                            "bounds": "[40,2000][1040,2160]",
                            "center": "[540,2080]",
                            "future": 1
                          },
                          {"class": "android.widget.TextView", "text": "Footer", "off-screen": true, "hidden": true}
                        ]
                      }
                    ]
                  },
                  {"window-title": "Keyboard", "type": "INPUT_METHOD", "layer": 2, "bounds": "[0,1600][1080,2400]", "content": []}
                ]
                """)
        let button = AndroidLayoutElement(
            className: "android.widget.Button", resourceID: "com.example.app:id/sign_in", text: "Sign in",
            contentDescription: "Sign in, button", interactions: ["clickable", "focusable"], state: ["focused"],
            bounds: "[40,2000][1040,2160]", center: "[540,2080]")
        let footer = AndroidLayoutElement(className: "android.widget.TextView", text: "Footer", isOffScreen: true, isHidden: true)
        let root = AndroidLayoutElement(
            className: "android.widget.FrameLayout", bounds: "[0,0][1080,2400]", center: "[540,1200]", children: [button, footer])
        #expect(
            windows == [
                AndroidLayoutWindow(
                    title: "ExampleApp", type: "APPLICATION", isActive: true, isFocused: true, layer: 1, bounds: "[0,0][1080,2400]",
                    content: [root]),
                AndroidLayoutWindow(title: "Keyboard", type: "INPUT_METHOD", layer: 2, bounds: "[0,1600][1080,2400]"),
            ])
        #expect(windows[0].flattenedElements == [root, button, footer])
        #expect(windows[1].flattenedElements.isEmpty)
        #expect(root.flattened.map(\.text) == [nil, "Sign in", "Footer"])
    }

    @Test("The layout parser reads a flat layout and a window without optional keys")
    func layoutParserFlat() throws {
        let windows = try AndroidCLIOutputParser.layoutWindows(
            from: """
                [{"content": [{"text": "A"}, {"text": "B"}]}, {"layer": 1}]
                """)
        #expect(
            windows == [
                AndroidLayoutWindow(content: [AndroidLayoutElement(text: "A"), AndroidLayoutElement(text: "B")]),
                AndroidLayoutWindow(layer: 1),
            ])
        #expect(windows.flatMap(\.flattenedElements).map(\.text) == ["A", "B"])
    }

    @Test("Fields that newer releases add are ignored")
    func layoutParserUnknownFields() throws {
        let windows = try AndroidCLIOutputParser.layoutWindows(
            from: #"[{"layer": 1, "new": 1, "content": [{"text": "A", "new": {}}, {}]}]"#)
        #expect(windows == [AndroidLayoutWindow(layer: 1, content: [AndroidLayoutElement(text: "A"), AndroidLayoutElement()])])
    }

    @Test(
        "JSON that is not a layout throws instead of decoding to an empty screen",
        arguments: [
            #"[{}]"#,
            #"[{"id": 1, "name": "x"}]"#,
            #"[{"text": "Sign in", "bounds": "[0,0][1,1]"}]"#,
            #"[{"layer": 1, "content": [{"label": "Sign in"}]}]"#,
            #"[{"layer": 1, "content": [{"text": "A", "children": [{"label": "B"}]}]}]"#,
        ])
    func layoutParserRejectsOtherShapes(json: String) {
        #expect(throws: DecodingError.self) { try AndroidCLIOutputParser.layoutWindows(from: json) }
    }

    @Test("The key-value parser splits on the first colon only")
    func keyValueParser() {
        let values = AndroidCLIOutputParser.keyValues(from: "sdk: /opt/sdk\nurl: https://api.example.test:8080\nnoise\n")
        #expect(values == ["sdk": "/opt/sdk", "url": "https://api.example.test:8080"])
    }
}
