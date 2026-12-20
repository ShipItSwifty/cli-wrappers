import Foundation
import SwiftyShell
internal import WrapperSupport

/// A fluent wrapper for the `xcodebuild` command.
///
/// Pick the container with ``project(_:)`` or ``workspace(_:)``, add ``XcodeBuildOption`` values and
/// build settings, then select what `xcodebuild` does with an operation method such as
/// ``build(clean:)``, ``test()``, ``actions(_:)``, or
/// ``exportArchive(archivePath:exportPath:exportOptionsPlist:)``.
///
/// The container, options, and build settings are configuration: they stay in place when another
/// operation is selected, in either call order. Selecting an operation replaces the previous
/// operation and drops its ``trailingArguments(_:)``.
///
/// `command()` renders the operation's leading arguments, the container, the options, the
/// operation's remaining arguments, the build settings, the build actions, and then the trailing
/// arguments.
///
/// The usage forms that read no project are standalone: ``exportArchive(archivePath:exportPath:exportOptionsPlist:)``,
/// ``createXCFramework(inputs:output:allowInternalDistribution:)``,
/// ``exportNotarizedApp(archivePath:exportPath:)``, ``version(json:infoItem:)``,
/// ``findExecutable(_:)``, ``findLibrary(_:)``, ``showSDKs(json:)``, ``usage()``, ``help()``, and the
/// license, first launch, platform, component, and device support forms. The container stays
/// configured but does not render for them. Every option and build setting does, except what the
/// form rejects: `-exportArchive` and `-exportNotarizedApp` reject `-scheme` (`The flag -scheme
/// cannot be specified along with -exportArchive`) and so `-derivedDataPath`, which needs a scheme,
/// and `-create-xcframework` has its own parser that rejects every option and build setting, so
/// it renders only its own arguments.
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

    // MARK: - Build actions

    /// Runs build actions in order, such as `[.clean, .install]` for `xcodebuild clean install`.
    ///
    /// The actions render after the build settings. An empty list selects no action, which
    /// `xcodebuild` treats as `build`. ``XcodeBuildAction`` is `CaseIterable`; `allCases` lists
    /// every action.
    public func actions(_ actions: [XcodeBuildAction]) -> Self {
        select(.actions(actions))
    }

    /// Configures the command to build, optionally cleaning before the build.
    public func build(clean: Bool = false) -> Self {
        actions(clean ? [.clean, .build] : [.build])
    }

    /// Configures the command to run the test action.
    public func test() -> Self {
        actions([.test])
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
    ///     .option(.destination(.generic(platform: .iOSSimulator)))
    ///     .option(.derivedDataPath("./build/DerivedData"))
    ///     .buildForTesting()
    ///     .run()
    /// ```
    public func buildForTesting() -> Self {
        actions([.buildForTesting])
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
        actions([.testWithoutBuilding])
    }

    /// Configures the command to archive build products (`[-archivePath <path>] [clean] archive`).
    /// - Parameters:
    ///   - path: Destination path for the created `.xcarchive`; `nil` leaves the location to `xcodebuild`.
    ///   - clean: Whether to run the `clean` action before archiving.
    public func archive(path: String? = nil, clean: Bool = false) -> Self {
        var operation = XcodeBuildOperation.actions(clean ? [.clean, .archive] : [.archive])
        if let path {
            operation.argumentsAfterOptions = ["-archivePath", path]
        }
        return select(operation)
    }

    /// Configures the command to clean without building (`xcodebuild clean`).
    public func clean() -> Self {
        actions([.clean])
    }

    /// Configures the command to run the static analyzer (`xcodebuild analyze`).
    public func analyze() -> Self {
        actions([.analyze])
    }

    /// Configures the command to build DocC documentation (`xcodebuild docbuild`).
    public func docbuild() -> Self {
        actions([.docbuild])
    }

    /// Configures the command to build and install the target into the distribution root
    /// (`xcodebuild install`). The `DSTROOT` build setting chooses that root.
    public func install() -> Self {
        actions([.install])
    }

    /// Configures the command to copy the project's source to the source root
    /// (`xcodebuild installsrc`). The `SRCROOT` build setting chooses that root.
    public func installsrc() -> Self {
        actions([.installsrc])
    }

    // MARK: - Inspection

    /// Configures the command to display build settings (`-showBuildSettings [-json] [<action>]`).
    /// - Parameters:
    ///   - json: Whether to request JSON output. `xcodebuild` also enables quiet output for JSON.
    ///   - action: With a scheme, the build action whose scheme targets to use, such as `.test`;
    ///     `nil` leaves the choice to `xcodebuild`.
    public func showBuildSettings(json: Bool = false, action: XcodeBuildAction? = nil) -> Self {
        var arguments = ArgumentList(["-showBuildSettings"])
        arguments.flag("-json", json)
        var operation = XcodeBuildOperation.inspection(arguments.arguments)
        operation.buildActions = action.map { [$0.rawValue] } ?? []
        return select(operation)
    }

    /// Configures the command to display destinations valid for the selected scheme.
    public func showDestinations() -> Self {
        select(.inspection(["-showdestinations"]))
    }

    /// Lists a container's targets, build configurations, and schemes (`xcodebuild -list [-json]`).
    ///
    /// Select the container with ``project(_:)`` or ``workspace(_:)`` first.
    public func list(json: Bool = false) -> Self {
        var arguments = ArgumentList(["-list"])
        arguments.flag("-json", json)
        return select(.inspection(arguments.arguments))
    }

    /// Lists the SDKs Xcode knows about (`xcodebuild -showsdks [-json]`).
    ///
    /// - Parameter json: Whether to request JSON output.
    public func showSDKs(json: Bool = false) -> Self {
        var arguments = ArgumentList(["-showsdks"])
        arguments.flag("-json", json)
        return select(.standalone(arguments.arguments))
    }

    /// Lists the test plans of the selected scheme (`xcodebuild -showTestPlans [-json]`).
    ///
    /// Select the container with ``project(_:)`` or ``workspace(_:)`` and add
    /// ``XcodeBuildOption/scheme(_:)``.
    /// - Parameter json: Whether to request JSON output.
    public func showTestPlans(json: Bool = false) -> Self {
        var arguments = ArgumentList(["-showTestPlans"])
        arguments.flag("-json", json)
        return select(.inspection(arguments.arguments))
    }

    /// Displays build settings for the index service (`xcodebuild -showBuildSettingsForIndex`).
    public func showBuildSettingsForIndex() -> Self {
        select(.inspection(["-showBuildSettingsForIndex"]))
    }

    /// Reports the Xcode version and build (`xcodebuild -version [-json] [<infoitem>]`).
    ///
    /// Add ``XcodeBuildOption/sdk(_:)`` to report one SDK's version instead, or `.sdk()` with no
    /// value for every installed SDK; `xcodebuild` documents `-json` for that SDK form.
    ///
    /// ```swift
    /// // xcodebuild -version -sdk iphonesimulator SDKVersion
    /// let sdkVersion = XcodeBuild(context: shell).option(.sdk("iphonesimulator")).version(infoItem: "SDKVersion")
    /// ```
    /// - Parameters:
    ///   - json: Whether to request JSON output.
    ///   - infoItem: A single item of the version information to print, such as `SDKVersion`;
    ///     `nil` prints all of it.
    public func version(json: Bool = false, infoItem: String? = nil) -> Self {
        var operation = XcodeBuildOperation.standalone(["-version"])
        operation.argumentsAfterOptions = json ? ["-json"] : []
        operation.buildActions = infoItem.map { [$0] } ?? []
        return select(operation)
    }

    /// Prints the full path of an executable in the selected SDK and toolchain
    /// (`xcodebuild -find-executable <name>`).
    ///
    /// Choose the SDK and toolchain with ``XcodeBuildOption/sdk(_:)`` and
    /// ``XcodeBuildOption/toolchain(_:)``.
    public func findExecutable(_ name: String) -> Self {
        select(.standalone(["-find-executable", name]))
    }

    /// Prints the full path of a library in the selected SDK and toolchain
    /// (`xcodebuild -find-library <name>`).
    public func findLibrary(_ name: String) -> Self {
        select(.standalone(["-find-library", name]))
    }

    /// Prints brief usage (`xcodebuild -usage`).
    public func usage() -> Self {
        select(.standalone(["-usage"]))
    }

    /// Prints complete usage, with the `-exportOptionsPlist` keys (`xcodebuild -help`).
    public func help() -> Self {
        select(.standalone(["-help"]))
    }

    // MARK: - Packaging and packages

    /// Configures the command to export an existing archive.
    ///
    /// Standalone: renders no container, and every option and build setting except
    /// ``XcodeBuildOption/scheme(_:)`` and ``XcodeBuildOption/derivedDataPath(_:)``, which
    /// `xcodebuild` rejects with `-exportArchive`.
    /// - Parameters:
    ///   - archivePath: Path to the `.xcarchive` to export.
    ///   - exportPath: Optional destination directory for exported products.
    ///   - exportOptionsPlist: Path to the export options property list.
    public func exportArchive(
        archivePath: String,
        exportPath: String? = nil,
        exportOptionsPlist: String
    ) -> Self {
        var arguments = ArgumentList(["-exportArchive", "-archivePath", archivePath])
        arguments.option("-exportPath", exportPath)
        arguments.option("-exportOptionsPlist", exportOptionsPlist)
        return select(.standalone(arguments.arguments, rejectedOptionFlags: XcodeBuildOperation.exportRejectedOptionFlags))
    }

    /// Configures the command to create an XCFramework from prebuilt inputs.
    ///
    /// Renders only its own arguments: `-create-xcframework` rejects every option and build setting
    /// (`invalid argument '-quiet'`), so the configured ones stay configured but do not render. An
    /// empty `inputs` list produces an argv `xcodebuild` itself rejects; this wrapper does not trap.
    /// - Parameters:
    ///   - inputs: Frameworks and libraries to package. Library headers and debug symbols remain grouped with their input.
    ///   - output: Destination path for the `.xcframework`.
    ///   - allowInternalDistribution: Whether the result may contain metadata unsuitable for public distribution.
    public func createXCFramework(
        inputs: [XcodeBuildXCFrameworkInput],
        output: String,
        allowInternalDistribution: Bool = false
    ) -> Self {
        var arguments = ArgumentList(["-create-xcframework"])
        arguments.append(contentsOf: inputs.flatMap(\.arguments))
        arguments.option("-output", output)
        arguments.flag("-allow-internal-distribution", allowInternalDistribution)
        return select(XcodeBuildOperation(prefixArguments: arguments.arguments, scope: .ownArgumentsOnly))
    }

    /// **Mutating**: resolves Swift package dependencies (`xcodebuild -resolvePackageDependencies`).
    ///
    /// Writes resolved state and fetches sources into the package cache or derived data.
    public func resolvePackageDependencies() -> Self {
        select(.inspection(["-resolvePackageDependencies"]))
    }

    /// Exports an archive that Apple has notarized
    /// (`xcodebuild -exportNotarizedApp -archivePath <path> -exportPath <path>`).
    ///
    /// `xcodebuild` exits with an error when the notary service has not finished or failed. It needs
    /// an account of the archive's team in Xcode's Accounts settings. Like
    /// ``exportArchive(archivePath:exportPath:exportOptionsPlist:)``, it renders no container, and
    /// every option and build setting except the scheme and derived data path.
    /// - Parameters:
    ///   - archivePath: The notarized `.xcarchive`.
    ///   - exportPath: Where to write the exported product.
    public func exportNotarizedApp(archivePath: String, exportPath: String) -> Self {
        select(
            .standalone(
                ["-exportNotarizedApp", "-archivePath", archivePath, "-exportPath", exportPath],
                rejectedOptionFlags: XcodeBuildOperation.exportRejectedOptionFlags
            ))
    }

    // MARK: - Localization

    /// Exports localizations to XLIFF files (`xcodebuild -exportLocalizations -localizationPath <path> …`).
    ///
    /// Select the project with ``project(_:)``.
    /// - Parameters:
    ///   - localizationPath: The directory to write the localization files to.
    ///   - exportLanguages: ISO 639-1 languages to include, one `-exportLanguage` each, in order. An
    ///     empty list exports only the development language strings.
    ///   - defaultLanguage: The ISO 639-1 language to use as the source language; `nil` leaves the
    ///     project's own.
    ///   - includeScreenshots: Whether to include screenshots with the exported languages.
    public func exportLocalizations(
        localizationPath: String,
        exportLanguages: [String] = [],
        defaultLanguage: String? = nil,
        includeScreenshots: Bool = false
    ) -> Self {
        var arguments = ArgumentList(["-exportLocalizations", "-localizationPath", localizationPath])
        arguments.option("-defaultLanguage", defaultLanguage)
        arguments.repeated("-exportLanguage", exportLanguages)
        arguments.flag("-includeScreenshots", includeScreenshots)
        return select(.prefix(arguments.arguments))
    }

    /// **Mutating**: imports localizations from an XLIFF file into the project
    /// (`xcodebuild -importLocalizations -localizationPath <path> [-mergeImport]`).
    ///
    /// Select the project with ``project(_:)``.
    /// - Parameters:
    ///   - localizationPath: A directory of XLIFF files or a single XLIFF file.
    ///   - mergeImport: Whether to pass `-mergeImport`.
    public func importLocalizations(localizationPath: String, mergeImport: Bool = false) -> Self {
        var arguments = ArgumentList(["-importLocalizations", "-localizationPath", localizationPath])
        arguments.flag("-mergeImport", mergeImport)
        return select(.prefix(arguments.arguments))
    }

    /// **Mutating**: converts the project from one format to another
    /// (`xcodebuild -convert-project <format>`).
    ///
    /// `xcodebuild -help` does not list the formats; pass one the installed Xcode accepts.
    public func convertProject(format: String) -> Self {
        select(.prefix(["-convert-project", format]))
    }

    // MARK: - First launch, platforms, and components

    /// **Mutating**: shows the Xcode and SDK license agreements and lets the user accept them
    /// (`xcodebuild -license`). Interactive; `xcodebuild` requires a privileged user.
    public func license() -> Self {
        select(.standalone(["-license"]))
    }

    /// Checks whether first-launch tasks are pending (`xcodebuild -checkFirstLaunchStatus`).
    ///
    /// Exits non-zero when system components need installing with ``runFirstLaunch(checkForNewerComponents:)``.
    public func checkFirstLaunchStatus() -> Self {
        select(.standalone(["-checkFirstLaunchStatus"]))
    }

    /// **Mutating**: installs additional system components and agrees to the license
    /// (`xcodebuild -runFirstLaunch [-checkForNewerComponents]`).
    /// - Parameter checkForNewerComponents: Whether to also check for additional device support
    ///   components.
    public func runFirstLaunch(checkForNewerComponents: Bool = false) -> Self {
        var arguments = ArgumentList(["-runFirstLaunch"])
        arguments.flag("-checkForNewerComponents", checkForNewerComponents)
        return select(.standalone(arguments.arguments))
    }

    /// **Mutating**: downloads a simulator runtime for a platform (`xcodebuild -downloadPlatform <name>`).
    ///
    /// Without `exportPath`, `xcodebuild` installs the runtime for the machine.
    /// - Parameters:
    ///   - platform: The platform, such as ``XcodeBuildPlatform/iOS``.
    ///   - exportPath: Where to write the downloaded runtime; `nil` installs it.
    ///   - buildVersion: The OS version to download; `nil` leaves the choice to `xcodebuild`.
    ///   - architectureVariant: The runtime architecture; `nil` leaves the choice to `xcodebuild`.
    public func downloadPlatform(
        _ platform: XcodeBuildPlatform,
        exportPath: String? = nil,
        buildVersion: String? = nil,
        architectureVariant: XcodeBuildArchitectureVariant? = nil
    ) -> Self {
        var arguments = ArgumentList(["-downloadPlatform", platform.rawValue])
        arguments.option("-exportPath", exportPath)
        arguments.option("-buildVersion", buildVersion)
        arguments.option("-architectureVariant", architectureVariant?.rawValue)
        return select(.standalone(arguments.arguments))
    }

    /// **Mutating**: downloads a matching simulator runtime for every platform in this Xcode
    /// (`xcodebuild -downloadAllPlatforms`).
    ///
    /// Without `exportPath`, `xcodebuild` installs the runtimes for the machine.
    /// - Parameters:
    ///   - exportPath: Where to write the downloaded runtimes; `nil` installs them.
    ///   - architectureVariant: The runtime architecture; `nil` leaves the choice to `xcodebuild`.
    public func downloadAllPlatforms(
        exportPath: String? = nil,
        architectureVariant: XcodeBuildArchitectureVariant? = nil
    ) -> Self {
        var arguments = ArgumentList(["-downloadAllPlatforms"])
        arguments.option("-exportPath", exportPath)
        arguments.option("-architectureVariant", architectureVariant?.rawValue)
        return select(.standalone(arguments.arguments))
    }

    /// **Mutating**: installs a simulator runtime from a disk image (`xcodebuild -importPlatform <dmg>`).
    /// - Parameter path: The simulator runtime `.dmg`.
    public func importPlatform(path: String) -> Self {
        select(.standalone(["-importPlatform", path]))
    }

    /// **Mutating**: downloads a component (`xcodebuild -downloadComponent <type>`).
    ///
    /// Without `exportPath`, `xcodebuild` installs the component.
    /// - Parameters:
    ///   - component: The component type, such as ``XcodeBuildComponent/metalToolchain``.
    ///   - exportPath: Where to write the downloaded component; `nil` installs it.
    ///   - buildVersion: The asset version to download; `nil` leaves the choice to `xcodebuild`.
    public func downloadComponent(
        _ component: XcodeBuildComponent,
        exportPath: String? = nil,
        buildVersion: String? = nil
    ) -> Self {
        var arguments = ArgumentList(["-downloadComponent", component.rawValue])
        arguments.option("-exportPath", exportPath)
        arguments.option("-buildVersion", buildVersion)
        return select(.standalone(arguments.arguments))
    }

    /// **Mutating**: installs a component from a bundle
    /// (`xcodebuild -importComponent <type> -importPath <path>`).
    /// - Parameters:
    ///   - component: The component type.
    ///   - importPath: The component bundle to import.
    public func importComponent(_ component: XcodeBuildComponent, importPath: String) -> Self {
        select(.standalone(["-importComponent", component.rawValue, "-importPath", importPath]))
    }

    /// **Mutating**: deletes an installed component (`xcodebuild -deleteComponent <type>`).
    /// - Parameters:
    ///   - component: The component type.
    ///   - buildVersion: The asset version to delete; `nil` leaves the choice to `xcodebuild`.
    public func deleteComponent(_ component: XcodeBuildComponent, buildVersion: String? = nil) -> Self {
        var arguments = ArgumentList(["-deleteComponent", component.rawValue])
        arguments.option("-buildVersion", buildVersion)
        return select(.standalone(arguments.arguments))
    }

    /// Shows details for a component (`xcodebuild -showComponent <type> [-json] [-buildVersion <version>]`).
    /// - Parameters:
    ///   - component: The component type.
    ///   - json: Whether to request JSON output.
    ///   - buildVersion: The asset version to describe; `nil` leaves the choice to `xcodebuild`.
    public func showComponent(_ component: XcodeBuildComponent, json: Bool = false, buildVersion: String? = nil) -> Self {
        var arguments = ArgumentList(["-showComponent", component.rawValue])
        arguments.flag("-json", json)
        arguments.option("-buildVersion", buildVersion)
        return select(.standalone(arguments.arguments))
    }

    /// **Mutating**: prepares the Device Support symbols folder for a device
    /// (`xcodebuild -prepareDeviceSupport -platform <platform> -osVersion <version> …`).
    /// - Parameters:
    ///   - platform: The device platform, such as ``XcodeBuildPlatform/iOS`` or ``XcodeBuildPlatform/macOS``.
    ///   - osVersion: The device's OS version, such as `26.2`.
    ///   - modelCode: The device model code, such as `iPhone16,1`; `nil` omits it.
    ///   - architecture: The device architecture, such as `arm64e`; `nil` omits it.
    public func prepareDeviceSupport(
        platform: XcodeBuildPlatform,
        osVersion: String,
        modelCode: String? = nil,
        architecture: String? = nil
    ) -> Self {
        var arguments = ArgumentList(["-prepareDeviceSupport", "-platform", platform.rawValue, "-osVersion", osVersion])
        arguments.option("-modelCode", modelCode)
        arguments.option("-architecture", architecture)
        return select(.standalone(arguments.arguments))
    }

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation
    /// and render where build actions do, after the build settings; the container, options, and
    /// build settings are kept.
    public func custom(_ arguments: [String]) -> Self {
        select(XcodeBuildOperation(buildActions: arguments))
    }

    /// Sets raw arguments placed after everything else, replacing earlier ones, for a flag this
    /// wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `xcodebuild` command. Pure: launches nothing.
    ///
    /// A standalone usage form renders without the container and without the options it rejects;
    /// `-create-xcframework` renders only its own arguments.
    public func command() -> Command {
        let operation = operation ?? XcodeBuildOperation()
        var arguments = operation.prefixArguments
        if operation.rendersContainer {
            arguments += container?.arguments ?? []
        }
        arguments += options.filter(operation.accepts).flatMap(\.arguments)
        arguments += operation.argumentsAfterOptions
        if operation.rendersBuildSettings {
            arguments += settings.map(\.argument)
        }
        arguments += operation.buildActions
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
