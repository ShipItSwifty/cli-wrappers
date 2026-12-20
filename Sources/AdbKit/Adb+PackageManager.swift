import Foundation
internal import WrapperSupport

// `adb shell pm …`: package queries, intent resolution, permissions, enabled state, users, dexopt,
// and app links. Every argument is quoted for the device shell.
//
// Not modelled (use `install`/`install-multiple` on the host side, or select them with `shell(_:)`):
// the session-based install commands (install, install-existing, install-create, install-write,
// install-remove, install-add-session, install-set/get-pre-verified-domains, install-commit,
// install-abandon), dump-package, list staged-sessions, set/get-install-location, move-package,
// move-primary-storage, hide, unhide, unstop, suspend, unsuspend, set/get-distracting-restriction,
// set-permission-enforced, get-privapp-permissions, get-privapp-deny-permissions,
// get-oem-permissions, get-signature-permission-allowlist, get-shared-uid-allowlist, trim-caches,
// mark-guest-for-deletion, rename-user, set/get-user-restriction, get-max-users,
// get-max-running-users, get-instantapp-resolver, set/get-harmful-app-warning, get-moduleinfo,
// log-visibility, set-silent-updates-policy, clear-package-preferred-activities,
// wait-for-handler, wait-for-background-handler, get-domain-verification-agent,
// get-package-storage-stats, delete-dexopt, bg-dexopt-job, snapshot-profile, dump-profiles, art.
extension Adb {
    // MARK: - Queries

    /// `adb shell pm list packages [<option>...] [<filter>]` — List installed packages.
    ///
    /// ```swift
    /// let thirdParty = adb.pmListPackages(filter: "example", options: [.thirdPartyOnly, .showVersionCode])
    /// ```
    ///
    /// - Parameters:
    ///   - filter: Only list packages whose name contains this text.
    ///   - options: The `pm list packages` options, in the order given.
    public func pmListPackages(filter: String? = nil, options: [AdbListPackagesOption] = []) -> Self {
        var args = ArgumentList(["pm", "list", "packages"])
        args.append(contentsOf: options.flatMap(\.arguments))
        if let filter {
            args.append(filter)
        }
        return shellOperation(args.arguments)
    }

    /// `adb shell pm list features` — List the system's features.
    public func pmListFeatures() -> Self {
        shellOperation(["pm", "list", "features"])
    }

    /// `adb shell pm list instrumentation [-f] [<target-package>]` — List test packages.
    ///
    /// - Parameters:
    ///   - targetPackage: Only list the test packages that target this package.
    ///   - showFile: Pass `-f` to show each test package's APK file.
    public func pmListInstrumentation(targetPackage: String? = nil, showFile: Bool = false) -> Self {
        shellOperation(["pm", "list", "instrumentation"] + flag("-f", showFile) + (targetPackage.map { [$0] } ?? []))
    }

    /// `adb shell pm list libraries [-v]` — List the system libraries.
    ///
    /// - Parameter verbose: Pass `-v` to show each library's location.
    public func pmListLibraries(verbose: Bool = false) -> Self {
        shellOperation(["pm", "list", "libraries"] + flag("-v", verbose))
    }

    /// `adb shell pm list permission-groups` — List the known permission groups.
    public func pmListPermissionGroups() -> Self {
        shellOperation(["pm", "list", "permission-groups"])
    }

    /// `adb shell pm list permissions [-g] [-f] [-s] [-d] [-u] [<group>]` — List the known
    /// permissions.
    ///
    /// - Parameters:
    ///   - group: Only list the permissions in this group.
    ///   - organizeByGroup: Pass `-g` to organize the list by group.
    ///   - allInformation: Pass `-f` to print all information.
    ///   - summary: Pass `-s` for a short summary.
    ///   - dangerousOnly: Pass `-d` to list only dangerous permissions.
    ///   - userVisibleOnly: Pass `-u` to list only the permissions users see.
    public func pmListPermissions(
        group: String? = nil,
        organizeByGroup: Bool = false,
        allInformation: Bool = false,
        summary: Bool = false,
        dangerousOnly: Bool = false,
        userVisibleOnly: Bool = false
    ) -> Self {
        var args = ArgumentList(["pm", "list", "permissions"])
        args.flag("-g", organizeByGroup)
        args.flag("-f", allInformation)
        args.flag("-s", summary)
        args.flag("-d", dangerousOnly)
        args.flag("-u", userVisibleOnly)
        if let group {
            args.append(group)
        }
        return shellOperation(args.arguments)
    }

    /// `adb shell pm list users` — List the device's users.
    public func pmListUsers() -> Self {
        shellOperation(["pm", "list", "users"])
    }

    /// `adb shell pm path [--user <id>] <package>` — Print the paths of the package's APKs.
    public func pmPath(package: String, user: String? = nil) -> Self {
        shellOperation(["pm", "path"] + option("--user", user) + [package])
    }

    /// `adb shell pm dump <package>` — Print the system state associated with the package.
    public func pmDump(package: String) -> Self {
        shellOperation(["pm", "dump", package])
    }

    /// `adb shell pm has-feature <feature> [<version>]` — Print `true` and exit 0 when the system
    /// has the feature, else print `false` and exit 1.
    public func pmHasFeature(_ feature: String, version: Int? = nil) -> Self {
        shellOperation(["pm", "has-feature", feature] + (version.map { [String($0)] } ?? []))
    }

    // MARK: - Intent resolution

    /// `adb shell pm resolve-activity [--brief] [--components] [--query-flags <flags>] [--user <id>] <intent>`
    /// — Print the activity an intent resolves to.
    ///
    /// ```swift
    /// let resolved = adb.pmResolveActivity(
    ///     AdbIntent(action: "android.intent.action.MAIN", categories: ["android.intent.category.LAUNCHER"], package: "com.example.app"),
    ///     brief: true
    /// )
    /// ```
    ///
    /// - Parameters:
    ///   - intent: The intent to resolve; ``AdbIntent/package`` limits it to one app.
    ///   - brief: Pass `--brief` to print only the priority line and the component.
    ///   - components: Pass `--components` to print only the component names.
    ///   - queryFlags: Pass `--query-flags` with `PackageManager.ResolveInfoFlags` bits.
    ///   - user: Pass `--user <id>`.
    public func pmResolveActivity(
        _ intent: AdbIntent,
        brief: Bool = false,
        components: Bool = false,
        queryFlags: Int? = nil,
        user: String? = nil
    ) -> Self {
        intentQuery("resolve-activity", intent, brief: brief, components: components, queryFlags: queryFlags, user: user)
    }

    /// `adb shell pm query-activities [--brief] [--components] [--query-flags <flags>] [--user <id>] <intent>`
    /// — Print every activity that can handle an intent.
    ///
    /// Parameters as in ``pmResolveActivity(_:brief:components:queryFlags:user:)``.
    public func pmQueryActivities(
        _ intent: AdbIntent,
        brief: Bool = false,
        components: Bool = false,
        queryFlags: Int? = nil,
        user: String? = nil
    ) -> Self {
        intentQuery("query-activities", intent, brief: brief, components: components, queryFlags: queryFlags, user: user)
    }

    /// `adb shell pm query-services [--brief] [--components] [--query-flags <flags>] [--user <id>] <intent>`
    /// — Print every service that can handle an intent.
    ///
    /// Parameters as in ``pmResolveActivity(_:brief:components:queryFlags:user:)``.
    public func pmQueryServices(
        _ intent: AdbIntent,
        brief: Bool = false,
        components: Bool = false,
        queryFlags: Int? = nil,
        user: String? = nil
    ) -> Self {
        intentQuery("query-services", intent, brief: brief, components: components, queryFlags: queryFlags, user: user)
    }

    /// `adb shell pm query-receivers [--brief] [--components] [--query-flags <flags>] [--user <id>] <intent>`
    /// — Print every broadcast receiver that can handle an intent.
    ///
    /// Parameters as in ``pmResolveActivity(_:brief:components:queryFlags:user:)``.
    public func pmQueryReceivers(
        _ intent: AdbIntent,
        brief: Bool = false,
        components: Bool = false,
        queryFlags: Int? = nil,
        user: String? = nil
    ) -> Self {
        intentQuery("query-receivers", intent, brief: brief, components: components, queryFlags: queryFlags, user: user)
    }

    // MARK: - Package state

    /// **Mutating**: `adb shell pm uninstall [-k] [--user <id>] [--versionCode <code>] <package> [<split>...]`
    /// — Remove a package, or only some of its splits.
    ///
    /// - Parameters:
    ///   - package: The package to remove.
    ///   - keepData: Pass `-k` to keep the data and cache directories.
    ///   - user: Pass `--user <id>` to remove the app for one user.
    ///   - versionCode: Pass `--versionCode` to uninstall only that version.
    ///   - splits: Remove only these splits.
    public func pmUninstall(
        package: String,
        keepData: Bool = false,
        user: String? = nil,
        versionCode: Int? = nil,
        splits: [String] = []
    ) -> Self {
        var args = ArgumentList(["pm", "uninstall"])
        args.flag("-k", keepData)
        args.option("--user", user)
        args.option("--versionCode", versionCode)
        args.append(package)
        args.append(contentsOf: splits)
        return shellOperation(args.arguments)
    }

    /// **Mutating**: `adb shell pm clear [--user <id>] [--cache-only] <package>` — Delete a package's
    /// data and cache.
    ///
    /// - Parameters:
    ///   - package: The package to clear.
    ///   - user: Pass `--user <id>` to clear one user's data.
    ///   - cacheOnly: Pass `--cache-only` to clear only the cache.
    public func pmClear(package: String, user: String? = nil, cacheOnly: Bool = false) -> Self {
        shellOperation(["pm", "clear"] + option("--user", user) + flag("--cache-only", cacheOnly) + [package])
    }

    /// **Mutating**: `adb shell pm enable|disable|disable-user|disable-until-used|default-state [--user <id>] <package-or-component>`
    /// — Change the enabled state of a package or component.
    ///
    /// - Parameters:
    ///   - state: The state to set.
    ///   - package: A package, or a component written as `package/class`.
    ///   - user: Pass `--user <id>`.
    public func pmSetEnabledState(_ state: AdbPackageEnabledState, package: String, user: String? = nil) -> Self {
        shellOperation(["pm", state.rawValue] + option("--user", user) + [package])
    }

    /// **Mutating**: `adb shell pm set-home-activity [--user <id>] <component>` — Set the default
    /// home activity (launcher).
    ///
    /// - Parameters:
    ///   - component: A package or `package/class`; only the package matters.
    ///   - user: Pass `--user <id>`.
    public func pmSetHomeActivity(component: String, user: String? = nil) -> Self {
        shellOperation(["pm", "set-home-activity"] + option("--user", user) + [component])
    }

    /// **Mutating**: `adb shell pm set-installer <package> <installer>` — Set the installer package
    /// name recorded for a package.
    public func pmSetInstaller(package: String, installer: String) -> Self {
        shellOperation(["pm", "set-installer", package, installer])
    }

    /// **Mutating**: `adb shell pm uninstall-system-updates [<package>]` — Remove the updates to a
    /// system app, or to every system app when `package` is `nil`.
    public func pmUninstallSystemUpdates(package: String? = nil) -> Self {
        shellOperation(["pm", "uninstall-system-updates"] + (package.map { [$0] } ?? []))
    }

    /// **Mutating**: `adb shell pm archive [--user <id>] <package>` — Archive an app: remove its APKs
    /// and cache, keep its data.
    public func pmArchive(package: String, user: String? = nil) -> Self {
        shellOperation(["pm", "archive"] + option("--user", user) + [package])
    }

    /// **Mutating**: `adb shell pm request-unarchive [--user <id>] <package>` — Ask the responsible
    /// installer to unarchive an app.
    public func pmRequestUnarchive(package: String, user: String? = nil) -> Self {
        shellOperation(["pm", "request-unarchive"] + option("--user", user) + [package])
    }

    // MARK: - Permissions

    /// **Mutating**: `adb shell pm grant [--user <id>] <package> <permission>` — Grant a runtime
    /// permission.
    public func pmGrantPermission(package: String, permission: String, user: String? = nil) -> Self {
        shellOperation(["pm", "grant"] + option("--user", user) + [package, permission])
    }

    /// **Mutating**: `adb shell pm grant [--user <id>] --all-permissions [<package>]` — Grant every
    /// missing runtime permission to a package, or to every package when `package` is `nil`.
    public func pmGrantAllPermissions(package: String? = nil, user: String? = nil) -> Self {
        shellOperation(["pm", "grant"] + option("--user", user) + ["--all-permissions"] + (package.map { [$0] } ?? []))
    }

    /// **Mutating**: `adb shell pm revoke [--user <id>] <package> <permission>` — Revoke a runtime
    /// permission.
    public func pmRevokePermission(package: String, permission: String, user: String? = nil) -> Self {
        shellOperation(["pm", "revoke"] + option("--user", user) + [package, permission])
    }

    /// **Mutating**: `adb shell pm set-permission-flags [--user <id>] <package> <permission> <flag>...`
    /// — Set flags on a runtime permission.
    public func pmSetPermissionFlags(
        package: String,
        permission: String,
        flags: [AdbPermissionFlag],
        user: String? = nil
    ) -> Self {
        shellOperation(["pm", "set-permission-flags"] + option("--user", user) + [package, permission] + flags.map(\.rawValue))
    }

    /// **Mutating**: `adb shell pm clear-permission-flags [--user <id>] <package> <permission> <flag>...`
    /// — Clear flags on a runtime permission.
    public func pmClearPermissionFlags(
        package: String,
        permission: String,
        flags: [AdbPermissionFlag],
        user: String? = nil
    ) -> Self {
        shellOperation(["pm", "clear-permission-flags"] + option("--user", user) + [package, permission] + flags.map(\.rawValue))
    }

    /// **Mutating**: `adb shell pm reset-permissions` — Revert every runtime permission to its
    /// default state.
    public func pmResetPermissions() -> Self {
        shellOperation(["pm", "reset-permissions"])
    }

    // MARK: - Users

    /// **Mutating**: `adb shell pm create-user [--profileOf <id>] [--managed | --restricted | --guest | --user-type <type>] [--ephemeral] [--for-testing] [--pre-create-only] <name>`
    /// — Create a user and print its id.
    ///
    /// - Parameters:
    ///   - name: The user's name.
    ///   - userType: The kind of user; `nil` leaves `pm`'s default, a full secondary user.
    ///   - profileOf: Pass `--profileOf` to create a profile of this user.
    ///   - ephemeral: Pass `--ephemeral`.
    ///   - forTesting: Pass `--for-testing`.
    ///   - preCreateOnly: Pass `--pre-create-only`.
    public func pmCreateUser(
        name: String,
        userType: AdbUserType? = nil,
        profileOf: Int? = nil,
        ephemeral: Bool = false,
        forTesting: Bool = false,
        preCreateOnly: Bool = false
    ) -> Self {
        var args = ArgumentList(["pm", "create-user"])
        args.option("--profileOf", profileOf)
        args.append(contentsOf: userType?.arguments ?? [])
        args.flag("--ephemeral", ephemeral)
        args.flag("--for-testing", forTesting)
        args.flag("--pre-create-only", preCreateOnly)
        args.append(name)
        return shellOperation(args.arguments)
    }

    /// **Mutating**: `adb shell pm remove-user [--set-ephemeral-if-in-use | --wait] <id>` — Remove a
    /// user and all of its data.
    public func pmRemoveUser(_ userID: Int, mode: AdbRemoveUserMode? = nil) -> Self {
        shellOperation(["pm", "remove-user"] + (mode.map { [$0.rawValue] } ?? []) + [String(userID)])
    }

    // MARK: - Dexopt

    /// **Mutating**: `adb shell pm compile [<option>...] (-a | <package>)` — Dexopt a package, or
    /// every package.
    ///
    /// ```swift
    /// // Compile with the installed Baseline Profile
    /// let compiled = adb.pmCompile(package: "com.example.app", options: [.force, .compilerFilter(.speedProfile)])
    ///
    /// // Reset to the post-install state
    /// let reset = adb.pmCompile(package: "com.example.app", options: [.reset])
    /// ```
    ///
    /// - Parameters:
    ///   - package: The package to dexopt; `nil` passes `-a` for every package.
    ///   - options: The `pm compile` options, in the order given.
    public func pmCompile(package: String?, options: [AdbCompileOption] = []) -> Self {
        shellOperation(["pm", "compile"] + options.flatMap(\.arguments) + [package ?? "-a"])
    }

    // MARK: - App links

    /// `adb shell pm get-app-links [--user <id>] [<package>]` — Print the domain verification state
    /// of a package, or of every package when `package` is `nil`.
    ///
    /// - Parameters:
    ///   - package: The package to print.
    ///   - user: Pass `--user <id>` to include that user's selections.
    public func pmGetAppLinks(package: String? = nil, user: String? = nil) -> Self {
        shellOperation(["pm", "get-app-links"] + option("--user", user) + (package.map { [$0] } ?? []))
    }

    /// **Mutating**: `adb shell pm reset-app-links [--user <id>] [<package>]` — Reset the domain
    /// verification state of a package, or of every package when `package` is `nil` or `all`.
    ///
    /// - Parameters:
    ///   - package: The package to reset, or `all`.
    ///   - user: Pass `--user <id>` to reset that user's selections instead.
    public func pmResetAppLinks(package: String? = nil, user: String? = nil) -> Self {
        shellOperation(["pm", "reset-app-links"] + option("--user", user) + (package.map { [$0] } ?? []))
    }

    /// **Mutating**: `adb shell pm verify-app-links [--re-verify] [<package>]` — Request domain
    /// verification for a package, or for every package when `package` is `nil`.
    ///
    /// - Parameters:
    ///   - package: The package to verify.
    ///   - reVerify: Pass `--re-verify` to send the request even if a response is recorded.
    public func pmVerifyAppLinks(package: String? = nil, reVerify: Bool = false) -> Self {
        shellOperation(["pm", "verify-app-links"] + flag("--re-verify", reVerify) + (package.map { [$0] } ?? []))
    }

    /// **Mutating**: `adb shell pm set-app-links [--package <package>] <state> <domain>...` — Set the
    /// verification state of domains.
    ///
    /// - Parameters:
    ///   - state: The state to record.
    ///   - domains: The domains to change, or `["all"]`.
    ///   - package: Pass `--package` with a package or `all`.
    public func pmSetAppLinks(state: AdbAppLinkState, domains: [String], package: String? = nil) -> Self {
        shellOperation(["pm", "set-app-links"] + option("--package", package) + [state.rawValue] + domains)
    }

    /// **Mutating**: `adb shell pm set-app-links-user-selection --user <id> [--package <package>] <enabled> <domain>...`
    /// — Set a user's selection for domains.
    ///
    /// - Parameters:
    ///   - user: The user whose selections change.
    ///   - enabled: Whether to approve the domains.
    ///   - domains: The domains to change, or `["all"]`.
    ///   - package: Pass `--package` with the package to change.
    public func pmSetAppLinksUserSelection(
        user: String,
        enabled: Bool,
        domains: [String],
        package: String? = nil
    ) -> Self {
        shellOperation(
            ["pm", "set-app-links-user-selection", "--user", user] + option("--package", package)
                + [enabled ? "true" : "false"] + domains)
    }

    /// **Mutating**: `adb shell pm set-app-links-allowed --user <id> [--package <package>] <allowed>` —
    /// Toggle whether a package may open auto-verified links.
    ///
    /// - Parameters:
    ///   - user: The user whose setting changes.
    ///   - allowed: Whether the package may open auto-verified links.
    ///   - package: Pass `--package` with a package or `all`; `nil` resets every package.
    public func pmSetAppLinksAllowed(user: String, allowed: Bool, package: String? = nil) -> Self {
        shellOperation(
            ["pm", "set-app-links-allowed", "--user", user] + option("--package", package) + [allowed ? "true" : "false"])
    }

    /// `adb shell pm get-app-link-owners [--user <id>] [--package <package>] [<domain>...]` — Print
    /// the owners of domains, from low to high priority.
    ///
    /// - Parameters:
    ///   - domains: The domains to query.
    ///   - user: Pass `--user <id>`.
    ///   - package: Pass `--package` to also print every web domain the package declares, or `all`.
    public func pmGetAppLinkOwners(domains: [String] = [], user: String? = nil, package: String? = nil) -> Self {
        shellOperation(["pm", "get-app-link-owners"] + option("--user", user) + option("--package", package) + domains)
    }

    // MARK: - Private

    private func intentQuery(
        _ subcommand: String,
        _ intent: AdbIntent,
        brief: Bool,
        components: Bool,
        queryFlags: Int?,
        user: String?
    ) -> Self {
        var args = ArgumentList(["pm", subcommand])
        args.flag("--brief", brief)
        args.flag("--components", components)
        args.option("--query-flags", queryFlags)
        args.option("--user", user)
        args.append(contentsOf: intent.arguments)
        return shellOperation(args.arguments)
    }
}
