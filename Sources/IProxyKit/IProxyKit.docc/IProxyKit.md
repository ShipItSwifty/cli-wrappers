# ``IProxyKit``

Typed argv builders for libusbmuxd's `iproxy`, which forwards a host TCP port to an iOS device.

## Overview

`devicectl` has no port forwarding, so ``IProxy`` is how a host reaches a server running on a
physical device. ``IProxy/forward(_:device:network:source:)`` forwards one or more
``IProxyPortMapping`` values in one process and never exits on its own: spawn it, and tear the
process down when you are done.

```swift
let tunnel = try await IProxy(context: shell)
    .forward([IProxyPortMapping(localPort: 8100, devicePort: 8100)], device: "00008110-000A1B2C3D4E5F60")
    .spawn()
let output = await tunnel.teardownAndWait()
```

The options render before the port mappings, as `iproxy`'s usage lists them. Without `device`,
`iproxy` picks the first device it finds. Pass `network: true` to reach a device over the network
instead of USB, and `source` to listen on an address other than `127.0.0.1`.

## Topics

### Command family

- ``IProxy``

### Values

- ``IProxyPortMapping``
