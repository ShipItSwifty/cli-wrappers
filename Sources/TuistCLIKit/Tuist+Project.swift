import Foundation
internal import WrapperSupport

// MARK: - Project setup

extension Tuist {
    /// **Mutating**: `tuist init [--build-system <system>] [--name <name>] [--platform <platform>]
    /// [--server | --no-server] [--account <handle>]`: sets up Tuist in a project. Without
    /// `buildSystem`, Tuist prompts for every answer, so pass it to run non-interactively.
    ///
    /// Not modelled: `--create-organization`, which creates an organization on the Tuist server.
    ///
    /// - Parameters:
    ///   - buildSystem: The build system to integrate with (`--build-system`).
    ///   - name: The project name, also the server project handle (`--name`); Tuist requires it with
    ///     `buildSystem`.
    ///   - platform: The platform of a `.generatedXcode` project (`--platform`).
    ///   - server: Connect the project to the Tuist server (`--server`) or not (`--no-server`); `nil`
    ///     keeps the tool's default, which connects it and so needs an authenticated session and an
    ///     `account`.
    ///   - account: The account that owns the server project (`--account`).
    public func initialize(
        buildSystem: TuistInitBuildSystem? = nil,
        name: String? = nil,
        platform: TuistPlatform? = nil,
        server: Bool? = nil,
        account: String? = nil
    ) -> Self {
        var args = ArgumentList(["init"])
        args.option("--build-system", buildSystem?.rawValue)
        args.option("--name", name)
        args.option("--platform", platform?.rawValue)
        args.toggle("server", server)
        args.option("--account", account)
        return select(Operation(leading: args.arguments, shared: [.path]))
    }

    /// **Mutating**: `tuist scaffold <template> [--<attribute> <value>…] [--json]`: generates files
    /// from a scaffold template.
    ///
    /// Tuist reads the template name from the argument right after `scaffold` and pairs the
    /// arguments after it, so the template renders first and `--json` last.
    ///
    /// - Parameters:
    ///   - template: The template name.
    ///   - attributes: The template's attributes, keyed by the option name `tuist scaffold <template>
    ///     --help` lists without its leading dashes; rendered as `--<key> <value>` in key order.
    ///   - json: Print JSON (`--json`).
    public func scaffold(_ template: String, attributes: [String: String] = [:], json: Bool = false) -> Self {
        var tail = ArgumentList()
        for (key, value) in sortedByKey(attributes) {
            tail.append(contentsOf: ["--\(key)", value])
        }
        tail.flag("--json", json)
        return select(Operation(leading: ["scaffold", template], shared: [.path], tail: tail.arguments))
    }

    /// `tuist scaffold list [--json]`: lists the available scaffold templates.
    ///
    /// - Parameter json: Print JSON (`--json`).
    public func scaffoldList(json: Bool = false) -> Self {
        var args = ArgumentList(["scaffold", "list"])
        args.flag("--json", json)
        return select(Operation(leading: args.arguments, shared: [.path]))
    }

    // MARK: Migration

    /// `tuist migration check-empty-settings --xcodeproj-path <path> [--target <name>]`: fails when
    /// the project's or a target's build settings are not empty.
    ///
    /// - Parameters:
    ///   - xcodeprojPath: The Xcode project (`--xcodeproj-path`).
    ///   - target: The target to check (`--target`); the project's settings when `nil`.
    public func migrationCheckEmptySettings(xcodeprojPath: String, target: String? = nil) -> Self {
        var args = ArgumentList(["migration", "check-empty-settings", "--xcodeproj-path", xcodeprojPath])
        args.option("--target", target)
        return select(Operation(leading: args.arguments))
    }

    /// **Mutating**: `tuist migration settings-to-xcconfig --xcodeproj-path <path> --xcconfig-path
    /// <path> [--target <name>]`: extracts build settings into an `.xcconfig` file.
    ///
    /// - Parameters:
    ///   - xcodeprojPath: The Xcode project (`--xcodeproj-path`).
    ///   - xcconfigPath: The `.xcconfig` file to write (`--xcconfig-path`).
    ///   - target: The target to extract (`--target`); the project's settings when `nil`.
    public func migrationSettingsToXCConfig(xcodeprojPath: String, xcconfigPath: String, target: String? = nil) -> Self {
        var args = ArgumentList(["migration", "settings-to-xcconfig", "--xcodeproj-path", xcodeprojPath])
        args.option("--xcconfig-path", xcconfigPath)
        args.option("--target", target)
        return select(Operation(leading: args.arguments))
    }

    /// `tuist migration list-targets --xcodeproj-path <path>`: lists the project's targets sorted by
    /// their number of dependencies.
    ///
    /// - Parameter xcodeprojPath: The Xcode project (`--xcodeproj-path`).
    public func migrationListTargets(xcodeprojPath: String) -> Self {
        select(Operation(leading: ["migration", "list-targets", "--xcodeproj-path", xcodeprojPath]))
    }

    // MARK: Plugins

    /// **Mutating**: `tuist plugin archive`: archives the plugin into a `<Name>.tuist-plugin.zip`.
    public func pluginArchive() -> Self {
        select(Operation(leading: ["plugin", "archive"], shared: [.path]))
    }

    /// `tuist plugin build [--configuration <configuration>] [--targets <target>…]
    /// [--products <product>…]`: builds the plugin.
    ///
    /// - Parameters:
    ///   - configuration: The build configuration (`--configuration`); `nil` keeps the tool's
    ///     default, debug. ``configuration(_:)`` does not apply to plugins.
    ///   - targets: Targets to build (`--targets`, once each).
    ///   - products: Products to build (`--products`, once each).
    public func pluginBuild(
        configuration: TuistPluginConfiguration? = nil,
        targets: [String] = [],
        products: [String] = []
    ) -> Self {
        var args = ArgumentList(["plugin", "build"])
        args.option("--configuration", configuration?.rawValue)
        args.repeated("--targets", targets)
        args.repeated("--products", products)
        return select(Operation(leading: args.arguments, shared: [.path]))
    }

    /// `tuist plugin run [--configuration <configuration>] [--build-tests] [--skip-build] <task>
    /// [-- <arguments>…]`: runs one of the plugin's tasks.
    ///
    /// - Parameters:
    ///   - task: The task to run.
    ///   - arguments: Arguments for the task, passed after `--`.
    ///   - configuration: The build configuration (`--configuration`); `nil` keeps the tool's
    ///     default, debug.
    ///   - buildTests: Build the test targets too (`--build-tests`).
    ///   - skipBuild: Run without building the plugin first (`--skip-build`).
    public func pluginRun(
        _ task: String,
        arguments: [String] = [],
        configuration: TuistPluginConfiguration? = nil,
        buildTests: Bool = false,
        skipBuild: Bool = false
    ) -> Self {
        var args = ArgumentList(["plugin", "run"])
        args.option("--configuration", configuration?.rawValue)
        args.flag("--build-tests", buildTests)
        args.flag("--skip-build", skipBuild)
        return select(Operation(leading: args.arguments, shared: [.path], tail: [task], passthrough: arguments))
    }

    /// `tuist plugin test [--configuration <configuration>] [--test-products <product>…]`: tests the
    /// plugin.
    ///
    /// - Parameters:
    ///   - configuration: The build configuration (`--configuration`); `nil` keeps the tool's
    ///     default, debug.
    ///   - testProducts: Test products to run (`--test-products`, once each).
    public func pluginTest(configuration: TuistPluginConfiguration? = nil, testProducts: [String] = []) -> Self {
        var args = ArgumentList(["plugin", "test"])
        args.option("--configuration", configuration?.rawValue)
        args.repeated("--test-products", testProducts)
        return select(Operation(leading: args.arguments, shared: [.path]))
    }
}
