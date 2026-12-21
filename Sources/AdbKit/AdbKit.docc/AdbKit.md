# ``AdbKit``

Typed argv builders for the Android Debug Bridge.

## Overview

``Adb`` takes the `adb` executable as `executablePath`. The bare name `adb` (the default) is looked up as
`platform-tools/adb` under `ANDROID_HOME` or `ANDROID_SDK_ROOT` and otherwise left to `PATH`; any other
value is used unchanged. Pass `searchesAndroidSDK: false` to skip that lookup, so a bare name is left to `PATH` even when the SDK holds the file. Target a device with ``Adb/device(_:)`` (a serial) or ``Adb/device(selector:)``
(a serial, a transport id, or the only USB or TCP/IP device), which renders a leading global option and
stays set while you select operations. The adb server options (``Adb/serverHost(_:)``,
``Adb/serverPort(_:)``, ``Adb/serverSocket(_:)``) persist the same way.

```swift
let adb = Adb(context: shell).device("emulator-5554")

let launch = adb.amStartActivity(
    AdbIntent(
        component: "com.example.app/.MainActivity",
        extras: [.string("mode", "test"), .bool("debug", true)]
    ),
    wait: true
)
let deepLink = adb.amStartActivity(.view(url: "https://example.com/item/1"))
let animationsOff = adb.settingsPut(.global, key: "window_animation_scale", value: "0")
let crashes = adb.logcat(dump: true, options: [.buffer(.crash), .format(.time)])
```

Operations that change a device or the adb server are marked **Mutating** in their documentation.

The on-device tools are reached through `adb shell`, with methods named after the tool: `am…` (activity
manager), `pm…` (package manager), `settings…`, `input…`, `wm…`, `cmd…`, plus ``Adb/dumpsys(_:timeout:priority:mode:proto:)``,
``Adb/getprop(_:defaultValue:detail:)``, ``Adb/screencap(path:png:allDisplays:display:hintForSeamless:)``, and
``Adb/screenrecord(path:size:bitRate:bugreport:timeLimit:displayID:verbose:)``. Their arguments are quoted
for the device shell. Platform-debugging subcommands of `am`, `pm`, and `wm` are not modelled; the
source files list them.

Use ``Adb/shell(_:escapeCharacter:noStdin:pty:disableExitCodes:)`` for a device command the wrapper does not
model, either as arguments it quotes for the device shell (``AdbShellCommand/arguments(_:)``) or as a command
line sent as-is (``AdbShellCommand/line(_:)``); ``Adb/cmd(_:arguments:waitForService:)`` for a system service's
shell command; ``Adb/custom(_:)`` for an `adb` operation the wrapper does not model; and
``Adb/trailingArguments(_:)`` to add a flag to a modelled one.

```swift
let clear = adb.shell(.arguments(["pm", "clear", "com.example.app"]))
let pipeline = adb.shell(.line("dumpsys window | grep mCurrentFocus"))
```

``AdbIntent`` renders every part as an option (`-p` for its package), so `am` never fills in a launcher
action or category on its own; ``AdbIntent/launcher(package:)`` builds that intent explicitly. String array
and list extras cannot carry every value through `am`; ``AdbIntentExtra`` says what the receiver sees.

No parameter carries a workflow default: ``Adb/amInstrument(runner:wait:raw:user:arguments:options:)`` only
waits when asked, and ``Adb/shellPkill(signal:process:)`` sends `pkill`'s own default signal unless one is
named.

## Topics

### Command family

- ``Adb``

### Device and server

- ``AdbDeviceSelector``
- ``AdbReconnectTarget``
- ``AdbPairTarget``
- ``AdbSocket``
- ``AdbCompression``
- ``AdbSyncPartition``
- ``AdbShellCommand``
- ``AdbShellPTY``
- ``AdbWaitState``
- ``AdbWaitTransport``
- ``AdbRebootTarget``

### Logcat

- ``AdbLogcatOption``
- ``AdbLogBuffer``
- ``AdbLogFormat``

### Intents

- ``AdbIntent``
- ``AdbIntentFlag``
- ``AdbIntentExtra``

### Activity manager

- ``AdbActivityStartOption``
- ``AdbInstrumentOption``
- ``AdbProfilerClockType``
- ``AdbHeapBitmapFormat``
- ``AdbIntentURIFormat``
- ``AdbStandbyBucket``
- ``AdbBackgroundRestrictionLevel``
- ``AdbTrimMemoryLevel``

### Package manager

- ``AdbListPackagesOption``
- ``AdbCompileOption``
- ``AdbCompilerFilter``
- ``AdbCompilationReason``
- ``AdbCompilationPriority``
- ``AdbPackageEnabledState``
- ``AdbPermissionFlag``
- ``AdbUserType``
- ``AdbRemoveUserMode``
- ``AdbAppLinkState``

### Device shell tools

- ``AdbPropertyDetail``
- ``AdbSettingsNamespace``
- ``AdbSettingsResetTarget``
- ``AdbInputSource``
- ``AdbKeyPress``
- ``AdbMotionAction``
- ``AdbInputAxisValue``
- ``AdbDisplaySize``
- ``AdbDisplayDensity``
- ``AdbDisplayScaling``
- ``AdbRotation``
- ``AdbUserRotation``
- ``AdbFixedToUserRotation``
- ``AdbDumpsysTarget``
- ``AdbDumpsysTimeout``
- ``AdbDumpsysPriority``
- ``AdbDumpsysMode``
- ``AdbUimodeNight``
- ``AdbUimodeTimeBoundary``

### Values

- ``AdbSignal``
- ``AdbKeycode``
