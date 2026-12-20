import Foundation

/// A Gradle task option, rendered right after the task it belongs to.
///
/// Gradle binds a task option to the task before it on the command line, so a task option is
/// attached to its ``GradleTask`` with ``GradleTask/appendingOptions(_:)``, never passed as a
/// global ``GradleFlag``. The factories below model `--rerun`, which every task accepts, and the
/// options of `Test` tasks (`test`, `testDebugUnitTest`, and the like). Options of Gradle's other
/// built-in tasks are parameters of their ``GradleTask`` factories, e.g.
/// ``GradleTask/dependencies(configuration:)``.
///
/// ## Usage
/// ```swift
/// let task = GradleTask.unitTest(variant: "debug")
///     .appendingOptions([.tests("com.example.app.LoginTest"), .failFast, .rerun])
/// // testDebugUnitTest --tests com.example.app.LoginTest --fail-fast --rerun
///
/// let detekt = GradleTask("detekt").appendingOptions([GradleTaskOption("--auto-correct")])
/// ```
public struct GradleTaskOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model, e.g. `GradleTaskOption("--auto-correct")`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    // MARK: - Every task

    /// `--rerun`: run the task even if it is up to date.
    public static let rerun = Self("--rerun")

    // MARK: - Test tasks

    /// `--tests <pattern>`: include the matching test classes or methods, in addition to the
    /// task's own filters. `*` is a wildcard. Repeat the option for several patterns.
    public static func tests(_ pattern: String) -> Self {
        Self("--tests", pattern)
    }

    /// `--fail-fast`: stop the test run after the first failed test.
    public static let failFast = Self("--fail-fast")

    /// `--no-fail-fast`: run every test even after a failure.
    public static let noFailFast = Self("--no-fail-fast")

    /// `--debug-jvm`: start the test process suspended and listening for a debugger on port 5005.
    public static let debugJVM = Self("--debug-jvm")

    /// `--no-debug-jvm`: do not start the test process for debugging.
    public static let noDebugJVM = Self("--no-debug-jvm")

    /// `--test-dry-run`: simulate the test run without executing the tests.
    public static let testDryRun = Self("--test-dry-run")

    /// `--no-test-dry-run`: execute the tests.
    public static let noTestDryRun = Self("--no-test-dry-run")
}
