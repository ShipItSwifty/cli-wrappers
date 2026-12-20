/// When testing collects verbose diagnostics, for `-collect-test-diagnostics`.
public enum XcodeBuildTestDiagnosticsCollection: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `on-failure`: collect diagnostics, such as a sysdiagnose, when a test fails.
    case onFailure = "on-failure"
    /// `never`: never collect them.
    case never
}

/// How `-enumerate-tests` organizes the tests it lists, for `-test-enumeration-style`.
public enum XcodeBuildTestEnumerationStyle: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `hierarchical`: grouped by test plan, target, and class. The tool's default.
    case hierarchical
    /// `flat`: a flat list of identifiers that `-only-testing` and `-skip-testing` accept.
    case flat
}

/// The output format of `-enumerate-tests`, for `-test-enumeration-format`.
public enum XcodeBuildTestEnumerationFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `text`: human-readable text. The tool's default.
    case text
    /// `json`: machine-readable JSON.
    case json
}

/// The credential store used when resolving packages, for `-packageAuthorizationProvider`.
public enum XcodeBuildPackageAuthorizationProvider: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `keychain`.
    case keychain
    /// `netrc`.
    case netrc
}

/// The transformation applied to source-control package dependencies, for
/// `-packageDependencySCMToRegistryTransformation`.
public enum XcodeBuildPackageRegistryTransformation: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `none`: no transformation.
    case noTransformation = "none"
    /// `useRegistryIdentity`.
    case useRegistryIdentity
    /// `useRegistryIdentityAndSources`.
    case useRegistryIdentityAndSources
}

/// A package checking policy, for `-packageFingerprintPolicy` and `-packageSigningEntityPolicy`.
public enum XcodeBuildPackagePolicy: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `warn`.
    case warn
    /// `strict`.
    case strict
}

/// The implementation used for Git operations, for `-scmProvider`.
public enum XcodeBuildSCMProvider: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `system`.
    case system
    /// `xcode`.
    case xcode
}
