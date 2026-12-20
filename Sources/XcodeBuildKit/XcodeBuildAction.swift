/// A build action `xcodebuild` performs.
///
/// The cases are the actions `xcodebuild` documents, so `XcodeBuildAction.allCases` enumerates
/// them. Pass several to ``XcodeBuild/actions(_:)`` to run them in order, as in
/// `xcodebuild clean install`.
public enum XcodeBuildAction: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `build`: builds the target in the build root (`SYMROOT`). `xcodebuild` builds when no action
    /// is given.
    case build
    /// `build-for-testing`: builds the target and its tests and writes an `.xctestrun` file to the
    /// build root. Requires a scheme.
    case buildForTesting = "build-for-testing"
    /// `analyze`: builds and analyzes a target or scheme. Requires a scheme.
    case analyze
    /// `archive`: archives a scheme. Requires a scheme.
    case archive
    /// `test`: tests a scheme, optionally on a destination. Requires a scheme.
    case test
    /// `test-without-building`: tests compiled bundles, found through a scheme's build root or an
    /// `.xctestrun` file.
    case testWithoutBuilding = "test-without-building"
    /// `docbuild`: builds the target and its documentation.
    case docbuild
    /// `installsrc`: copies the project's source to the source root (`SRCROOT`).
    case installsrc
    /// `install`: builds the target and installs it into its installation directory in the
    /// distribution root (`DSTROOT`).
    case install
    /// `clean`: removes build products and intermediate files from the build root.
    case clean
}
