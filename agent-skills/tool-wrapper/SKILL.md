---
name: tool-wrapper
description: Add a new command-line tool wrapper to cli-wrappers, or extend an existing one (XcodeBuildKit, XcrunKit, LLVMCovKit, LLVMProfdataKit, LLDBDAPKit, DeviceCtlKit, XcodeMCPKit, XcodeMCPProtocol, XcodeGenKit, XcodeProjCLIKit, TuistCLIKit, CocoaPodsKit, PlutilKit, AltoolKit, SecurityKit, CodesignKit, NotaryToolKit, StaplerKit, XCSigningToolKit, IProxyKit, XCStringsToolKit, SwiftLintKit, GradleKit, AdbKit, EmulatorKit, AVDManagerKit, SDKManagerKit, BundletoolKit, AndroidCLIKit, ApkAnalyzerKit, ApkSignerKit, ZipalignKit, AAPT2Kit, FlutterKit, ReactNativeKit, SwiftPMKit, BazelKit, FastlaneKit, XCTraceKit, GitCLIKit, JavaCLIKit, NodeCLIKit). Use when a consumer needs a flag, subcommand, or tool the wrappers do not model yet, or when a wrapper's argv looks wrong.
---

# Add or extend a tool wrapper

Each wrapped tool is its own library product (`<Tool>Kit`) that depends on SwiftyShell and the
internal `WrapperSupport` target (declared `package`, imported with `internal import`, so none of
its symbols leak into a consumer). The tools that run through `xcrun` also depend on `XcrunKit`. Wrappers build argv and may include typed decoders for the
tool's own structured output; they run no processes beyond building the command and hold no policy
(retries, defaults chosen for a workflow, error mapping, logging). That belongs to `mobile-kits` or
the consuming app.

## Check the real tool first

The tests assert the argv the code produces, so they pass just as well when the tool rejects it. For
every new or changed operation, before writing the code:

1. Read the installed tool's own help for that subcommand (`<tool> <subcommand> --help`, `man <tool>`)
   and note the tool's version. Check the flag's spelling, its value set, and where it goes.
2. Run the argv in a form that changes nothing: `--help` after it, a missing file, a scratch
   directory. Try a value that starts with a dash and one with a space. Never run a form that boots,
   deletes, installs, signs, uploads, or changes a keychain to check a flag.
3. Where the tool can be driven safely, add the check to `Tests/RealToolTests/`
   ([real-tool tests](#real-tool-tests)).
4. Say in the pull request which tool version each flag was checked against. When the tool is not
   installed, say that, and what the flag was checked against instead (its source, its documentation).

**Flags a tool drops.** A wrapper serves several releases of its tool, so keep an operation that still
works in a release people use, and say in its DocC which release ignores or rejects it and what to
use instead (`SDKManager.licenses()`). Name a flag the tool accepts and ignores explicitly: the exit
status is 0 and the caller cannot tell.

## New tool

Check first that SwiftyShell does not already ship a family for the tool (`Npm`, `Yarn`, `Pnpm`, `Bun`,
`Git`, `Docker`, … in its `Sources/SwiftyShell/`, each behind a package trait). Do not wrap it again
here unless the family cannot express what is needed.

1. Add `("<Tool>Kit", [])` to the `wrappers` list in `Package.swift`; the product and target follow
   from it. Tests go in `Tests/<Tool>KitTests/` and need no manifest change.
2. Add a DocC catalog, `Sources/<Tool>Kit/<Tool>Kit.docc/<Tool>Kit.md`, and a row in the README's
   product table (see [Documentation](#documentation)).
3. `Sources/<Tool>Kit/<Tool>.swift`, following this template:

```swift
import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for `tool`. ...
public struct Tool: RunnableCommandFamily {
    private var spec: CommandSpec
    private var verbose = false
    private var configPath: String?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `tool` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "tool") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `tool` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `tool` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--verbose`.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.verbose = enabled }
    }

    /// `--config <path>`; `nil` removes it.
    public func config(_ path: String?) -> Self {
        modified(self) { $0.configPath = path }
    }

    // MARK: - Operations

    /// `tool sub [--json] <path>`.
    ///
    /// - Parameters:
    ///   - path: The file `sub` acts on.
    ///   - json: Pass `--json` for machine-readable output.
    public func sub(path: String, json: Bool = false) -> Self {
        var args = ArgumentList(["sub"])
        args.flag("--json", json)
        args.append(path)
        return operation(args.arguments)
    }

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// configured options are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `tool` command. Pure: launches nothing.
    public func command() -> Command {
        var options = ArgumentList()
        options.flag("--verbose", verbose)
        options.option("--config", configPath)
        return modified(spec) { $0.arguments += options.arguments }.command()
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}
```

`CommandSpec` renders `prefix + globalArguments + arguments + trailingArguments [+ "--" + passthroughArguments]`.
`select(_:)` replaces `arguments` and clears the trailing and passthrough arguments.

## Rules

### Options and operations

- **Options persist; operations replace.** A wrapper holds two kinds of state. Options
  (`verbose`, a device serial, a typed option list) stay configured when an operation is selected,
  in either call order. Selecting an operation replaces the previous operation together with its
  positionals, `trailingArguments`, and passthrough arguments.
- **An option never reaches an operation that does not take it.** When an option applies to some
  operations only (Tuist `--device`, CocoaPods `--project-directory`), keep it as typed state and
  render it in `command()` only for the operations that accept it. Drop only what an operation
  rejects: xcodebuild's standalone forms (`-exportArchive`, `-create-xcframework`) leave out the
  container, scheme, and build settings but keep the options they accept.
- **Setters are idempotent.** A setter stores typed state (`Bool`, `String?`, an enum) and
  `command()` renders it once; calling it twice never repeats a flag. Only the explicit list
  appenders (`option(_:)`, `options(_:)`, `flag(_:)`, `task(_:)`, `property(_:)`,
  `startupOption(_:)`) append, because their tools accept a repeated option.
- **Argument placement matches the tool.** Keep separate state for parts the tool orders
  (Bazel: startup options, command, options, targets, `--` args; devicectl: options before a
  launched app's bundle id and argv; Gradle: global flags before tasks, task options after their
  task). Render them in `command()`. For simctl `launch` and `spawn`, `trailingArguments` go
  before the device and app argv (`simctl launch <options> <trailing> <device> <bundle id> [app args]`),
  so a flag reaches simctl, not the app.
- **Positionals that may start with `-` go after `--`** (set `passthroughArguments`) when the tool
  accepts `--`, so a leading-dash path or name stays an operand (`llvm-cov`, `llvm-profdata`,
  `xcstringstool`, `swiftlint`, `flutter`, the `android` CLI). Say in the DocC whether `--` is always rendered or only when an
  operand starts with `-`. Bazel, apksigner, apkanalyzer and zipalign render it only when needed,
  and zipalign in build-tools 30.0.3 rejects `--` outright (it accepts it from 33.0.0). A tool with no
  escape (`altool`, `aapt2`) documents writing such a path as `./-name`.
- **A dash-leading value reaches the tool as `--name=value`** when the tool's parser rejects it as a
  separate argument: ArgumentParser tools (`notarytool`, `xcstringstool`, `xcsigningtool`,
  `devicectl`, and the `swift`, `swiftlint` and `xcodeproj` command lines), `xcodegen`, `jest`, Expo's
  `arg`, and
  commander options with an optional value. Use `ArgumentList.equalsOption`. Verify against the real
  tool first, because the rule is not universal: `simctl`'s global options and `xccov` accept only a
  separate value (`--files-for-target -t` works, `--files-for-target=-t` is "invalid option"), and
  `xcresulttool merge` reads `--` as a path while `xcresulttool compare` honours it.
- **The target parameter comes first.** `device:` leads every operation that takes one
  (`DeviceCtl.install(device:path:)`), so call sites read the same across a wrapper.
- **Name a default subcommand when omitting it could misroute a positional.** A group command that
  defaults to a subcommand renders it explicitly: `fastlane trigger <lane>` so a lane named like a
  built-in stays a lane, and Tuist's `generate run`, `build run` and `test run`.
- **A verb that overwrites its input by default takes a required output.** `Plutil.extract` has a
  required `output:`, and the replace-the-input case is documented **Mutating**.
- **Credential labels follow each tool's flags.** `Altool` takes `apiIssuer:` (`--api-issuer`),
  `NotaryTool` takes `issuer:` (`--issuer`); do not unify them.
- **No policy in argv.** Every parameter defaults to the tool's own default and emits nothing at
  that default. A flag the tool needs for a particular workflow (`--parallel`, `--force`,
  `--no-open`, `--json`) is a parameter the caller sets, never a constant in the wrapper.
- **Machine-readable output is opt-in.** `json:`, `machine:`, `compact:` and the like default to
  `false` (the tool's default). The exceptions are a method that runs the command and decodes
  its output itself, and a subcommand that has no other output form (`xccov diff` always renders
  `--json`).
- **Illegal combinations do not compile.** When a flag only applies to some targets or modes, put
  it in the payload of that enum case or the parameters of that static factory
  (`FlutterBuildTarget.ios(simulator:codesign:)`) instead of a parameter that is silently ignored
  elsewhere.
- **Render every `Double` with `fixedNotation(_:)`** (`ArgumentList.option(_:_:)` does it), so a
  small value never reaches a tool as `1e-05`.
- `run()` executes the command and `spawn()` starts it, so name a tool's own `run` or `spawn`
  subcommand differently (`runTarget`, `runApp`, `runIOS`, `spawnProcess`).
- Mark device- or machine-mutating operations **Mutating** in their DocC.
- Secrets in argv are visible in `ps`. Say so in the DocC of any method that takes one, and prefer
  a file or prompting form when the tool offers it (`BundletoolPassword.file`).
- **Hide credentials in errors, as a best effort.** `CommandSpec` masks the argv, captured output, and
  reason of every `ShellError` a wrapper throws. The rules in
  `Sources/WrapperSupport/SensitiveArguments.swift` recognize a credential by its option or name, and
  miss one that is spelled any other way. When a new option can carry a credential, add its command to
  `ErrorRedactionTests`. If the test fails, extend the rules when the spelling is distinctive (an option
  name), and otherwise (a positional) record the value with `spec.select(_:sensitive:)`. The README's
  Credentials section lists what still shows, `Command.description` first; never put that in a message.

### Executables and launchers

- Every wrapper's initializer is `init(context: ShellContext = ShellContext(), executablePath: String = "<tool>")`.
  `executablePath` always names the tool's own executable. Extra launcher parameters come after it
  (`Bundletool(jarPath:javaPath:)`, `Pod(bundlerPath:)`, `Flutter(launcher:)`, which runs `fvm flutter …` for `["fvm"]`).
- Android SDK tools (`adb`, `emulator`, `avdmanager`, `sdkmanager`, `apkanalyzer`, and `android`)
  look up their default: `AndroidSDK.resolve(_:tool:relativePaths:environment:)` searches
  `ANDROID_HOME` / `ANDROID_SDK_ROOT` (read from `context.environment`, never `ProcessInfo`) only
  when `executablePath` is the bare tool name, and uses any other value unchanged. `apkanalyzer` and
  `android` resolve from `cmdline-tools/latest/bin`. The build-tools programs (`aapt2`, `apksigner`,
  `zipalign`) take `init(context:executablePath:buildToolsVersion:)`: they look up
  `build-tools/<version>/<tool>` only when a `buildToolsVersion` is given, and the wrapper never picks
  a version itself. `Gradle` does the same for `gradlew`: the bare default is looked up in the
  project directory, then falls back to `gradle` on `PATH`.
- Tools that normally run through a host program take a launcher instead of `executablePath`,
  because there are two programs to name:
  - xcrun-hosted tools (`Simctl`, `XCResultTool`, `Xccov`, `Agvtool`, `LLVMCov`, `LLVMProfdata`,
    `LLDBDAP`, `DeviceCtl`, `MCPBridge`, `MCPServer`, `LLDBMCP`, `XcodeProjCLI`, `Altool`, `NotaryTool`,
    `Stapler`, `XCSigningTool`, `XCTrace`, `XCStringsTool`):
    `init(context:launcher: XcrunLauncher = .xcrun())`. `.xcrun(path:)` runs `xcrun <tool> …`;
    `.direct(path:)` runs the tool's own executable. `XcrunLauncher` is declared in `XcrunKit`,
    the public module of the xcrun family; every other xcrun-hosted wrapper's package target lists
    `XcrunKit` as a dependency.
  - JavaScript CLIs (`Expo`, `ReactNative`): `init(context:runner: JSPackageRunner = .npx)`, with
    `.direct(path:)` and `.custom(executable:arguments:)` cases, plus
    `.npxPackage`, `.yarnDlx`, `.pnpmDlx`, `.bunxPackage` to run a named package outside a project.
- `WrapperSupport` is not a product. A type that appears in a public signature must be declared in
  a wrapper module.
- `command()` is pure. Resolve the executable at `init`, or take an injected `fileExists:` /
  `environment:` closure for lookups that depend on later builder calls (as `Gradle` does).
- SwiftyShell's `.executable(_:)` already overrides the executable on any family, so do not add a
  `settingExecutablePath`-style method.

### Escape hatches

Every wrapper has exactly these two, with these names:

- `custom(_ arguments: [String])`: selects an operation the wrapper does not model.
- `trailingArguments(_ arguments: [String])`: raw arguments after the selected operation.

Do not add `rawArguments`, `arg`, `args`, `additionalArguments:`, or an untyped `option([String])`.

### Option types

A typed option is a struct with static factories, never an enum with a `custom` case:

```swift
/// A typed `tool` option and its raw arguments.
public struct ToolOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `--quiet`.
    public static let quiet = Self("--quiet")
    /// `--config <path>`.
    public static func config(_ path: String) -> Self { Self("--config", path) }
}
```

- No `precondition`: a wrapper never traps on caller input. An argv the tool rejects is the tool's
  error to report.
- No `custom` factory next to the public initializer; `ToolOption("--flag", "value")` is the escape.
- One overload per option, typed by the tool's value (`jobs(_ count: Int)`,
  `parallelTestingEnabled(_ enabled: Bool)`); no `String` twin.
- An option type models modifiers only. Something that selects what the tool does (an action, a
  container, a subcommand) is an operation method on the wrapper.
- Every value type that renders arguments exposes them as `public var arguments: [String]`.
- A closed value set is an `enum` with `String` raw values (`CaseIterable`); an open set is a
  struct with a public `init(_ rawValue: String)` and static members, or an enum with an
  `.other(String)` case. Check the set against the tool's `--help` or man page; do not invent values.
- Public value types are `Sendable, Equatable, Hashable`.

### Naming

| Concept | Spelling | Not |
| --- | --- | --- |
| Device, simulator, or emulator selector | `device:` (`devices:` for several), the first parameter of the operation | `udid:`, `deviceID:`, `serial:`, an unlabeled first parameter |
| The one subject value of an operation that also takes a device | unlabeled second parameter when its type or name already says what it is (`setOrientation(device:_ orientation:)`) | an unlabeled value that needs a label to be understood (`install(device:path:)`, `uninstall(device:bundleID:)` keep theirs) |
| Apple app identifier | `bundleID:` | `bundleIdentifier:`, `appID:` |
| Android app identifier | `package:` | `applicationID:`, `packageName:` |
| The file or directory an operation acts on | `path:` (`paths:`); unlabeled only when it is the first parameter and the operation's direct object (`verify(_ path:)`, `lint(_ paths:)`) | `at:`, `appAt:`, `appPath:`, `plistPath:`, `xcresultPath:` |
| Any other path | the tool's flag name in lowerCamelCase (`outputPath:` for `--output-path`, `output:` for `--output`) | |
| Boolean option setter | `quiet(_ enabled: Bool = true)` | `quiet()`, `noQuiet()` |
| Tri-state flag (`--x` / `--no-x` / tool default) | `x: Bool? = nil` | two parameters |
| Machine-readable output | the tool's flag name: `json:`, `machine:`, `compact:`, default `false` | `…JSON()` method twins |
| Unmodelled operation | `custom(_:)` | `rawArguments`, `args` |
| Raw arguments after the operation | `trailingArguments(_:)` | `arg`, `additionalArguments:` |
| The tool's own `run` / `spawn` subcommand | `runApp`, `runTarget`, `runIOS`, `spawnProcess` | `run(…)`, `spawn(…)` |
| Other parameters | the tool's flag name in lowerCamelCase | |

One operation has one method. Variants of the same subcommand are parameters, not overloads or
`…Terse` / `…All` / `…JSON` twins.

### WrapperSupport helpers

- `ArgumentList`: `flag`, `option` (String, Int, Double), `equalsOption` (`--name=value`), `toggle`
  (`--name` / `--no-name`), `onOff`, `trueFalse`, `repeated`, `append`. Use it for anything longer
  than two or three terms; a long `+` chain of `[String]` fails with "unable to type-check this
  expression in reasonable time" on Swift 6.2 for Linux.
- The same helpers exist as free functions returning `[String]` for one-liners. Inside a type that
  declares a method of the same name (`option`, `flag`), use `ArgumentList`.
- `CommandSpec` also gives the wrapper a context whose errors hide credentials, so build every wrapper
  on it.
- `fixedNotation(_:)` for doubles, `quoteShellArgument(_:)` for tools that re-join argv into a
  shell line (`adb shell`), `sortedByKey(_:)` to render a dictionary in a stable order.

### Portability

- No `#if os(macOS)` around argv construction: Linux builds and tests every wrapper. Gate only a
  test that runs the real tool.
- Never enable a SwiftyShell trait from this package. Traits unify across the whole build graph,
  and the `Swift` trait adds a type named `Swift` that shadows the standard library module in
  every consumer.

## Tests

In `Tests/<Tool>KitTests/` (all compiled into the single `CLIWrappersTests` target, so suite and
test type names must be unique across tools; filter with `swift test --filter <SuiteName>`):

- Assert the **entire** argv (`command().arguments == [...]`), never `.contains`.
- Build the wrapper hermetically: `Tool(context: ShellContext(environment: [:]), executablePath: "tool")`.
  Nothing may depend on the inherited environment, `ANDROID_HOME`, the installed tools, or the
  real file system; pure helpers take injected inputs (`environment:`, `fileExists:`).
- Per wrapper, cover: every operation's full argv; options persisting across an operation change;
  operation-specific options not reaching other operations; a new operation dropping the previous
  positionals and trailing arguments; each setter called twice; `custom(_:)` and
  `trailingArguments(_:)`; empty arrays; values with spaces and with a leading dash.
- A leading-dash test asserts the argv the real tool accepts (`["--", "-app.apk"]`, `--name=-value`,
  or `./-name`), not merely that the value is one argument: a lone `-app.apk` is one argument and
  still an option to the tool.
- Use Swift Testing `arguments:` with plain values or operation builders.

### Real-tool tests

These run the installed tools and are off unless their variable is set. They act only inside a scratch
directory or in a form that changes nothing.

| Variable | Runs | In CI |
| --- | --- | --- |
| `CLI_GRAMMAR_TESTS=1` | `Tests/RealToolTests/`: `android`, `flutter`, `xcodegen`, `jest`, and `keytool`, each skipped when it is not on `PATH` | macOS job, whose runner has only `keytool`: run the others locally |
| `XCODE_CLI_SMOKE_TESTS=1` | The Xcode tools, read-only | Xcode 27 job |
| `DEVICECTL_GRAMMAR_TESTS=1` | Every catalogued `devicectl` command against a device that does not exist | Xcode 27 job |

## Documentation

- Every public declaration has a doc comment; `swift format lint --strict` enforces it. Once a doc
  comment names one parameter, its `- Parameters:` list names all of them, or the DocC build fails.
- The module's catalog, `Sources/<Tool>Kit/<Tool>Kit.docc/<Tool>Kit.md`, has the module's symbol
  link as its title, a one-line abstract, and an Overview: how the executable or launcher is
  chosen, which state persists across operations, one sample, and anything the caller must know
  (long-running operations to spawn, secrets in argv, **Mutating** operations). Its Topics list the
  module's public types; a link that does not resolve fails the docs build.
- Every `swift` code block in the README, a catalog, or a doc comment must also appear, line for
  line, in a file under `Tests/DocumentationSnippetTests/` (`<Tool>KitSnippets.swift`, an enum of
  static functions that are never called). Take free values such as `shell` as parameters and
  write `_ = value` after the sample for each result it binds. A sample that lists `import` lines
  goes in its own file with exactly those imports. Bind every result in a sample
  (`let output = try await … .run()`), because a dropped result is a warning and CI builds with
  warnings as errors.
