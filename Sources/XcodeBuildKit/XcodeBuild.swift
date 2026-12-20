import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for the `xcodebuild` command.
///
/// Pick the container with ``project(_:)`` or ``workspace(_:)``, add ``XcodeBuildOption`` values and
/// build settings, then select what `xcodebuild` does with an operation method such as
/// ``build(clean:)``, ``test()``, or ``exportArchive(archivePath:exportPath:exportOptionsPlist:)``.
///
/// The container, options, and build settings are configuration: they stay in place when another
/// operation is selected, in either call order. Selecting an operation replaces the previous
/// operation and drops its ``trailingArguments(_:)``.
///
/// `command()` renders the operation's leading arguments, the container, the options, the
/// operation's remaining arguments, the build settings, the build actions, and then the trailing
/// arguments.
public struct XcodeBuild: RunnableCommandFamily {
    private var spec: CommandSpec
    private var container: XcodeBuildContainer?
    private var options: [XcodeBuildOption] = []
    private var settings: [XcodeBuildBuildSetting] = []
    private var operation: XcodeBuildOperation?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `xcodebuild` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "xcodebuild") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `xcodebuild` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `xcodebuild` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Configuration

    /// Appends a typed `xcodebuild` option. Options render in the order they were added, and an
    /// option added twice renders twice, because `xcodebuild` accepts repeated options such as
    /// `-destination` and `-only-testing`.
    public func option(_ option: XcodeBuildOption) -> Self {
        modified(self) { $0.options.append(option) }
    }

    /// Appends several typed `xcodebuild` options, in order.
    public func options(_ values: [XcodeBuildOption]) -> Self {
        modified(self) { $0.options += values }
    }

    /// Selects the Xcode project or workspace, replacing any earlier one. `nil` removes it, which
    /// leaves `xcodebuild` to find the project in the working directory.
    public func container(_ container: XcodeBuildContainer?) -> Self {
        modified(self) { $0.container = container }
    }

    /// Selects an Xcode project (`-project <path>`), replacing any earlier project or workspace.
    public func project(_ path: String) -> Self {
        container(.project(path))
    }

    /// Selects an Xcode workspace (`-workspace <path>`), replacing any earlier project or workspace.
    public func workspace(_ path: String) -> Self {
        container(.workspace(path))
    }

    /// Sets a build setting, rendered as `NAME=VALUE`. Setting a name again replaces its value and
    /// keeps its original position.
    public func buildSetting(_ name: String, _ value: String) -> Self {
        modified(self) {
            if let index = $0.settings.firstIndex(where: { $0.name == name }) {
                $0.settings[index].value = value
            } else {
                $0.settings.append(XcodeBuildBuildSetting(name: name, value: value))
            }
        }
    }

    /// Sets several build settings, in order. A name set earlier keeps its position and takes the new value.
    public func buildSettings(_ values: KeyValuePairs<String, String>) -> Self {
        var result = self
        for (name, value) in values {
            result = result.buildSetting(name, value)
        }
        return result
    }

    // MARK: - Operations

    /// Configures the command to build, optionally cleaning before the build.
    public func build(clean: Bool = false) -> Self {
        select(.build(clean: clean))
    }

    /// Configures the command to run the test action.
    public func test() -> Self {
        select(.test)
    }

    /// Configures the command to run the `build-for-testing` action.
    ///
    /// Builds the app and test bundles once and writes an `.xctestrun` file to the build
    /// products directory, so tests can then run on one or more destinations with
    /// ``testWithoutBuilding()`` without recompiling. Combine with
    /// ``XcodeBuildOption/derivedDataPath(_:)`` for a predictable products location, or
    /// ``XcodeBuildOption/testProductsPath(_:)`` to bundle everything into one `.xctestproducts`.
    ///
    /// ```swift
    /// let output = try await XcodeBuild(context: shell)
    ///     .workspace("App.xcworkspace")
    ///     .option(.scheme("App"))
    ///     .option(.destination(.generic(platform: "iOS Simulator")))
    ///     .option(.derivedDataPath("./build/DerivedData"))
    ///     .buildForTesting()
    ///     .run()
    /// ```
    public func buildForTesting() -> Self {
        select(.buildForTesting)
    }

    /// Configures the command to run the `test-without-building` action.
    ///
    /// Runs tests from products produced by ``buildForTesting()``. Pass either the scheme and
    /// container used for the build, or ``XcodeBuildOption/xctestrun(_:)`` /
    /// ``XcodeBuildOption/testProductsPath(_:)`` to run without the project.
    ///
    /// ```swift
    /// let output = try await XcodeBuild(context: shell)
    ///     .option(.xctestrun("./build/DerivedData/Build/Products/App_iphonesimulator.xctestrun"))
    ///     .option(.destination(.simulator(name: "iPhone 16")))
    ///     .testWithoutBuilding()
    ///     .run()
    /// ```
    public func testWithoutBuilding() -> Self {
        select(.testWithoutBuilding)
    }

    /// Configures the command to archive build products.
    /// - Parameter path: Optional destination path for the created `.xcarchive`.
    public func archive(path: String? = nil) -> Self {
        select(.archive(path: path))
    }

    /// Configures the command to export an existing archive.
    /// - Parameters:
    ///   - archivePath: Path to the `.xcarchive` to export.
    ///   - exportPath: Optional destination directory for exported products.
    ///   - exportOptionsPlist: Path to the export options property list.
    public func exportArchive(
        archivePath: String,
        exportPath: String? = nil,
        exportOptionsPlist: String
    ) -> Self {
        select(
            .exportArchive(
                archivePath: archivePath,
                exportPath: exportPath,
                exportOptionsPlist: exportOptionsPlist
            )
        )
    }

    /// Configures the command to display build settings.
    /// - Parameter json: Whether to request JSON output. `xcodebuild` also enables quiet output for JSON.
    public func showBuildSettings(json: Bool = false) -> Self {
        select(.showBuildSettings(json: json))
    }

    /// Configures the command to display destinations valid for the selected scheme.
    public func showDestinations() -> Self {
        select(.showDestinations)
    }

    /// Configures the command to create an XCFramework from prebuilt inputs.
    /// An empty `inputs` list produces an argv `xcodebuild` itself rejects; this wrapper does not trap.
    /// - Parameters:
    ///   - inputs: Frameworks and libraries to package. Library headers and debug symbols remain grouped with their input.
    ///   - output: Destination path for the `.xcframework`.
    ///   - allowInternalDistribution: Whether the result may contain metadata unsuitable for public distribution.
    public func createXCFramework(
        inputs: [XcodeBuildXCFrameworkInput],
        output: String,
        allowInternalDistribution: Bool = false
    ) -> Self {
        select(
            .createXCFramework(
                inputs: inputs,
                output: output,
                allowInternalDistribution: allowInternalDistribution
            )
        )
    }

    /// Configures the command to clean without building (`xcodebuild clean`).
    public func clean() -> Self {
        select(.clean)
    }

    /// Configures the command to run the static analyzer (`xcodebuild analyze`).
    public func analyze() -> Self {
        select(.analyze)
    }

    /// Configures the command to build DocC documentation (`xcodebuild docbuild`).
    public func docbuild() -> Self {
        select(.docbuild)
    }

    /// **Mutating**: resolves Swift package dependencies (`xcodebuild -resolvePackageDependencies`).
    ///
    /// Writes resolved state and fetches sources into the package cache or derived data.
    public func resolvePackageDependencies() -> Self {
        select(.resolvePackageDependencies)
    }

    /// Lists a container's targets, build configurations, and schemes (`xcodebuild -list [-json]`).
    ///
    /// Select the container with ``project(_:)`` or ``workspace(_:)`` first.
    public func list(json: Bool = false) -> Self {
        select(.list(json: json))
    }

    /// Reports the Xcode version and build (`xcodebuild -version`).
    public func version() -> Self {
        select(.version)
    }

    /// Lists the SDKs Xcode knows about (`xcodebuild -showsdks [-json]`).
    ///
    /// - Parameter json: Whether to request JSON output.
    public func showSDKs(json: Bool = false) -> Self {
        select(.showSDKs(json: json))
    }

    /// Selects an operation this wrapper does not model, such as `["-showTestPlans"]` or
    /// `["install"]`. `arguments` replace the current operation and render where build actions do,
    /// after the build settings; the container, options, and build settings are kept.
    public func custom(_ arguments: [String]) -> Self {
        select(.custom(arguments))
    }

    /// Sets raw arguments placed after everything else, replacing earlier ones, for a flag this
    /// wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `xcodebuild` command. Pure: launches nothing.
    public func command() -> Command {
        var arguments: [String] = operation?.prefixArguments ?? []
        arguments += container?.arguments ?? []
        arguments += options.flatMap(\.arguments)
        arguments += operation?.argumentsAfterOptions ?? []
        arguments += settings.map(\.argument)
        arguments += operation?.buildActions ?? []
        return modified(spec) { $0.arguments = arguments }.command()
    }

    private func select(_ value: XcodeBuildOperation) -> Self {
        modified(self) {
            $0.operation = value
            $0.spec.select([])
        }
    }
}

struct XcodeBuildBuildSetting: Sendable, Equatable {
    let name: String
    var value: String

    var argument: String {
        "\(name)=\(value)"
    }
}
