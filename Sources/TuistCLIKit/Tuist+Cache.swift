import Foundation
internal import WrapperSupport

// MARK: - Cache and hashing

extension Tuist {
    /// **Mutating**: `tuist cache warm [<options>…] [<targets>…]`: builds cacheable targets as
    /// binaries and stores them in the local cache, and in the remote cache unless `upload` is
    /// `false`.
    ///
    /// The deprecated `--external-only` (use `cacheProfile: .onlyExternal`) and `--print-hashes`
    /// (use ``hashCache(destination:)``) are not modelled.
    ///
    /// - Parameters:
    ///   - targets: Targets to cache, with their dependencies; every internal target when empty.
    ///   - cacheProfile: The cache profile to warm (`--cache-profile`); `nil` keeps the profile
    ///     `Tuist.swift` configures.
    ///   - destination: The destinations to warm (`--destination`); `nil` keeps the tool's default,
    ///     every destination.
    ///   - upload: Upload the binaries to the remote cache (`--upload`) or keep them local
    ///     (`--no-upload`); `nil` keeps the tool's default, which uploads.
    ///   - generateOnly: Generate the project and skip warming (`--generate-only`).
    public func cacheWarm(
        targets: [String] = [],
        cacheProfile: TuistCacheProfile? = nil,
        destination: TuistCacheDestination? = nil,
        upload: Bool? = nil,
        generateOnly: Bool = false
    ) -> Self {
        var args = ArgumentList(["cache", "warm"])
        args.option("--cache-profile", cacheProfile?.rawValue)
        args.option("--destination", destination?.rawValue)
        args.toggle("upload", upload)
        args.flag("--generate-only", generateOnly)
        return select(Operation(leading: args.arguments, shared: [.path, .configuration], tail: targets))
    }

    /// `tuist hash cache [--destination <destination>]`: prints the hashes binary caching uses for
    /// each cacheable target.
    ///
    /// - Parameter destination: The destinations to hash for (`--destination`); `nil` keeps the
    ///   tool's default, every destination.
    public func hashCache(destination: TuistCacheDestination? = nil) -> Self {
        var args = ArgumentList(["hash", "cache"])
        args.option("--destination", destination?.rawValue)
        return select(Operation(leading: args.arguments, shared: [.path, .configuration]))
    }

    /// `tuist hash selective-testing`: prints the hashes selective testing uses for each test target.
    public func hashSelectiveTesting() -> Self {
        select(Operation(leading: ["hash", "selective-testing"], shared: [.path]))
    }

    /// **Mutating**: `tuist setup [<component>]`: sets up a Tuist service on this machine, which
    /// installs a LaunchAgent.
    ///
    /// - Parameter component: The service to set up; every service when `nil`. ``path(_:)``
    ///   renders only for `.cache`.
    public func setup(_ component: TuistSetupComponent? = nil) -> Self {
        let shared: Set<SharedOption> = component == .cache ? [.path] : []
        return select(Operation(leading: ["setup"] + (component.map { [$0.rawValue] } ?? []), shared: shared))
    }

    /// **Mutating**: `tuist teardown <component>`: stops a service ``setup(_:)`` installed and
    /// removes its LaunchAgent.
    ///
    /// - Parameter component: The service to tear down. ``path(_:)`` renders only for `.cache`.
    public func teardown(_ component: TuistSetupComponent) -> Self {
        let shared: Set<SharedOption> = component == .cache ? [.path] : []
        return select(Operation(leading: ["teardown", component.rawValue], shared: shared))
    }

    /// **Mutating**: `tuist registry setup`: configures the project to resolve Swift packages
    /// through the Tuist Registry.
    public func registrySetup() -> Self {
        select(Operation(leading: ["registry", "setup"], shared: [.path]))
    }
}
