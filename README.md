# cli-wrappers

[![CI](https://github.com/ShipItSwifty/cli-wrappers/actions/workflows/ci.yml/badge.svg)](https://github.com/ShipItSwifty/cli-wrappers/actions/workflows/ci.yml)
[![Documentation](https://github.com/ShipItSwifty/cli-wrappers/actions/workflows/docs.yml/badge.svg)](https://shipitswifty.github.io/cli-wrappers/documentation/)
![Swift 6.2+](https://img.shields.io/badge/Swift-6.2%2B-orange)
![Platforms](https://img.shields.io/badge/platforms-macOS%20%7C%20Linux-lightgrey)

Typed, testable Swift wrappers for the command-line tools behind mobile builds, tests, and
devices. Every wrapper builds an exact argv (no shell strings) and runs it through
[SwiftyShell](https://github.com/maniramezan/SwiftyShell), so commands can be asserted in unit
tests and executed, captured, or spawned the same way.

Import only the tools you drive. Each one is its own library product:

| Area | Product | Wraps |
| --- | --- | --- |
| Apple | `XcodeBuildKit` | `xcodebuild`, `xcode-select`, `-showdestinations` parser |
| | `XcrunKit` | `xcrun`, `simctl`, `xcresulttool`, `xccov`, `agvtool` (each through `xcrun` or directly) |
| | `LLVMCovKit` | `llvm-cov`, through `xcrun` or directly |
| | `LLVMProfdataKit` | `xcrun llvm-profdata`, or `llvm-profdata` directly (merge and show profile data) |
| | `LLDBDAPKit` | `xcrun lldb-dap`, or `lldb-dap` directly (Debug Adapter Protocol server launch, process listing) |
| | `DeviceCtlKit` | `xcrun devicectl`, or `devicectl` directly (physical devices and, from Xcode 27, simulators): every `device`, `list`, `manage`, and `diagnose` command |
| | `XcodeMCPKit` | `xcrun mcpbridge` (and `xcrun agent`), `xcrun mcp-server`, `xcrun lldb-mcp`, each also directly |
| | `XcodeMCPProtocol` | JSON-RPC and MCP message types and typed Xcode MCP tool calls; no process or transport; 51 tool schemas verified against an Xcode 27.3 `tools/list` capture, 11 further tools (probably UI-only) unverified |
| | `IProxyKit` | `iproxy` (USB port forwarding to iOS devices) |
| | `XCTraceKit` | `xcrun xctrace`, or `xctrace` directly (Instruments traces: record, export, show, triage) |
| | `XcodeGenKit` / `TuistCLIKit` | `xcodegen`, `tuist` |
| | `XcodeProjCLIKit` | `xcrun xcodeproj`, or `xcodeproj` directly (edit Xcode projects: settings, targets, phases, groups, packages) |
| | `SwiftLintKit` | `swiftlint` |
| | `XCStringsToolKit` | `xcrun xcstringstool`, or `xcstringstool` directly (string catalogs: compile, sync, extract, symbols) |
| | `CocoaPodsKit` | `pod` (optionally `bundle exec pod`) |
| | `CodesignKit` / `SecurityKit` | `codesign`, `security` (keychains) |
| | `NotaryToolKit` / `StaplerKit` | `xcrun notarytool`, `xcrun stapler`, or each directly (notarization and ticket stapling) |
| | `XCSigningToolKit` | `xcrun xcsigningtool`, or `xcsigningtool` directly (cloud signing) |
| | `PlutilKit` | `plutil` |
| | `AltoolKit` | `xcrun altool`, or `altool` directly (App Store uploads, validation, build status) |
| Android | `GradleKit` | Gradle tasks, flags, properties |
| | `AdbKit` | `adb` |
| | `EmulatorKit` / `AVDManagerKit` / `SDKManagerKit` | `emulator`, `avdmanager`, `sdkmanager` |
| | `BundletoolKit` | `bundletool` |
| | `AndroidCLIKit` | Google's `android` CLI |
| | `ApkAnalyzerKit` | `apkanalyzer` (APK sizes, files, manifest, DEX, resources) |
| | `ApkSignerKit` / `ZipalignKit` / `AAPT2Kit` | `apksigner`, `zipalign`, `aapt2 dump` |
| Cross-platform | `FlutterKit` | `flutter` (optionally through a version manager, `Flutter(launcher: ["fvm"])`) |
| | `ReactNativeKit` | `react-native`, `expo` (via npx, yarn, pnpm, bunx, another runner, a package fetched by name, or directly) |
| | `SwiftPMKit` | `swift build`, `test`, `run`, the `swift package` subcommands, and `swift format` |
| | `BazelKit` | `bazel` / `bazelisk` (Bazel 8 and 9) |
| | `FastlaneKit` | `fastlane` lanes, actions, and plugins (optionally `bundle exec fastlane`) |
| | `GitCLIKit` | `git` (init, clone, status, add, commit, tag, push, log, rev-parse, rev-list) |
| | `JavaCLIKit` | `java` (version check), `keytool` (list a keystore, generate a key pair) |
| | `NodeCLIKit` | `node`, `npx` (version checks; other operations through `custom(_:)`), Jest options |

## Install

Use the latest patch release in the `0.3` series. Before 1.0, a minor release may change the API.

<!-- Package.swift excerpt: not compiled by the snippet tests -->
```swift
.package(url: "https://github.com/ShipItSwifty/cli-wrappers.git", .upToNextMinor(from: "0.3.0")),
```

<!-- Package.swift excerpt: not compiled by the snippet tests -->
```swift
.target(name: "MyTool", dependencies: [
    .product(name: "XcrunKit", package: "cli-wrappers"),
    .product(name: "AdbKit", package: "cli-wrappers"),
])
```

Swift 6.2+, macOS 15+ or Linux. Wrappers build on Linux; running an Apple tool there fails because
the executable does not exist.

## Usage

```swift
import BazelKit
import SwiftyShell
import XcrunKit

let shell = ShellContext()

let boot = try await Simctl(context: shell).boot(device: "A1B2-…").run()

let summary = try await XCResultTool(context: shell)
    .testResultsSummary(path: "build/tests.xcresult", compact: true)
    .run()
print(summary.stdout)

let command = Bazel(context: shell)
    .test(["//app:unit_tests"])
    .option(.config("ci"))
    .option(.buildEventJSONFile("bep.json"))
    .command()
// command.arguments == ["test", "--config=ci", "--build_event_json_file=bep.json", "//app:unit_tests"]
```

### The shared command surface

Every wrapper conforms to SwiftyShell's `RunnableCommandFamily`, so they all work the same way:

| Member | What it does |
| --- | --- |
| `command()` | Builds the `Command` (executable plus argv). Pure: launches nothing and touches no files. |
| `run()` / `spawn()` | Executes the command and returns captured output, or starts it as a long-lived process. |
| `stdout(_:)` / `stderr(_:)` | Captures, discards, tees, or redirects a stream to a file. |
| `timeout(_:)`, `env(_:_:)`, `workingDirectory(_:)`, `outputLimit(_:)` | Per-command configuration, applied through `updatingConfiguration(_:)`. |
| `custom(_:)` / `trailingArguments(_:)` | Selects an operation the wrapper does not model, or adds raw arguments after the selected one. Where raw arguments land follows the tool: for simctl `launch` and `spawn` they are rendered before the device and the app's argv, so a flag reaches simctl, not the app; for Bazel they come before the targets. |
| `init(context:executablePath:)` | Selects the executable. Android tools also look under `ANDROID_HOME` / `ANDROID_SDK_ROOT` in the context's environment before falling back to `PATH`. Tools that ship inside Xcode take `init(context:launcher:)` instead: `xcrun <tool>` by default, or the tool's own executable with `.direct(path:)`. The React Native and Expo CLIs take `init(context:runner:)`, a package runner such as `npx`, a package downloaded by name (`.npxPackage`, `.yarnDlx`, `.pnpmDlx`, `.bunxPackage`), or the CLI's own executable. `Flutter`, `Bundletool`, and `Pod` take launcher parameters after `executablePath`, such as `Flutter(launcher: ["fvm"])` to run `fvm flutter …`. |

Options persist: they stay configured when an operation is selected, in either call order. Selecting
an operation replaces the previous one together with its positionals and trailing arguments. A
wrapper builds the command and may include typed decoders for the tool's own structured output. It
adds no retries, workflow defaults, error mapping, or logging: those belong to the caller.

An Android example, launching an activity with typed extras:

```swift
import AdbKit

let launch = Adb(context: shell)
    .device("emulator-5554")
    .amStartActivity(
        AdbIntent(
            component: "com.example.app/.MainActivity",
            extras: [.string("mode", "test"), .bool("debug", true)]
        ),
        wait: true
    )
    .timeout(.seconds(30))

let output = try await launch.run()
```

### Bounding output and long-running tools

SwiftyShell captures stdout and stderr in memory without a limit by default, and `run()` waits for
the process to exit. For builds that print a lot (`xcodebuild`, Gradle, Bazel, Flutter), write the
full log to a file and keep only a bounded tail:

```swift
let output = try await Gradle(context: shell)
    .task(.assembleDebug)
    .stdout(.log(path: "build/gradle.log", append: false, tailBytes: 65_536))
    .run()
```

Alternatively set a hard cap with `.outputLimit(_:)`, which terminates the
command and throws when exceeded. Tools that never exit on their own (`emulator -avd`, `adb logcat`
without `-d`, `adb shell screenrecord`) must be started with `spawn()` or bounded with a timeout;
awaiting `run()` on them hangs.

### Credentials

An argument is visible to other local users in the process list. Prefer the form that names a file,
an environment variable, or a keychain item where the tool has one (`.file(_:)`,
`.environmentVariable(_:)`, `.keychainItem(_:)`).

When a wrapper's `run()` or `spawn()` throws a `ShellError`, the wrapper replaces the values it
recognizes as credentials with `<redacted>` in the error's command, captured output, and reason. The
tool still gets the real values. This is a best effort, by the way tools spell their options: password
and token options, `-P` and `-D` properties, `--dart-define` values, HTTP headers, `NAME=value` pairs
whose name says it is a secret, intent extras, launch environments, text typed on a device, and the
user info, query values, and fragment of a URL. These still show the real value:

- `command()` and its `description`, which are the real argv.
- The output of a run that succeeds, and the streams of a spawned process.
- A credential under a name that does not say so (`custom(["--pin", "1234"])`, a fastlane option
  called `value`), or inside one longer argument, such as a script passed to `adb shell`.
- In captured output: a credential under 4 bytes or a published default (`android`, `changeit`), one
  the tool prints in another form (escaped or encoded), one the argv does not hold (read from a file or
  the environment), and a property, intent extra, or launch variable whose name does not say it is a
  secret.
- Errors from a command you run through your own `ShellContext` instead of the wrapper.

### Asserting argv in your tests

`command()` is a pure value, so a consumer can check exactly what would run without a device or the
tool installed, on any platform:

```swift
import SwiftyShell
import Testing
import XcrunKit

@Test func launchesWithEnvironment() {
    let command = Simctl(context: ShellContext(environment: [:]))
        .launch(device: "booted", bundleID: "com.example.app", environment: ["MODE": "test"])
        .command()

    #expect(command.arguments == ["simctl", "launch", "booted", "com.example.app"])
    #expect(command.environmentOverrides == ["SIMCTL_CHILD_MODE": "test"])
}
```

Pass a context with an empty environment in tests so the assertion does not depend on the machine
running them.

Build mechanisms, device lifecycle, and test execution built on these wrappers live in
[`ShipItSwifty/mobile-kits`](https://github.com/ShipItSwifty/mobile-kits).

## Documentation

API documentation: <https://shipitswifty.github.io/cli-wrappers/documentation/>

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT
