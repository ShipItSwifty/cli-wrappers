import Foundation
internal import WrapperSupport

// MARK: - Cache

extension Pod {
    /// `pod cache list [<name>] [--short]`: prints the download cache as YAML.
    ///
    /// - Parameters:
    ///   - name: Only this pod's caches; every pod when `nil`.
    ///   - short: Print paths relative to the cache root (`--short`).
    public func cacheList(_ name: String? = nil, short: Bool = false) -> Self {
        var args = ArgumentList(["cache", "list"])
        args.append(contentsOf: name.map { [$0] } ?? [])
        args.flag("--short", short)
        return select(Operation(arguments: args.arguments))
    }

    /// **Mutating**: `pod cache clean [<name>] [--all]`: removes cached pods. CocoaPods asks which
    /// version to remove when a pod has several, unless `all` is set, and requires `all` without a
    /// `name`.
    ///
    /// - Parameters:
    ///   - name: The pod whose caches to remove.
    ///   - all: Remove every matching cache without asking (`--all`).
    public func cacheClean(_ name: String? = nil, all: Bool = false) -> Self {
        var args = ArgumentList(["cache", "clean"])
        args.append(contentsOf: name.map { [$0] } ?? [])
        args.flag("--all", all)
        return select(Operation(arguments: args.arguments))
    }
}

// MARK: - Inter-process communication

extension Pod {
    /// `pod ipc spec <path>`: prints a podspec as JSON.
    public func ipcSpec(_ path: String) -> Self {
        select(Operation(arguments: ["ipc", "spec", path]))
    }

    /// `pod ipc podfile <path>`: prints a `Podfile` as YAML.
    public func ipcPodfile(_ path: String) -> Self {
        select(Operation(arguments: ["ipc", "podfile", path], takesProjectDirectory: true))
    }

    /// `pod ipc podfile-json <path>`: prints a `Podfile` as JSON.
    public func ipcPodfileJSON(_ path: String) -> Self {
        select(Operation(arguments: ["ipc", "podfile-json", path], takesProjectDirectory: true))
    }

    /// `pod ipc list`: prints every spec CocoaPods knows as YAML.
    public func ipcList() -> Self {
        select(Operation(arguments: ["ipc", "list"]))
    }

    /// **Mutating**: `pod ipc update-search-index`: rebuilds the search index and prints its path.
    public func ipcUpdateSearchIndex() -> Self {
        select(Operation(arguments: ["ipc", "update-search-index"]))
    }
}

// MARK: - Plugins

extension Pod {
    /// `pod plugins list`: lists the known CocoaPods plugins.
    public func pluginsList() -> Self {
        select(Operation(arguments: ["plugins", "list"], takesSilent: false))
    }

    /// `pod plugins installed`: lists the plugins installed on this machine.
    public func pluginsInstalled() -> Self {
        select(Operation(arguments: ["plugins", "installed"], takesSilent: false))
    }

    /// `pod plugins search <query> [--full]`: searches the known plugins.
    ///
    /// - Parameters:
    ///   - query: A case-insensitive regular expression matched against plugin names.
    ///   - full: Match authors and descriptions too (`--full`).
    public func pluginsSearch(_ query: String, full: Bool = false) -> Self {
        var args = ArgumentList(["plugins", "search", query])
        args.flag("--full", full)
        return select(Operation(arguments: args.arguments, takesSilent: false))
    }
}
