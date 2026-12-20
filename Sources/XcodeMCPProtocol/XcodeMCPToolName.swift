#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// The name of a tool that Xcode's MCP server offers, as passed to `tools/call`.
///
/// The set is open: ``init(_:)`` takes any name. The members below are the 62 tools Xcode 27.3 is known
/// to offer, with the Xcode mode that is thought to offer each. A saved Xcode 27.3 `tools/list` capture from a
/// headless Xcode lists 51 of them and no others. The other 11 (`XcodeGetCurrentFile`, `XcodeGlob`,
/// `XcodeGrep`, `XcodeLS`, `XcodeListNavigatorIssues`, `XcodeListWindows`, `XcodeMV`, `XcodeMakeDir`,
/// `XcodeRead`, `XcodeUpdate`, and `XcodeWrite`) come from earlier captures that were not re-verified.
/// Another Xcode release may add or remove members.
public struct XcodeMCPToolName: Sendable, Hashable, Codable {
    /// The tool's name.
    public let rawValue: String

    /// Creates a tool name the members below do not model.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// Decodes the name from a JSON string.
    public init(from decoder: any Decoder) throws {
        self.rawValue = try decoder.singleValueContainer().decode(String.self)
    }

    /// Encodes the name as a JSON string.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    /// `AddEntitlement` (Xcode with UI and headless).
    public static let addEntitlement = Self("AddEntitlement")
    /// `AddInfoPlist` (Xcode with UI and headless).
    public static let addInfoPlist = Self("AddInfoPlist")
    /// `BuildProject` (Xcode with UI and headless).
    public static let buildProject = Self("BuildProject")
    /// `DeviceInteractionEndSession` (Xcode with UI and headless).
    public static let deviceInteractionEndSession = Self("DeviceInteractionEndSession")
    /// `DeviceInteractionInstallAndRun` (Xcode with UI and headless).
    public static let deviceInteractionInstallAndRun = Self("DeviceInteractionInstallAndRun")
    /// `DeviceInteractionStartSession` (Xcode with UI and headless).
    public static let deviceInteractionStartSession = Self("DeviceInteractionStartSession")
    /// `DeviceInteractionStartWorkspaceSession` (Xcode with UI and headless).
    public static let deviceInteractionStartWorkspaceSession = Self("DeviceInteractionStartWorkspaceSession")
    /// `DeviceInteractionSynthesize` (Xcode with UI and headless).
    public static let deviceInteractionSynthesize = Self("DeviceInteractionSynthesize")
    /// `DocumentationSearch` (Xcode with UI and headless).
    public static let documentationSearch = Self("DocumentationSearch")
    /// `GetBuildLog` (Xcode with UI and headless).
    public static let getBuildLog = Self("GetBuildLog")
    /// `GetCodeCoverage` (Xcode with UI and headless).
    public static let getCodeCoverage = Self("GetCodeCoverage")
    /// `GetConsoleOutput` (Xcode with UI and headless).
    public static let getConsoleOutput = Self("GetConsoleOutput")
    /// `GetCrashIssueLogs` (Xcode with UI and headless).
    public static let getCrashIssueLogs = Self("GetCrashIssueLogs")
    /// `GetFieldPerformanceIssueLogs` (Xcode with UI and headless).
    public static let getFieldPerformanceIssueLogs = Self("GetFieldPerformanceIssueLogs")
    /// `GetFileCompilerFlags` (Xcode with UI and headless).
    public static let getFileCompilerFlags = Self("GetFileCompilerFlags")
    /// `GetTargetBuildSettings` (Xcode with UI and headless).
    public static let getTargetBuildSettings = Self("GetTargetBuildSettings")
    /// `GetTestList` (Xcode with UI and headless).
    public static let getTestList = Self("GetTestList")
    /// `GetTopCrashIssues` (Xcode with UI and headless).
    public static let getTopCrashIssues = Self("GetTopCrashIssues")
    /// `GetTopFieldPerformanceIssues` (Xcode with UI and headless).
    public static let getTopFieldPerformanceIssues = Self("GetTopFieldPerformanceIssues")
    /// `InvokeDebuggerCommand` (Xcode with UI and headless).
    public static let invokeDebuggerCommand = Self("InvokeDebuggerCommand")
    /// `LocalizationPlanner` (Xcode with UI and headless).
    public static let localizationPlanner = Self("LocalizationPlanner")
    /// `LocalizationStatus` (Xcode with UI and headless).
    public static let localizationStatus = Self("LocalizationStatus")
    /// `RenderPreview` (Xcode with UI and headless).
    public static let renderPreview = Self("RenderPreview")
    /// `RunAllTests` (Xcode with UI and headless).
    public static let runAllTests = Self("RunAllTests")
    /// `RunCodeSnippet` (Xcode with UI and headless).
    public static let runCodeSnippet = Self("RunCodeSnippet")
    /// `RunProject` (Xcode with UI and headless).
    public static let runProject = Self("RunProject")
    /// `RunSomeTests` (Xcode with UI and headless).
    public static let runSomeTests = Self("RunSomeTests")
    /// `StopProject` (Xcode with UI and headless).
    public static let stopProject = Self("StopProject")
    /// `StringCatalogRead` (Xcode with UI and headless).
    public static let stringCatalogRead = Self("StringCatalogRead")
    /// `StringCatalogReadMetadata` (Xcode with UI and headless).
    public static let stringCatalogReadMetadata = Self("StringCatalogReadMetadata")
    /// `StringCatalogTranslationContext` (Xcode with UI and headless).
    public static let stringCatalogTranslationContext = Self("StringCatalogTranslationContext")
    /// `StringCatalogWriteStrings` (Xcode with UI and headless).
    public static let stringCatalogWriteStrings = Self("StringCatalogWriteStrings")
    /// `StringCatalogWriteTranslation` (Xcode with UI and headless).
    public static let stringCatalogWriteTranslation = Self("StringCatalogWriteTranslation")
    /// `UpdateFileCompilerFlags` (Xcode with UI and headless).
    public static let updateFileCompilerFlags = Self("UpdateFileCompilerFlags")
    /// `UpdateTargetBuildSetting` (Xcode with UI and headless).
    public static let updateTargetBuildSetting = Self("UpdateTargetBuildSetting")
    /// `XcodeCloseWorkspace` (headless Xcode only).
    public static let xcodeCloseWorkspace = Self("XcodeCloseWorkspace")
    /// `XcodeGetCurrentFile` (probably Xcode with UI only; unverified).
    public static let xcodeGetCurrentFile = Self("XcodeGetCurrentFile")
    /// `XcodeGlob` (probably Xcode with UI only; unverified).
    public static let xcodeGlob = Self("XcodeGlob")
    /// `XcodeGrep` (probably Xcode with UI only; unverified).
    public static let xcodeGrep = Self("XcodeGrep")
    /// `XcodeLS` (probably Xcode with UI only; unverified).
    public static let xcodeLS = Self("XcodeLS")
    /// `XcodeListNavigatorIssues` (probably Xcode with UI only; unverified).
    public static let xcodeListNavigatorIssues = Self("XcodeListNavigatorIssues")
    /// `XcodeListRunDestinations` (Xcode with UI and headless).
    public static let xcodeListRunDestinations = Self("XcodeListRunDestinations")
    /// `XcodeListSchemes` (Xcode with UI and headless).
    public static let xcodeListSchemes = Self("XcodeListSchemes")
    /// `XcodeListTargets` (Xcode with UI and headless).
    public static let xcodeListTargets = Self("XcodeListTargets")
    /// `XcodeListTemplates` (Xcode with UI and headless).
    public static let xcodeListTemplates = Self("XcodeListTemplates")
    /// `XcodeListTestPlans` (Xcode with UI and headless).
    public static let xcodeListTestPlans = Self("XcodeListTestPlans")
    /// `XcodeListWindows` (probably Xcode with UI only; unverified).
    public static let xcodeListWindows = Self("XcodeListWindows")
    /// `XcodeListWorkspaces` (headless Xcode only).
    public static let xcodeListWorkspaces = Self("XcodeListWorkspaces")
    /// `XcodeMV` (probably Xcode with UI only; unverified).
    public static let xcodeMV = Self("XcodeMV")
    /// `XcodeMakeDir` (probably Xcode with UI only; unverified).
    public static let xcodeMakeDir = Self("XcodeMakeDir")
    /// `XcodeMessageSend` (offered by headless Xcode; whether Xcode with UI also offers it is unverified).
    public static let xcodeMessageSend = Self("XcodeMessageSend")
    /// `XcodeNewProject` (headless Xcode only).
    public static let xcodeNewProject = Self("XcodeNewProject")
    /// `XcodeNewTarget` (Xcode with UI and headless).
    public static let xcodeNewTarget = Self("XcodeNewTarget")
    /// `XcodeOpenWorkspace` (headless Xcode only).
    public static let xcodeOpenWorkspace = Self("XcodeOpenWorkspace")
    /// `XcodeRM` (Xcode with UI and headless).
    public static let xcodeRM = Self("XcodeRM")
    /// `XcodeRead` (probably Xcode with UI only; unverified).
    public static let xcodeRead = Self("XcodeRead")
    /// `XcodeRefreshCodeIssuesInFile` (Xcode with UI and headless).
    public static let xcodeRefreshCodeIssuesInFile = Self("XcodeRefreshCodeIssuesInFile")
    /// `XcodeSwitchRunDestination` (Xcode with UI and headless).
    public static let xcodeSwitchRunDestination = Self("XcodeSwitchRunDestination")
    /// `XcodeSwitchScheme` (Xcode with UI and headless).
    public static let xcodeSwitchScheme = Self("XcodeSwitchScheme")
    /// `XcodeSwitchTestPlan` (Xcode with UI and headless).
    public static let xcodeSwitchTestPlan = Self("XcodeSwitchTestPlan")
    /// `XcodeUpdate` (probably Xcode with UI only; unverified).
    public static let xcodeUpdate = Self("XcodeUpdate")
    /// `XcodeWrite` (probably Xcode with UI only; unverified).
    public static let xcodeWrite = Self("XcodeWrite")

    /// Every member above, sorted by name.
    public static let allKnown: [Self] = [
        .addEntitlement,
        .addInfoPlist,
        .buildProject,
        .deviceInteractionEndSession,
        .deviceInteractionInstallAndRun,
        .deviceInteractionStartSession,
        .deviceInteractionStartWorkspaceSession,
        .deviceInteractionSynthesize,
        .documentationSearch,
        .getBuildLog,
        .getCodeCoverage,
        .getConsoleOutput,
        .getCrashIssueLogs,
        .getFieldPerformanceIssueLogs,
        .getFileCompilerFlags,
        .getTargetBuildSettings,
        .getTestList,
        .getTopCrashIssues,
        .getTopFieldPerformanceIssues,
        .invokeDebuggerCommand,
        .localizationPlanner,
        .localizationStatus,
        .renderPreview,
        .runAllTests,
        .runCodeSnippet,
        .runProject,
        .runSomeTests,
        .stopProject,
        .stringCatalogRead,
        .stringCatalogReadMetadata,
        .stringCatalogTranslationContext,
        .stringCatalogWriteStrings,
        .stringCatalogWriteTranslation,
        .updateFileCompilerFlags,
        .updateTargetBuildSetting,
        .xcodeCloseWorkspace,
        .xcodeGetCurrentFile,
        .xcodeGlob,
        .xcodeGrep,
        .xcodeLS,
        .xcodeListNavigatorIssues,
        .xcodeListRunDestinations,
        .xcodeListSchemes,
        .xcodeListTargets,
        .xcodeListTemplates,
        .xcodeListTestPlans,
        .xcodeListWindows,
        .xcodeListWorkspaces,
        .xcodeMV,
        .xcodeMakeDir,
        .xcodeMessageSend,
        .xcodeNewProject,
        .xcodeNewTarget,
        .xcodeOpenWorkspace,
        .xcodeRM,
        .xcodeRead,
        .xcodeRefreshCodeIssuesInFile,
        .xcodeSwitchRunDestination,
        .xcodeSwitchScheme,
        .xcodeSwitchTestPlan,
        .xcodeUpdate,
        .xcodeWrite,
    ]
}
