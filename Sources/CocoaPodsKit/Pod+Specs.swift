import Foundation
internal import WrapperSupport

// MARK: - Spec repos

extension Pod {
    /// `pod repo list [--count-only]`: lists the spec repos.
    ///
    /// - Parameter countOnly: Print only the number of repos (`--count-only`).
    public func repoList(countOnly: Bool = false) -> Self {
        var args = ArgumentList(["repo", "list"])
        args.flag("--count-only", countOnly)
        return select(Operation(arguments: args.arguments))
    }

    /// **Mutating**: `pod repo add <name> <url> [<branch>] [--progress]`: clones a git spec repo.
    ///
    /// - Parameters:
    ///   - name: The local name of the repo.
    ///   - url: The git URL.
    ///   - branch: The branch to check out; the remote's default when `nil`.
    ///   - progress: Show the clone progress (`--progress`).
    public func repoAdd(name: String, url: String, branch: String? = nil, progress: Bool = false) -> Self {
        var args = ArgumentList(["repo", "add", name, url])
        args.append(contentsOf: branch.map { [$0] } ?? [])
        args.flag("--progress", progress)
        return select(Operation(arguments: args.arguments))
    }

    /// **Mutating**: `pod repo add-cdn <name> <url>`: adds a spec repo served from a CDN.
    ///
    /// - Parameters:
    ///   - name: The local name of the repo.
    ///   - url: The CDN URL.
    public func repoAddCDN(name: String, url: String) -> Self {
        select(Operation(arguments: ["repo", "add-cdn", name, url]))
    }

    /// **Mutating**: `pod repo update [<name>]`: updates a spec repo.
    ///
    /// - Parameter name: The repo to update; every repo when `nil`.
    public func repoUpdate(_ name: String? = nil) -> Self {
        select(Operation(arguments: ["repo", "update"] + (name.map { [$0] } ?? [])))
    }

    /// **Mutating**: `pod repo remove <name>`: removes a spec repo.
    public func repoRemove(_ name: String) -> Self {
        select(Operation(arguments: ["repo", "remove", name]))
    }

    /// `pod repo lint [<nameOrDirectory>] [--only-errors]`: validates every spec in a repo.
    ///
    /// - Parameters:
    ///   - nameOrDirectory: The repo name or directory; every repo when `nil`.
    ///   - onlyErrors: Report errors only (`--only-errors`).
    public func repoLint(_ nameOrDirectory: String? = nil, onlyErrors: Bool = false) -> Self {
        var args = ArgumentList(["repo", "lint"])
        args.append(contentsOf: nameOrDirectory.map { [$0] } ?? [])
        args.flag("--only-errors", onlyErrors)
        return select(Operation(arguments: args.arguments))
    }

    /// **Mutating**: `pod repo push <repo> [<path>] [<options>…]`: validates a podspec, commits it
    /// to a spec repo, and pushes the repo to its remote.
    ///
    /// - Parameters:
    ///   - repo: The spec repo to push to.
    ///   - path: The podspec; every `*.podspec` in the current directory when `nil`.
    ///   - options: Lint and push options.
    public func repoPush(_ repo: String, path: String? = nil, options: PodRepoPushOptions = PodRepoPushOptions()) -> Self {
        var args = ArgumentList(["repo", "push", repo])
        args.append(contentsOf: path.map { [$0] } ?? [])
        args.append(contentsOf: options.arguments)
        return select(Operation(arguments: args.arguments))
    }
}

// MARK: - Specs

extension Pod {
    /// `pod spec lint [<paths>…] [<options>…]`: validates podspecs, building them against their
    /// published sources.
    ///
    /// - Parameters:
    ///   - paths: Podspec paths, directories, or URLs; the podspecs in the current directory when
    ///     empty.
    ///   - options: Lint options.
    public func specLint(_ paths: [String] = [], options: PodLintOptions = PodLintOptions()) -> Self {
        select(Operation(arguments: ["spec", "lint"] + paths + options.arguments))
    }

    /// `pod lib lint [<paths>…] [<options>…]`: validates a pod against its local sources.
    ///
    /// - Parameters:
    ///   - paths: Podspec paths; the podspecs in the current directory when empty.
    ///   - options: Lint options.
    ///   - includePodspecs: A glob of ancillary podspecs referenced through `:path`
    ///     (`--include-podspecs`).
    ///   - externalPodspecs: A glob of ancillary podspecs referenced through `:podspec`
    ///     (`--external-podspecs`).
    public func libLint(
        _ paths: [String] = [],
        options: PodLintOptions = PodLintOptions(),
        includePodspecs: String? = nil,
        externalPodspecs: String? = nil
    ) -> Self {
        var args = ArgumentList(["lib", "lint"])
        args.append(contentsOf: paths)
        args.append(contentsOf: options.arguments)
        args.equalsOption("--include-podspecs", includePodspecs)
        args.equalsOption("--external-podspecs", externalPodspecs)
        return select(Operation(arguments: args.arguments))
    }

    /// `pod spec cat <query> [--regex] [--version=<version>]`: prints a podspec from the spec repos.
    ///
    /// Not modelled: `--show-all`, which asks which version to print.
    ///
    /// - Parameters:
    ///   - query: The pod name.
    ///   - regex: Interpret `query` as a regular expression (`--regex`).
    ///   - version: The version to print (`--version`); the latest when `nil`.
    public func specCat(_ query: String, regex: Bool = false, version: String? = nil) -> Self {
        var args = ArgumentList(["spec", "cat", query])
        args.flag("--regex", regex)
        args.equalsOption("--version", version)
        return select(Operation(arguments: args.arguments))
    }

    /// `pod spec which <query> [--regex] [--show-all] [--version=<version>]`: prints the path of a
    /// podspec in the spec repos.
    ///
    /// - Parameters:
    ///   - query: The pod name.
    ///   - regex: Interpret `query` as a regular expression (`--regex`).
    ///   - showAll: Print the path of every version (`--show-all`).
    ///   - version: The version to locate (`--version`); the latest when `nil`.
    public func specWhich(_ query: String, regex: Bool = false, showAll: Bool = false, version: String? = nil) -> Self {
        var args = ArgumentList(["spec", "which", query])
        args.flag("--regex", regex)
        args.flag("--show-all", showAll)
        args.equalsOption("--version", version)
        return select(Operation(arguments: args.arguments))
    }

    /// **Mutating**: `pod spec create <name> [<url>]`: writes a `<name>.podspec` stub in the current
    /// directory.
    ///
    /// - Parameters:
    ///   - name: The pod name, or a GitHub repository URL to prefill the spec from.
    ///   - url: A GitHub repository URL to prefill the spec from, when `name` is a name.
    public func specCreate(_ name: String, url: String? = nil) -> Self {
        select(Operation(arguments: ["spec", "create", name] + (url.map { [$0] } ?? [])))
    }
}

// MARK: - Trunk

extension Pod {
    /// **Mutating**: `pod trunk push [<path>] [<options>…]`: validates a podspec and publishes it to
    /// the CocoaPods trunk. Needs a registered trunk session or `COCOAPODS_TRUNK_TOKEN`.
    ///
    /// - Parameters:
    ///   - path: The podspec or the directory holding it; the current directory when `nil`.
    ///   - allowWarnings: Publish even with lint warnings (`--allow-warnings`).
    ///   - useLibraries: Lint with the spec installed as a static library (`--use-libraries`).
    ///   - useModularHeaders: Lint with modular headers (`--use-modular-headers`).
    ///   - swiftVersion: The `SWIFT_VERSION` to lint with (`--swift-version`).
    ///   - skipImportValidation: Skip checking that the pod can be imported
    ///     (`--skip-import-validation`).
    ///   - skipTests: Skip building and running tests during lint (`--skip-tests`).
    ///   - synchronous: Validate against recently pushed pods it depends on (`--synchronous`).
    public func trunkPush(
        _ path: String? = nil,
        allowWarnings: Bool = false,
        useLibraries: Bool = false,
        useModularHeaders: Bool = false,
        swiftVersion: String? = nil,
        skipImportValidation: Bool = false,
        skipTests: Bool = false,
        synchronous: Bool = false
    ) -> Self {
        var args = ArgumentList(["trunk", "push"])
        args.append(contentsOf: path.map { [$0] } ?? [])
        args.flag("--allow-warnings", allowWarnings)
        args.flag("--use-libraries", useLibraries)
        args.flag("--use-modular-headers", useModularHeaders)
        args.equalsOption("--swift-version", swiftVersion)
        args.flag("--skip-import-validation", skipImportValidation)
        args.flag("--skip-tests", skipTests)
        args.flag("--synchronous", synchronous)
        return select(Operation(arguments: args.arguments))
    }

    /// `pod trunk info <name>`: prints information about a published pod.
    public func trunkInfo(_ name: String) -> Self {
        select(Operation(arguments: ["trunk", "info", name]))
    }

    /// **Mutating**: `pod trunk deprecate <name> [--in-favor-of=<other>]`: marks a published pod as
    /// deprecated. Needs a registered trunk session or `COCOAPODS_TRUNK_TOKEN`.
    ///
    /// - Parameters:
    ///   - name: The pod to deprecate.
    ///   - inFavorOf: The pod that replaces it (`--in-favor-of`).
    public func trunkDeprecate(_ name: String, inFavorOf: String? = nil) -> Self {
        var args = ArgumentList(["trunk", "deprecate", name])
        args.equalsOption("--in-favor-of", inFavorOf)
        return select(Operation(arguments: args.arguments))
    }
}
