import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the `fastlane` command line: running lanes and one-off actions, listing
/// lanes and actions, and managing plugins.
///
/// The global options (``verbose(_:)``, ``captureOutput(_:)``, ``troubleshoot(_:)``,
/// ``environments(_:)``) persist across operations and render after the operation's own
/// arguments, so the subcommand stays the first argument `fastlane` sees. Selecting an operation
/// replaces the previous one together with its ``trailingArguments(_:)``.
///
/// The argv is modelled on fastlane's command-line source (`commands_generator.rb`,
/// `command_line_handler.rb`, `cli_tools_distributor.rb`), not checked against an installed
/// `fastlane`. Tool shortcuts such as `fastlane match …` or `fastlane gym …`, and the `init`,
/// `console`, `new_action`, `new_plugin`, `search_plugins`, `enable_auto_complete`,
/// `update_fastlane`, `socket_server`, and `generate_swift` commands are reachable through
/// ``custom(_:)``.
///
/// ```swift
/// let output = try await Fastlane(context: shell, bundlerPath: "bundle")
///     .environments(["staging"])
///     .lane("beta", platform: "ios", options: ["build_number": "42"])
///     .run()
/// ```
public struct Fastlane: RunnableCommandFamily {
    private var spec: CommandSpec
    private var isVerbose = false
    private var capturesOutput = false
    private var troubleshoots = false
    private var environmentNames: [String] = []

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `fastlane` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that supplies the executor, environment, and search paths
    ///     used at runtime.
    ///   - executablePath: The `fastlane` executable, resolved through `PATH` when it has no slash.
    ///   - bundlerPath: Run `fastlane` through Bundler as `<bundlerPath> exec <executablePath>`, so
    ///     the version locked in the project's `Gemfile.lock` is used. `nil` runs `fastlane`
    ///     directly.
    public init(context: ShellContext = ShellContext(), executablePath: String = "fastlane", bundlerPath: String? = nil) {
        if let bundlerPath {
            self.spec = CommandSpec(executable: bundlerPath, prefix: ["exec", executablePath], context: context)
        } else {
            self.spec = CommandSpec(executable: executablePath, context: context)
        }
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `fastlane` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `fastlane` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `--verbose`: verbose output.
    public func verbose(_ enabled: Bool = true) -> Self {
        modified(self) { $0.isVerbose = enabled }
    }

    /// `--capture_output`: capture the run's output and print a Markdown issue template with it.
    /// Turns on verbose output.
    public func captureOutput(_ enabled: Bool = true) -> Self {
        modified(self) { $0.capturesOutput = enabled }
    }

    /// `--troubleshoot`: extended verbose output that includes sensitive data such as passwords.
    /// fastlane asks for confirmation on a terminal and refuses the flag on CI.
    public func troubleshoot(_ enabled: Bool = true) -> Self {
        modified(self) { $0.troubleshoots = enabled }
    }

    /// `--env <name>[,<name>…]`: also load `.env.<name>` files with dotenv. The names are joined
    /// with commas, so a name must not contain one. An empty array removes the option.
    ///
    /// Named `environments` because SwiftyShell's `env(_:_:)` already sets process environment
    /// variables on every command family.
    public func environments(_ names: [String]) -> Self {
        modified(self) { $0.environmentNames = names }
    }

    // MARK: - Lanes

    /// **Mutating** (lanes typically build, sign, and upload): `fastlane trigger [<platform>] <lane>
    /// [<key>:<value>…]`: run a lane from the `Fastfile`.
    ///
    /// The explicit `trigger` subcommand, which `fastlane <lane>` defaults to, keeps a lane named
    /// like a built-in command (`docs`, `list`, `run`, `env`, `lanes`, `action`, `init`,
    /// `console`) a lane instead of running that command.
    ///
    /// - Parameters:
    ///   - name: The lane to run.
    ///   - platform: The platform block the lane is declared in, e.g. `ios` or `android`; `nil`
    ///     for a lane outside any platform block.
    ///   - options: Values passed to the lane, rendered as one `key:value` argument each, sorted by
    ///     key. fastlane splits each argument at its first `:` and reads `true`/`yes` and
    ///     `false`/`no` as booleans. Lane options are visible to other local users in the process
    ///     list, so pass secrets through the environment instead.
    public func lane(_ name: String, platform: String? = nil, options: [String: String] = [:]) -> Self {
        var args = ArgumentList(["trigger"])
        if let platform {
            args.append(platform)
        }
        args.append(name)
        args.append(contentsOf: Self.keyValuePairs(options))
        return operation(args.arguments)
    }

    /// `fastlane lanes [--json]`: the lanes in the `Fastfile` with their descriptions.
    ///
    /// - Parameter json: Pass `--json` to print the lanes as JSON on stdout; decode it with
    ///   ``decodeLanes(_:)``.
    public func lanes(json: Bool = false) -> Self {
        var args = ArgumentList(["lanes"])
        args.flag("--json", json)
        return operation(args.arguments)
    }

    /// `fastlane list`: the lane names, without descriptions.
    public func list() -> Self {
        operation(["list"])
    }

    // MARK: - Actions

    /// **Mutating** (depending on the action): `fastlane run <action> [<key>:<value>…]`: run one
    /// action without a lane.
    ///
    /// - Parameters:
    ///   - action: The action to run, e.g. `increment_build_number`.
    ///   - parameters: The action's parameters, rendered as one `key:value` argument each, sorted by
    ///     key. They are visible to other local users in the process list.
    public func runAction(_ action: String, parameters: [String: String] = [:]) -> Self {
        operation(["run", action] + Self.keyValuePairs(parameters))
    }

    /// `fastlane actions [--platform <platform>] [--json]`: the available actions.
    ///
    /// - Parameters:
    ///   - platform: Pass `--platform` to list only the actions available on that platform.
    ///   - json: Pass `--json` to print a summary of each action as JSON.
    public func actions(platform: String? = nil, json: Bool = false) -> Self {
        var args = ArgumentList(["actions"])
        args.option("--platform", platform)
        args.flag("--json", json)
        return operation(args.arguments)
    }

    /// `fastlane action <name> [--json]`: details of one action.
    ///
    /// - Parameters:
    ///   - name: The fastlane action to inspect.
    ///   - json: Pass `--json` to print the details as JSON.
    public func action(_ name: String, json: Bool = false) -> Self {
        var args = ArgumentList(["action", name])
        args.flag("--json", json)
        return operation(args.arguments)
    }

    // MARK: - Project

    /// `fastlane env`: print the fastlane environment, for a bug report.
    public func environmentReport() -> Self {
        operation(["env"])
    }

    /// **Mutating**: `fastlane docs [--force]`: generate `fastlane/README.md` from the `Fastfile`.
    ///
    /// - Parameter force: Pass `--force` to overwrite the existing README.
    public func docs(force: Bool = false) -> Self {
        var args = ArgumentList(["docs"])
        args.flag("--force", force)
        return operation(args.arguments)
    }

    /// `fastlane --version`: print fastlane's version.
    public func version() -> Self {
        operation(["--version"])
    }

    // MARK: - Plugins

    /// **Mutating**: `fastlane install_plugins`: install the plugins in the `Pluginfile`.
    public func installPlugins() -> Self {
        operation(["install_plugins"])
    }

    /// **Mutating**: `fastlane update_plugins`: update the plugin dependencies.
    public func updatePlugins() -> Self {
        operation(["update_plugins"])
    }

    /// **Mutating**: `fastlane add_plugin <name>`: add a plugin to the `Pluginfile` and install it.
    public func addPlugin(_ name: String) -> Self {
        operation(["add_plugin", name])
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model (`match …`, `init`, `new_plugin <name>`,
    /// …). `arguments` replace the current operation; the global options are kept and render
    /// after them.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation and the global options, replacing
    /// earlier ones, for a flag this wrapper does not model (`--disable_runner_upgrades`, …).
    /// Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `fastlane` (or `bundle exec fastlane`) command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            var arguments = ArgumentList(built.arguments)
            arguments.flag("--verbose", isVerbose)
            arguments.flag("--capture_output", capturesOutput)
            arguments.flag("--troubleshoot", troubleshoots)
            if !environmentNames.isEmpty {
                arguments.option("--env", environmentNames.joined(separator: ","))
            }
            built.arguments = arguments.arguments
        }.command()
    }

    // MARK: - Decoding

    /// Decodes `fastlane lanes --json` output: platform name, then lane name, then the lane.
    ///
    /// Lanes declared outside a platform block are under the empty platform name `""`, and private
    /// lanes are not listed. Decoding starts at the first `{` and ends at the last `}`, so text
    /// printed around the JSON does not break it.
    ///
    /// - Throws: `DecodingError` when the output holds no JSON object of that shape.
    public static func decodeLanes(_ output: String) throws -> [String: [String: FastlaneLane]] {
        guard let start = output.firstIndex(of: "{"), let end = output.lastIndex(of: "}"), start < end else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: [], debugDescription: "The output holds no JSON object.")
            )
        }
        return try JSONDecoder().decode([String: [String: FastlaneLane]].self, from: Data(output[start...end].utf8))
    }

    private static func keyValuePairs(_ values: [String: String]) -> [String] {
        sortedByKey(values).map { "\($0.key):\($0.value)" }
    }

    private func operation(_ values: [String]) -> Self {
        modified(self) { $0.spec.select(values) }
    }
}

/// One lane from `fastlane lanes --json`.
public struct FastlaneLane: Decodable, Sendable, Equatable, Hashable {
    /// The lane's `desc` lines, joined with newlines; empty when it has none.
    public var description: String

    /// Creates a lane, for example as a test fixture.
    public init(description: String) {
        self.description = description
    }
}
