# ``AdbKit``

Typed argv builders for the Android Debug Bridge.

## Overview

``Adb`` takes the `adb` executable as `executablePath`. The bare name `adb` (the default) is looked up as
`platform-tools/adb` under `ANDROID_HOME` or `ANDROID_SDK_ROOT` and otherwise left to `PATH`; any other
value is used unchanged. Target a device with ``Adb/device(_:)``, which renders a leading `-s <serial>` and
stays set while you select operations.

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
```

Operations that change a device are marked **Mutating** in their documentation.

Typed shell operations quote their arguments for the device shell. Use ``Adb/shell(_:)`` to send a
complete shell command verbatim, ``Adb/custom(_:)`` for an `adb` operation the wrapper does not model, and
``Adb/trailingArguments(_:)`` to add a flag to a modelled one.

No parameter carries a workflow default: ``Adb/amInstrument(runner:wait:raw:arguments:)`` only waits when
asked, and ``Adb/shellPkill(signal:process:)`` sends `pkill`'s own default signal unless one is named.

## Topics

### Command family

- ``Adb``

### Intents

- ``AdbIntent``
- ``AdbIntentFlag``
- ``AdbIntentExtra``

### Values

- ``AdbSignal``
- ``AdbKeycode``
