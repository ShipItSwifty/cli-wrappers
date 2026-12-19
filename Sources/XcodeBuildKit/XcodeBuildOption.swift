import Foundation

/// A typed `xcodebuild` option and its raw arguments.
///
/// An option modifies an action. What `xcodebuild` does (build, test, `-list`,
/// `-showBuildSettings`, `-exportArchive`, `-create-xcframework`, …) and which project or workspace
/// it reads are selected with the methods of ``XcodeBuild``.
public struct XcodeBuildOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, e.g. `XcodeBuildOption("-json")`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// Emits `-usage`.
    public static let usage = Self("-usage")
    /// Emits `-help`.
    public static let help = Self("-help")
    /// Emits `-verbose`.
    public static let verbose = Self("-verbose")
    /// Emits `-license`.
    public static let license = Self("-license")
    /// Emits `-checkFirstLaunchStatus`.
    public static let checkFirstLaunchStatus = Self("-checkFirstLaunchStatus")
    /// Emits `-runFirstLaunch`.
    public static let runFirstLaunch = Self("-runFirstLaunch")
    /// Emits `-downloadAllPlatforms`.
    public static let downloadAllPlatforms = Self("-downloadAllPlatforms")
    /// Emits `-prepareDeviceSupport`.
    public static let prepareDeviceSupport = Self("-prepareDeviceSupport")
    /// Emits `-platform <value>`.
    public static func platform(_ value: String) -> Self {
        Self("-platform", value)
    }
    /// Emits `-osVersion <value>`.
    public static func osVersion(_ value: String) -> Self {
        Self("-osVersion", value)
    }
    /// Emits `-modelCode <value>`.
    public static func modelCode(_ value: String) -> Self {
        Self("-modelCode", value)
    }
    /// Emits `-architecture <value>`.
    public static func architecture(_ value: String) -> Self {
        Self("-architecture", value)
    }
    /// Emits `-downloadPlatform <value>`.
    public static func downloadPlatform(_ value: String) -> Self {
        Self("-downloadPlatform", value)
    }
    /// Emits `-importPlatform <value>`.
    public static func importPlatform(_ value: String) -> Self {
        Self("-importPlatform", value)
    }
    /// Emits `-downloadComponent <value>`.
    public static func downloadComponent(_ value: String) -> Self {
        Self("-downloadComponent", value)
    }
    /// Emits `-importComponent <value>`.
    public static func importComponent(_ value: String) -> Self {
        Self("-importComponent", value)
    }
    /// Emits `-deleteComponent <value>`.
    public static func deleteComponent(_ value: String) -> Self {
        Self("-deleteComponent", value)
    }
    /// Emits `-showComponent <value>`.
    public static func showComponent(_ value: String) -> Self {
        Self("-showComponent", value)
    }
    /// Emits `-target <value>`.
    public static func target(_ value: String) -> Self {
        Self("-target", value)
    }
    /// Emits `-alltargets`.
    public static let allTargets = Self("-alltargets")
    /// Emits `-scheme <value>`.
    public static func scheme(_ value: String) -> Self {
        Self("-scheme", value)
    }
    /// Emits `-configuration <value>`.
    public static func configuration(_ value: String) -> Self {
        Self("-configuration", value)
    }
    /// Emits `-xcconfig <value>`.
    public static func xcconfig(_ value: String) -> Self {
        Self("-xcconfig", value)
    }
    /// Emits `-arch <value>`.
    public static func arch(_ value: String) -> Self {
        Self("-arch", value)
    }
    /// Emits `-sdk` with an optional value.
    public static func sdk(_ value: String? = nil) -> Self {
        if let value {
            return Self("-sdk", value)
        }
        return Self("-sdk")
    }
    /// Emits `-toolchain <value>`.
    public static func toolchain(_ value: String) -> Self {
        Self("-toolchain", value)
    }
    /// Emits `-destination <value>` for a typed destination specifier.
    public static func destination(_ destination: XcodeBuildDestinationSpecifier) -> Self {
        Self("-destination", destination.value)
    }
    /// Emits `-destination-timeout <seconds>`: how long to search for the destination device.
    public static func destinationTimeout(_ seconds: Int) -> Self {
        Self("-destination-timeout", String(seconds))
    }
    /// Emits `-parallelizeTargets`.
    public static let parallelizeTargets = Self("-parallelizeTargets")
    /// Emits `-jobs <value>`.
    public static func jobs(_ value: Int) -> Self {
        Self("-jobs", String(value))
    }
    /// Emits `-maximum-concurrent-test-device-destinations <value>`.
    public static func maximumConcurrentTestDeviceDestinations(_ value: Int) -> Self {
        Self("-maximum-concurrent-test-device-destinations", String(value))
    }
    /// Emits `-maximum-concurrent-test-simulator-destinations <value>`.
    public static func maximumConcurrentTestSimulatorDestinations(_ value: Int) -> Self {
        Self("-maximum-concurrent-test-simulator-destinations", String(value))
    }
    /// Emits `-parallel-testing-enabled <YES|NO>`.
    public static func parallelTestingEnabled(_ enabled: Bool) -> Self {
        Self("-parallel-testing-enabled", enabled ? "YES" : "NO")
    }
    /// Emits `-parallel-testing-worker-count <value>`.
    public static func parallelTestingWorkerCount(_ value: Int) -> Self {
        Self("-parallel-testing-worker-count", String(value))
    }
    /// Emits `-maximum-parallel-testing-workers <value>`.
    public static func maximumParallelTestingWorkers(_ value: Int) -> Self {
        Self("-maximum-parallel-testing-workers", String(value))
    }
    /// Emits `-quiet`.
    public static let quiet = Self("-quiet")
    /// Emits `-hideShellScriptEnvironment`.
    public static let hideShellScriptEnvironment = Self("-hideShellScriptEnvironment")
    /// Emits `-showTestPlans`.
    public static let showTestPlans = Self("-showTestPlans")
    /// Emits `-showBuildSettingsForIndex`.
    public static let showBuildSettingsForIndex = Self("-showBuildSettingsForIndex")
    /// Emits `-find-executable <value>`.
    public static func findExecutable(_ value: String) -> Self {
        Self("-find-executable", value)
    }
    /// Emits `-find-library <value>`.
    public static func findLibrary(_ value: String) -> Self {
        Self("-find-library", value)
    }
    /// Emits `-enableAddressSanitizer <YES|NO>`.
    public static func enableAddressSanitizer(_ enabled: Bool) -> Self {
        Self("-enableAddressSanitizer", enabled ? "YES" : "NO")
    }
    /// Emits `-enableThreadSanitizer <YES|NO>`.
    public static func enableThreadSanitizer(_ enabled: Bool) -> Self {
        Self("-enableThreadSanitizer", enabled ? "YES" : "NO")
    }
    /// Emits `-enableUndefinedBehaviorSanitizer <YES|NO>`.
    public static func enableUndefinedBehaviorSanitizer(_ enabled: Bool) -> Self {
        Self("-enableUndefinedBehaviorSanitizer", enabled ? "YES" : "NO")
    }
    /// Emits `-resultBundlePath <value>`.
    public static func resultBundlePath(_ value: String) -> Self {
        Self("-resultBundlePath", value)
    }
    /// Emits `-resultStreamPath <value>`.
    public static func resultStreamPath(_ value: String) -> Self {
        Self("-resultStreamPath", value)
    }
    /// Emits `-resultBundleVersion <value>`.
    public static func resultBundleVersion(_ value: String) -> Self {
        Self("-resultBundleVersion", value)
    }
    /// Emits `-clonedSourcePackagesDirPath <value>`.
    public static func clonedSourcePackagesDirPath(_ value: String) -> Self {
        Self("-clonedSourcePackagesDirPath", value)
    }
    /// Emits `-derivedDataPath <value>`.
    public static func derivedDataPath(_ value: String) -> Self {
        Self("-derivedDataPath", value)
    }
    /// Emits `-exportNotarizedApp`.
    public static let exportNotarizedApp = Self("-exportNotarizedApp")
    /// Emits `-enableCodeCoverage <YES|NO>`.
    public static func enableCodeCoverage(_ enabled: Bool) -> Self {
        Self("-enableCodeCoverage", enabled ? "YES" : "NO")
    }
    /// Emits `-importPath <value>`.
    public static func importPath(_ value: String) -> Self {
        Self("-importPath", value)
    }
    /// Emits `-skipUnavailableActions`.
    public static let skipUnavailableActions = Self("-skipUnavailableActions")
    /// Emits `-exportLocalizations`.
    public static let exportLocalizations = Self("-exportLocalizations")
    /// Emits `-importLocalizations`.
    public static let importLocalizations = Self("-importLocalizations")
    /// Emits `-localizationPath <value>`.
    public static func localizationPath(_ value: String) -> Self {
        Self("-localizationPath", value)
    }
    /// Emits `-exportLanguage <value>`.
    public static func exportLanguage(_ value: String) -> Self {
        Self("-exportLanguage", value)
    }
    /// Emits `-defaultLanguage <value>`.
    public static func defaultLanguage(_ value: String) -> Self {
        Self("-defaultLanguage", value)
    }
    /// Emits `-xctestrun <value>`.
    public static func xctestrun(_ value: String) -> Self {
        Self("-xctestrun", value)
    }
    /// Emits `-testProductsPath <value>`.
    public static func testProductsPath(_ value: String) -> Self {
        Self("-testProductsPath", value)
    }
    /// Emits `-enablePerformanceTestsDiagnostics <YES|NO>`.
    public static func enablePerformanceTestsDiagnostics(_ enabled: Bool) -> Self {
        Self("-enablePerformanceTestsDiagnostics", enabled ? "YES" : "NO")
    }
    /// Emits `-testPlan <value>`.
    public static func testPlan(_ value: String) -> Self {
        Self("-testPlan", value)
    }
    /// Emits `-only-testing:<identifier>`, e.g. `AppTests/LoginTests/testSuccess`.
    public static func onlyTesting(_ identifier: String) -> Self {
        Self("-only-testing:\(identifier)")
    }
    /// Emits `-only-testing @<path>`: reads newline-delimited test identifiers from a response file.
    public static func onlyTesting(responseFile path: String) -> Self {
        Self("-only-testing", "@\(path)")
    }
    /// Emits `-skip-testing:<identifier>`, e.g. `AppTests/LoginTests`.
    public static func skipTesting(_ identifier: String) -> Self {
        Self("-skip-testing:\(identifier)")
    }
    /// Emits `-test-timeouts-enabled <YES|NO>`.
    public static func testTimeoutsEnabled(_ enabled: Bool) -> Self {
        Self("-test-timeouts-enabled", enabled ? "YES" : "NO")
    }
    /// Emits `-default-test-execution-time-allowance <value>`.
    public static func defaultTestExecutionTimeAllowance(_ value: Int) -> Self {
        Self("-default-test-execution-time-allowance", String(value))
    }
    /// Emits `-maximum-test-execution-time-allowance <value>`.
    public static func maximumTestExecutionTimeAllowance(_ value: Int) -> Self {
        Self("-maximum-test-execution-time-allowance", String(value))
    }
    /// Emits `-test-iterations <value>`.
    public static func testIterations(_ value: Int) -> Self {
        Self("-test-iterations", String(value))
    }
    /// Emits `-retry-tests-on-failure`.
    public static let retryTestsOnFailure = Self("-retry-tests-on-failure")
    /// Emits `-run-tests-until-failure`.
    public static let runTestsUntilFailure = Self("-run-tests-until-failure")
    /// Emits `-test-repetition-relaunch-enabled <YES|NO>`.
    public static func testRepetitionRelaunchEnabled(_ enabled: Bool) -> Self {
        Self("-test-repetition-relaunch-enabled", enabled ? "YES" : "NO")
    }
    /// Emits `-only-test-configuration <value>`.
    public static func onlyTestConfiguration(_ value: String) -> Self {
        Self("-only-test-configuration", value)
    }
    /// Emits `-skip-test-configuration <value>`.
    public static func skipTestConfiguration(_ value: String) -> Self {
        Self("-skip-test-configuration", value)
    }
    /// Emits `-collect-test-diagnostics <value>`.
    public static func collectTestDiagnostics(_ value: String) -> Self {
        Self("-collect-test-diagnostics", value)
    }
    /// Emits `-testLanguage <value>`.
    public static func testLanguage(_ value: String) -> Self {
        Self("-testLanguage", value)
    }
    /// Emits `-testRegion <value>`.
    public static func testRegion(_ value: String) -> Self {
        Self("-testRegion", value)
    }
    /// Emits `-enumerate-tests`.
    public static let enumerateTests = Self("-enumerate-tests")
    /// Emits `-test-enumeration-style <value>`.
    public static func testEnumerationStyle(_ value: String) -> Self {
        Self("-test-enumeration-style", value)
    }
    /// Emits `-test-enumeration-format <value>`.
    public static func testEnumerationFormat(_ value: String) -> Self {
        Self("-test-enumeration-format", value)
    }
    /// Emits `-test-enumeration-output-path <value>`.
    public static func testEnumerationOutputPath(_ value: String) -> Self {
        Self("-test-enumeration-output-path", value)
    }
    /// Emits `-disableAutomaticPackageResolution`.
    public static let disableAutomaticPackageResolution = Self("-disableAutomaticPackageResolution")
    /// Emits `-onlyUsePackageVersionsFromResolvedFile`.
    public static let onlyUsePackageVersionsFromResolvedFile = Self("-onlyUsePackageVersionsFromResolvedFile")
    /// Emits `-skipPackageUpdates`.
    public static let skipPackageUpdates = Self("-skipPackageUpdates")
    /// Emits `-disablePackageRepositoryCache`.
    public static let disablePackageRepositoryCache = Self("-disablePackageRepositoryCache")
    /// Emits `-skipPackagePluginValidation`.
    public static let skipPackagePluginValidation = Self("-skipPackagePluginValidation")
    /// Emits `-skipMacroValidation`.
    public static let skipMacroValidation = Self("-skipMacroValidation")
    /// Emits `-packageCachePath <value>`.
    public static func packageCachePath(_ value: String) -> Self {
        Self("-packageCachePath", value)
    }
    /// Emits `-packageAuthorizationProvider <value>`.
    public static func packageAuthorizationProvider(_ value: String) -> Self {
        Self("-packageAuthorizationProvider", value)
    }
    /// Emits `-defaultPackageRegistryURL <value>`.
    public static func defaultPackageRegistryURL(_ value: String) -> Self {
        Self("-defaultPackageRegistryURL", value)
    }
    /// Emits `-packageDependencySCMToRegistryTransformation <value>`.
    public static func packageDependencySCMToRegistryTransformation(_ value: String) -> Self {
        Self("-packageDependencySCMToRegistryTransformation", value)
    }
    /// Emits `-skipPackageSignatureValidation`.
    public static let skipPackageSignatureValidation = Self("-skipPackageSignatureValidation")
    /// Emits `-packageFingerprintPolicy <value>`.
    public static func packageFingerprintPolicy(_ value: String) -> Self {
        Self("-packageFingerprintPolicy", value)
    }
    /// Emits `-packageSigningEntityPolicy <value>`.
    public static func packageSigningEntityPolicy(_ value: String) -> Self {
        Self("-packageSigningEntityPolicy", value)
    }
    /// Emits `-allowProvisioningUpdates`.
    public static let allowProvisioningUpdates = Self("-allowProvisioningUpdates")
    /// Emits `-allowProvisioningDeviceRegistration`.
    public static let allowProvisioningDeviceRegistration = Self("-allowProvisioningDeviceRegistration")
    /// Emits `-authenticationKeyPath <value>`.
    public static func authenticationKeyPath(_ value: String) -> Self {
        Self("-authenticationKeyPath", value)
    }
    /// Emits `-authenticationKeyID <value>`.
    public static func authenticationKeyID(_ value: String) -> Self {
        Self("-authenticationKeyID", value)
    }
    /// Emits `-authenticationKeyIssuerID <value>`.
    public static func authenticationKeyIssuerID(_ value: String) -> Self {
        Self("-authenticationKeyIssuerID", value)
    }
    /// Emits `-scmProvider <value>`.
    public static func scmProvider(_ value: String) -> Self {
        Self("-scmProvider", value)
    }
    /// Emits `-showBuildTimingSummary`.
    public static let showBuildTimingSummary = Self("-showBuildTimingSummary")
    /// Emits `-architectureVariant <value>`.
    public static func architectureVariant(_ value: String) -> Self {
        Self("-architectureVariant", value)
    }
    /// Emits `-buildVersion <value>`.
    public static func buildVersion(_ value: String) -> Self {
        Self("-buildVersion", value)
    }
    /// Emits `-checkForNewerComponents`.
    public static let checkForNewerComponents = Self("-checkForNewerComponents")
    /// Emits `-includeScreenshots`.
    public static let includeScreenshots = Self("-includeScreenshots")
    /// Emits `-mergeImport`.
    public static let mergeImport = Self("-mergeImport")
}
