internal import WrapperSupport

extension XcodeProjCLI {
    /// `xcodeproj pkg list`: every package dependency and the targets that link its products.
    public func packageList() -> Self {
        select(["pkg", "list"])
    }

    /// **Mutating**: `xcodeproj pkg add <requirement> [--product <product> --target <target>] <url>`:
    /// adds a remote package dependency.
    ///
    /// - Parameters:
    ///   - url: The package's repository URL.
    ///   - requirement: The version requirement; `xcodeproj` needs exactly one.
    ///   - link: A product to link into a target in the same step, as ``packageLink(_:package:target:embed:)``
    ///     would; `nil` links nothing.
    public func packageAdd(_ url: String, requirement: XcodeProjPackageRequirement, link: XcodeProjProductLink? = nil) -> Self {
        var flags = ArgumentList(requirement.arguments)
        flags.append(contentsOf: link?.arguments ?? [])
        return select(["pkg", "add"], flags.arguments, positionals: [url])
    }

    /// **Mutating**: `xcodeproj pkg add-local [--product <product> --target <target>] <path>`: adds a
    /// local package dependency.
    ///
    /// - Parameters:
    ///   - path: The package directory, relative to the project directory.
    ///   - link: A product to link into a target in the same step; `nil` links nothing.
    public func packageAddLocal(_ path: String, link: XcodeProjProductLink? = nil) -> Self {
        select(["pkg", "add-local"], link?.arguments ?? [], positionals: [path])
    }

    /// **Mutating**: `xcodeproj pkg remove <name>`: removes a package and every product link to it.
    ///
    /// - Parameter name: The package identity `pkg list` shows.
    public func packageRemove(_ name: String) -> Self {
        select(["pkg", "remove"], positionals: [name])
    }

    /// **Mutating**: `xcodeproj pkg link --package <package> --target <target> [--embed [--no-codesign]]
    /// <product>`: links a package product into a target's Frameworks phase.
    ///
    /// - Parameters:
    ///   - product: The product name.
    ///   - package: The package identity `pkg list` shows.
    ///   - target: The target to link it into.
    ///   - embed: Also embed the product, signed or not; `nil` only links it.
    public func packageLink(_ product: String, package: String, target: String, embed: XcodeProjEmbedding? = nil) -> Self {
        var flags = ArgumentList(["--package=\(package)", "--target=\(target)"])
        flags.append(contentsOf: embed?.arguments ?? [])
        return select(["pkg", "link"], flags.arguments, positionals: [product])
    }

    /// **Mutating**: `xcodeproj pkg unlink [--package <package>] --target <target> <product>`: removes a
    /// product link, and its embedding, from one target.
    ///
    /// - Parameters:
    ///   - product: The product name.
    ///   - package: The package identity, needed only when `product` and `target` match more than one
    ///     link.
    ///   - target: The target to unlink it from.
    public func packageUnlink(_ product: String, package: String? = nil, target: String) -> Self {
        select(["pkg", "unlink"], packageFlags(package: package, target: target), positionals: [product])
    }

    /// **Mutating**: `xcodeproj pkg link-plugin --package <package> --target <target> <plugin>`: runs a
    /// package's build-tool plugin when the target builds.
    ///
    /// - Parameters:
    ///   - plugin: The plugin product name.
    ///   - package: The package identity `pkg list` shows.
    ///   - target: The target that runs the plugin.
    public func packageLinkPlugin(_ plugin: String, package: String, target: String) -> Self {
        select(["pkg", "link-plugin"], packageFlags(package: package, target: target), positionals: [plugin])
    }

    /// **Mutating**: `xcodeproj pkg unlink-plugin [--package <package>] --target <target> <plugin>`.
    ///
    /// - Parameters:
    ///   - plugin: The plugin product name.
    ///   - package: The package identity, needed only when `plugin` and `target` match more than one
    ///     dependency.
    ///   - target: The target that stops running the plugin.
    public func packageUnlinkPlugin(_ plugin: String, package: String? = nil, target: String) -> Self {
        select(["pkg", "unlink-plugin"], packageFlags(package: package, target: target), positionals: [plugin])
    }

    private func packageFlags(package: String?, target: String) -> [String] {
        var flags = ArgumentList()
        flags.attach("--package", package)
        flags.attach("--target", target)
        return flags.arguments
    }
}
