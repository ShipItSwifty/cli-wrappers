# ``DeviceCtlKit``

Typed argv builders for every `xcrun devicectl` subcommand.

## Overview

``DeviceCtl`` covers physical-device management: listing devices, installing and launching apps,
copying files, controlling the pasteboard and appearance, simulating location and biometrics, and
managing profiles. Options that group several flags are value types, for example
``DeviceCtlLaunchOptions`` and ``DeviceCtlCopyOptions``; each exposes the `arguments` it renders.

`DeviceCtl(context:launcher:)` runs `xcrun devicectl` by default. Pass
`launcher: .direct(path:)` with the path `xcrun --find devicectl` reports to skip the `xcrun`
lookup on every call.

The output options (`--json-output`, `--timeout`, `--quiet`, `--verbose`,
`--omit-deprecated-fields-in-json`, `--log-output`) persist across operations. Every positional
(an app path, a bundle identifier and the app's arguments, a URL, profile paths) follows a `--`, and
every option value is attached to its option as one `--name=value` argument, so a value that starts
with a dash (a device named `-Lab`, a latitude of `-33.8`) is never read as an option.

Every operation that addresses a device takes `device:` as its first parameter. The parameter after
it is unlabeled only when it is the operation's single subject, the setting, action, or outcome the
operation applies, and its DeviceCtlKit type already names it:
``DeviceCtl/appearance(device:_:)``, ``DeviceCtl/biometrics(device:_:)``,
``DeviceCtl/standby(device:_:duration:)``, ``DeviceCtl/setOrientation(device:_:)``,
``DeviceCtl/rotate(device:_:)``, ``DeviceCtl/simulateLocationRoute(device:_:)``,
``DeviceCtl/overrideStatusBar(device:_:)``, ``DeviceCtl/applyStatusBarPreset(device:_:)``, and
``DeviceCtl/simulateBiometrics(device:_:)``, as in `Simctl.statusBar(device:_:)`. Every other
parameter is labelled: a string, array, number, or Bool (`bundleID:`, `paths:`, `names:`, `url:`,
`scenario:`, `pid:`, `enabled:`), what the operation acts on (`app:`, `domain:`), and option and
filter values (`options:`, `filter:`, `columns:`).

``DeviceCtl/displays(device:stream:)`` has a typed result, ``DeviceCtlDisplays``, for its JSON output. The
`--stream` form prints human-readable text instead, which it does not decode.

Operations that change a device are marked **Mutating** in their documentation.

## Topics

### Command family

- ``DeviceCtl``

### Selecting and filtering devices

- ``DeviceCtlFilterOptions``
- ``DeviceCtlColumnOptions``

### Apps

- ``DeviceCtlAppListOptions``
- ``DeviceCtlAppReference``
- ``DeviceCtlLaunchOptions``
- ``DeviceCtlSanitizer``
- ``DeviceCtlOpenURLOptions``
- ``DeviceCtlSignal``

### Files and pasteboard

- ``DeviceCtlFileDomain``
- ``DeviceCtlCopyOptions``
- ``DeviceCtlPasteboardTransfer``
- ``DeviceCtlPasteboardSync``
- ``DeviceCtlPasteboardDataPolicy``

### Display and appearance

- ``DeviceCtlAppearance``
- ``DeviceCtlAppearanceSettings``
- ``DeviceCtlLookAndFeel``
- ``DeviceCtlTextSize``
- ``DeviceCtlColorFilterType``
- ``DeviceCtlOrientation``
- ``DeviceCtlRotationDirection``
- ``DeviceCtlDisplays``
- ``DeviceCtlDisplay``
- ``DeviceCtlDisplayType``
- ``DeviceCtlDisplaySize``

### Status bar

- ``DeviceCtlStatusBarOverride``
- ``DeviceCtlStatusBarPreset``
- ``DeviceCtlStatusBarDataNetwork``
- ``DeviceCtlStatusBarConnectionMode``
- ``DeviceCtlStatusBarBatteryState``

### Simulation and device state

- ``DeviceCtlLocationRoute``
- ``DeviceCtlBiometricsAction``
- ``DeviceCtlBiometricOutcome``
- ``DeviceCtlStandbyAction``
- ``DeviceCtlRebootStyle``

### Capture

- ``DeviceCtlCaptureCodec``
- ``DeviceCtlMaskPolicy``

### Profiles

- ``DeviceCtlProfileType``
