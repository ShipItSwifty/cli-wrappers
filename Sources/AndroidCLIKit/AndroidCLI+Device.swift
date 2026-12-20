import Foundation
internal import WrapperSupport

// MARK: - Device commands
//
// `android device remote` reserves physical devices hosted by Google and connects them to `adb`.
// Reservations are billed to a Google Cloud project and need a signed-in account (`android auth`).
// The `remote` group's `--project` option renders before the subcommand; `nil` lets the tool use
// the default from its configuration, or print the projects that are ready for streaming.

extension AndroidCLI {

    /// **Mutating**: `android device hub [--device=<target>] [--codec=<codec>]` — Open Android Device
    /// Hub, a desktop window that mirrors and controls connected devices and emulators. The command
    /// starts the window in the background and returns.
    ///
    /// On first use the tool downloads and installs the `device-hub` extension pack. Given the id
    /// of an AVD that is not running, it starts the emulator headless first.
    ///
    /// - Parameters:
    ///   - device: Pass `--device` with a device serial, a `localhost:<port>` endpoint, or an AVD id.
    ///     The tool picks an online device without it.
    ///   - codec: Pass `--codec` with the video codec to request from physical devices. The tool
    ///     defaults to ``AndroidCLIVideoCodec/avc``.
    public func deviceHub(device: String? = nil, codec: AndroidCLIVideoCodec? = nil) -> Self {
        var args = ArgumentList(["device", "hub"])
        args.equalsOption("--codec", codec?.rawValue)
        args.equalsOption("--device", device)
        return operation(args.arguments)
    }

    /// `android device remote projects [--all]` — List the Google Cloud projects the signed-in
    /// account can use for device streaming.
    ///
    /// - Parameter all: Pass `--all` to list every project with its API, permission, and billing
    ///   status, and the issues that keep it from being ready.
    public func deviceRemoteProjects(all: Bool = false) -> Self {
        operation(["device", "remote", "projects"] + flag("--all", all))
    }

    /// `android device remote [--project=<id>] models` — List the device models that can be
    /// reserved, as `<codename>/<api>`.
    ///
    /// - Parameter project: Pass `--project` to list the models available to this Google Cloud
    ///   project.
    public func deviceRemoteModels(project: String? = nil) -> Self {
        operation(remoteArguments(command: "models", project: project).arguments)
    }

    /// **Mutating**: `android device remote [--project=<id>] create [--connect[=false]] [<codename>/<api>]`
    /// — Reserve a physical device, billed to the project, and print the reservation id.
    ///
    /// - Parameters:
    ///   - model: The device to reserve as `<codename>/<api>`, e.g. `tokay/34`, from
    ///     ``deviceRemoteModels(project:)``. `nil` makes the tool list the available devices.
    ///   - connect: `true` passes `--connect` and `false` passes `--connect=false` to only create the
    ///     reservation. `nil` keeps the tool's default: wait for the device and connect it to `adb`.
    ///   - project: Pass `--project` with the Google Cloud project id.
    public func deviceRemoteCreate(model: String? = nil, connect: Bool? = nil, project: String? = nil) -> Self {
        var args = remoteArguments(command: "create", project: project)
        args.explicitBool("--connect", connect)
        if let model {
            args.append(model)
        }
        return operation(args.arguments)
    }

    /// `android device remote [--project=<id>] list [--all] [--short] [<reservation-id>]` — List
    /// reservations.
    ///
    /// - Parameters:
    ///   - reservationID: Print only this reservation, whatever its state.
    ///   - all: Pass `--all` to include reservations that have ended.
    ///   - short: Pass `--short` to print only the reservation ids, one per line.
    ///   - project: Pass `--project` with the Google Cloud project id.
    public func deviceRemoteList(
        reservationID: String? = nil,
        all: Bool = false,
        short: Bool = false,
        project: String? = nil
    ) -> Self {
        var args = remoteArguments(command: "list", project: project)
        args.flag("--all", all)
        args.flag("--short", short)
        if let reservationID {
            args.append(reservationID)
        }
        return operation(args.arguments)
    }

    /// **Mutating**: `android device remote [--project=<id>] connect <reservation-id>` — Wait for a
    /// reservation to be ready and connect its device to `adb` through a background process.
    public func deviceRemoteConnect(reservationID: String, project: String? = nil) -> Self {
        remoteOperation("connect", reservationID: reservationID, project: project)
    }

    /// **Mutating**: `android device remote [--project=<id>] disconnect <reservation-id>` —
    /// Disconnect a reservation's device from `adb`, keeping the reservation.
    public func deviceRemoteDisconnect(reservationID: String, project: String? = nil) -> Self {
        remoteOperation("disconnect", reservationID: reservationID, project: project)
    }

    /// **Mutating**: `android device remote [--project=<id>] extend --duration=<minutes> <reservation-id>`
    /// — Add time, billed to the project, to a reservation that has not ended.
    ///
    /// - Parameters:
    ///   - reservationID: The reservation to extend.
    ///   - duration: The minutes to add.
    ///   - project: Pass `--project` with the Google Cloud project id.
    public func deviceRemoteExtend(reservationID: String, duration: Int, project: String? = nil) -> Self {
        var args = remoteArguments(command: "extend", project: project)
        args.equalsOption("--duration", duration)
        args.append(reservationID)
        return operation(args.arguments)
    }

    /// **Mutating**: `android device remote [--project=<id>] remove <reservation-id>` — End a
    /// reservation and release its device.
    public func deviceRemoteRemove(reservationID: String, project: String? = nil) -> Self {
        remoteOperation("remove", reservationID: reservationID, project: project)
    }

    private func remoteOperation(_ command: String, reservationID: String, project: String?) -> Self {
        var args = remoteArguments(command: command, project: project)
        args.append(reservationID)
        return operation(args.arguments)
    }

    private func remoteArguments(command: String, project: String?) -> ArgumentList {
        var args = ArgumentList(["device", "remote"])
        args.equalsOption("--project", project)
        args.append(command)
        return args
    }
}

/// A video codec ``AndroidCLI/deviceHub(device:codec:)`` requests from physical devices.
///
/// The tool also accepts `h264` as another name for ``avc``.
public enum AndroidCLIVideoCodec: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `avc` (H.264): the tool's default.
    case avc
    /// `hevc` (H.265).
    case hevc
    /// `vp8`.
    case vp8
    /// `vp9`.
    case vp9
    /// `av01` (AV1).
    case av01
}
