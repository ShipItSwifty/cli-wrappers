import Foundation
internal import WrapperSupport

// MARK: - SDK package commands

extension AndroidCLI {

    /// **Mutating**: `android sdk [sdk options] install [options] <package>…` — Install SDK packages.
    ///
    /// - Parameters:
    ///   - packages: SDK package paths, optionally `@<version>`, e.g.
    ///     `["platforms/android-35", "build-tools/35.0.0"]`.
    ///   - beta: Pass `--beta` to include beta packages.
    ///   - canary: Pass `--canary` to include canary packages.
    ///   - force: Pass `--force` to allow downgrading to an older version.
    ///   - noDowngrade: Pass `--no-downgrade` to skip packages that would be downgraded.
    ///   - platform: Pass `--platform` with the target `<os>_<arch>`, e.g. `linux_x86_64`. The tool
    ///     defaults to the host.
    ///   - ignoreOutdatedXMLs: Pass `--ignore-outdated-xmls` to leave other packages' XML files alone.
    public func sdkInstall(
        packages: [String],
        beta: Bool = false,
        canary: Bool = false,
        force: Bool = false,
        noDowngrade: Bool = false,
        platform: String? = nil,
        ignoreOutdatedXMLs: Bool = false
    ) -> Self {
        operation(
            sdkArguments(
                command: "install", values: packages, beta: beta, canary: canary, force: force,
                noDowngrade: noDowngrade, platform: platform, ignoreOutdatedXMLs: ignoreOutdatedXMLs
            ))
    }

    /// **Mutating**: `android sdk [sdk options] update [options] [package]` — Update one package,
    /// or every package when `package` is `nil`.
    ///
    /// The parameters match ``sdkInstall(packages:beta:canary:force:noDowngrade:platform:ignoreOutdatedXMLs:)``.
    public func sdkUpdate(
        package: String? = nil,
        beta: Bool = false,
        canary: Bool = false,
        force: Bool = false,
        noDowngrade: Bool = false,
        platform: String? = nil,
        ignoreOutdatedXMLs: Bool = false
    ) -> Self {
        operation(
            sdkArguments(
                command: "update", values: package.map { [$0] } ?? [], beta: beta, canary: canary, force: force,
                noDowngrade: noDowngrade, platform: platform, ignoreOutdatedXMLs: ignoreOutdatedXMLs
            ))
    }

    /// **Mutating**: `android sdk remove <package>…` — Uninstall SDK packages.
    public func sdkRemove(packages: [String]) -> Self {
        operation(["sdk", "remove"] + packages)
    }

    /// `android sdk list [options] [pattern]` — List installed packages, or available ones with `all`.
    ///
    /// - Parameters:
    ///   - pattern: A package filter.
    ///   - all: Pass `--all` to include every package in the repository.
    ///   - allVersions: Pass `--all-versions` to show every version of each package.
    ///   - beta: Pass `--beta` to include beta packages.
    ///   - canary: Pass `--canary` to include canary packages.
    public func sdkList(
        pattern: String? = nil,
        all: Bool = false,
        allVersions: Bool = false,
        beta: Bool = false,
        canary: Bool = false
    ) -> Self {
        var args = ArgumentList(["sdk", "list"])
        args.flag("--all", all)
        args.flag("--all-versions", allVersions)
        args.flag("--beta", beta)
        args.flag("--canary", canary)
        if let pattern {
            args.append(pattern)
        }
        return operation(args.arguments)
    }

    /// `sdk [--ignore-outdated-xmls] [--platform=<p>] <command> [options] <values>`: the `sdk` group's
    /// own options precede the subcommand.
    private func sdkArguments(
        command: String,
        values: [String],
        beta: Bool,
        canary: Bool,
        force: Bool,
        noDowngrade: Bool,
        platform: String?,
        ignoreOutdatedXMLs: Bool
    ) -> [String] {
        var args = ArgumentList(["sdk"])
        args.flag("--ignore-outdated-xmls", ignoreOutdatedXMLs)
        args.equalsOption("--platform", platform)
        args.append(command)
        args.flag("--beta", beta)
        args.flag("--canary", canary)
        args.flag("--force", force)
        args.flag("--no-downgrade", noDowngrade)
        args.append(contentsOf: values)
        return args.arguments
    }
}
