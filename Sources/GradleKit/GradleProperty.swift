import Foundation

/// A Gradle `-P` project property, rendered as `-P<key>=<value>` before the tasks.
///
/// Arguments are visible to other local users in the process list. Pass a secret as an
/// `ORG_GRADLE_PROJECT_<key>` environment variable instead, which Gradle reads as the same
/// project property.
///
/// ## Usage
/// ```swift
/// let output = try await Gradle(context: shell)
///     .property(GradleProperty(key: "flavorName", value: "staging"))
///     .task(.bundleRelease)
///     .run()
/// ```
public struct GradleProperty: Sendable, Equatable, Hashable {
    /// The arguments this property renders, e.g. `["-PversionCode=42"]`.
    public let arguments: [String]

    /// Creates a `-P<key>=<value>` property.
    public init(key: String, value: String) {
        self.arguments = ["-P\(key)=\(value)"]
    }

    /// `-PversionCode=<code>`. Takes effect only when the build script reads `versionCode`.
    public static func versionCode(_ code: Int) -> Self {
        Self(key: "versionCode", value: String(code))
    }

    /// `-PversionName=<name>`. Takes effect only when the build script reads `versionName`.
    public static func versionName(_ name: String) -> Self {
        Self(key: "versionName", value: name)
    }
}
