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

    /// Emits `-verbose`.
    public static let verbose = Self("-verbose")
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
    /// Emits `-resultBundleVersion <version>`. `xcodebuild -help` documents `3` as the default.
    public static func resultBundleVersion(_ version: Int) -> Self {
        Self("-resultBundleVersion", String(version))
    }
    /// Emits `-clonedSourcePackagesDirPath <value>`.
    public static func clonedSourcePackagesDirPath(_ value: String) -> Self {
        Self("-clonedSourcePackagesDirPath", value)
    }
    /// Emits `-derivedDataPath <value>`.
    public static func derivedDataPath(_ value: String) -> Self {
        Self("-derivedDataPath", value)
    }
    /// Emits `-enableCodeCoverage <YES|NO>`.
    public static func enableCodeCoverage(_ enabled: Bool) -> Self {
        Self("-enableCodeCoverage", enabled ? "YES" : "NO")
    }
    /// Emits `-enableCodesizeProfile <YES|NO>`: generate SIL, LLVM IR, and optimization records for
    /// code size profiling.
    public static func enableCodesizeProfile(_ enabled: Bool) -> Self {
        Self("-enableCodesizeProfile", enabled ? "YES" : "NO")
    }
    /// Emits `-codesizeProfileOutputDir <path>`: where code size profiling output goes.
    public static func codesizeProfileOutputDir(_ path: String) -> Self {
        Self("-codesizeProfileOutputDir", path)
    }
    /// Emits `-skipUnavailableActions`.
    public static let skipUnavailableActions = Self("-skipUnavailableActions")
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
    /// Emits `-skip-testing @<path>`: reads newline-delimited test identifiers from a response file.
    public static func skipTesting(responseFile path: String) -> Self {
        Self("-skip-testing", "@\(path)")
    }
    /// Emits `-disable-concurrent-destination-testing`: run the suite to completion on one
    /// destination before starting the next.
    public static let disableConcurrentDestinationTesting = Self("-disable-concurrent-destination-testing")
    /// Emits `-parallelize-tests-among-destinations`: with parallel testing and several
    /// destinations, distribute test classes among them instead of running every test on each.
    public static let parallelizeTestsAmongDestinations = Self("-parallelize-tests-among-destinations")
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
    /// Emits `-collect-test-diagnostics <on-failure|never>`.
    public static func collectTestDiagnostics(_ collection: XcodeBuildTestDiagnosticsCollection) -> Self {
        Self("-collect-test-diagnostics", collection.rawValue)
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
    /// Emits `-test-enumeration-style <hierarchical|flat>`.
    public static func testEnumerationStyle(_ style: XcodeBuildTestEnumerationStyle) -> Self {
        Self("-test-enumeration-style", style.rawValue)
    }
    /// Emits `-test-enumeration-format <text|json>`.
    public static func testEnumerationFormat(_ format: XcodeBuildTestEnumerationFormat) -> Self {
        Self("-test-enumeration-format", format.rawValue)
    }
    /// Emits `-test-enumeration-output-path <value>`; `-` writes to standard output.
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
    /// Emits `-packageAuthorizationProvider <keychain|netrc>`.
    public static func packageAuthorizationProvider(_ provider: XcodeBuildPackageAuthorizationProvider) -> Self {
        Self("-packageAuthorizationProvider", provider.rawValue)
    }
    /// Emits `-defaultPackageRegistryURL <value>`.
    public static func defaultPackageRegistryURL(_ value: String) -> Self {
        Self("-defaultPackageRegistryURL", value)
    }
    /// Emits `-packageDependencySCMToRegistryTransformation <none|useRegistryIdentity|useRegistryIdentityAndSources>`.
    public static func packageDependencySCMToRegistryTransformation(_ transformation: XcodeBuildPackageRegistryTransformation) -> Self {
        Self("-packageDependencySCMToRegistryTransformation", transformation.rawValue)
    }
    /// Emits `-skipPackageSignatureValidation`.
    public static let skipPackageSignatureValidation = Self("-skipPackageSignatureValidation")
    /// Emits `-packageFingerprintPolicy <warn|strict>`.
    public static func packageFingerprintPolicy(_ policy: XcodeBuildPackagePolicy) -> Self {
        Self("-packageFingerprintPolicy", policy.rawValue)
    }
    /// Emits `-packageSigningEntityPolicy <warn|strict>`.
    public static func packageSigningEntityPolicy(_ policy: XcodeBuildPackagePolicy) -> Self {
        Self("-packageSigningEntityPolicy", policy.rawValue)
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
    /// Emits `-scmProvider <system|xcode>`.
    public static func scmProvider(_ provider: XcodeBuildSCMProvider) -> Self {
        Self("-scmProvider", provider.rawValue)
    }
    /// Emits `-showBuildTimingSummary`.
    public static let showBuildTimingSummary = Self("-showBuildTimingSummary")
    /// Emits `-<name>=<value>`, which sets the user default `name` for this invocation.
    public static func userDefault(_ name: String, _ value: String) -> Self {
        Self("-\(name)=\(value)")
    }
}
