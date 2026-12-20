/// How `notarytool` authenticates with the notary service, for ``NotaryTool/credentials(_:)``.
public enum NotaryCredentials: Sendable, Equatable, Hashable {
    /// `--keychain-profile <profile> [--keychain <path>]`: credentials saved earlier with
    /// ``NotaryTool/storeCredentials(_:source:storage:validate:)``. No secret reaches argv.
    ///
    /// - Parameters:
    ///   - profile: The profile name given to `store-credentials`.
    ///   - keychain: The keychain file that holds the profile; `nil` searches the default keychains.
    ///     notarytool prompts to unlock it when it is locked.
    case keychainProfile(String, keychain: String? = nil)

    /// Credentials passed directly on the command line.
    case source(NotaryCredentialSource)

    /// The arguments these credentials render.
    public var arguments: [String] {
        switch self {
        case .keychainProfile(let profile, let keychain):
            ["--keychain-profile", profile] + (keychain.map { ["--keychain", $0] } ?? [])
        case .source(let source):
            source.arguments
        }
    }
}

/// Credentials `notarytool` reads from its command line.
public enum NotaryCredentialSource: Sendable, Equatable, Hashable {
    /// `--key <path> --key-id <id> [--issuer <issuer>]`: an App Store Connect API key.
    ///
    /// - Parameters:
    ///   - keyPath: The private key file (`.p8`).
    ///   - keyID: The API key identifier.
    ///   - issuer: The issuer identifier (a UUID). Team keys need it; individual keys must omit it.
    case apiKey(keyPath: String, keyID: String, issuer: String?)

    /// `--apple-id <apple-id> --team-id <team> [--password <password>]`: an Apple ID with an
    /// app-specific password.
    ///
    /// A password passed here is visible to other local users in the process list. With `nil`,
    /// notarytool asks for it at a secure terminal prompt, so prefer
    /// ``NotaryCredentials/keychainProfile(_:keychain:)`` when there is no terminal.
    ///
    /// - Parameters:
    ///   - appleID: The developer Apple ID.
    ///   - teamID: The developer team identifier.
    ///   - password: The app-specific password; `nil` prompts for it.
    case appleID(String, teamID: String, password: String?)

    /// The arguments this source renders.
    public var arguments: [String] {
        switch self {
        case .apiKey(let keyPath, let keyID, let issuer):
            ["--key", keyPath, "--key-id", keyID] + (issuer.map { ["--issuer", $0] } ?? [])
        case .appleID(let appleID, let teamID, let password):
            ["--apple-id", appleID, "--team-id", teamID] + (password.map { ["--password", $0] } ?? [])
        }
    }
}

/// Where `notarytool store-credentials` saves a profile.
public enum NotaryKeychainStorage: Sendable, Equatable, Hashable {
    /// `--keychain <path>`: a specific keychain file. notarytool prompts to unlock it when it is
    /// locked.
    case keychain(path: String)
    /// `--sync`: the iCloud Keychain, so the profile syncs across devices; the "Local Items"
    /// keychain when iCloud Keychain is off.
    case iCloudSync

    /// The arguments this storage renders.
    public var arguments: [String] {
        switch self {
        case .keychain(let path): ["--keychain", path]
        case .iCloudSync: ["--sync"]
        }
    }
}

/// An output format of `notarytool --output-format`.
public enum NotaryOutputFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Human-readable text (notarytool's default).
    case normal
    /// JSON.
    case json
    /// A property list.
    case plist
}

/// How ``NotaryTool/submit(_:wait:webhook:s3Acceleration:force:)`` waits for processing to end.
public struct NotaryWait: Sendable, Equatable, Hashable {
    /// The arguments this value renders.
    public let arguments: [String]

    private init(_ arguments: [String]) {
        self.arguments = arguments
    }

    /// `--wait`: poll until processing is complete.
    public static let untilDone = Self(["--wait"])

    /// `--wait --timeout <duration>`: poll until processing is complete or `duration` passes. The
    /// service keeps processing after the timeout.
    public static func timeout(_ duration: NotaryDuration) -> Self {
        Self(["--wait", "--timeout", duration.argumentValue])
    }
}

/// A `notarytool --timeout` duration.
public enum NotaryDuration: Sendable, Equatable, Hashable {
    /// Whole seconds, rendered `<n>s`.
    case seconds(Int)
    /// Whole minutes, rendered `<n>m`.
    case minutes(Int)
    /// Whole hours, rendered `<n>h`.
    case hours(Int)

    /// The value notarytool expects after `--timeout`: an integer followed by `s`, `m`, or `h`.
    public var argumentValue: String {
        switch self {
        case .seconds(let value): "\(value)s"
        case .minutes(let value): "\(value)m"
        case .hours(let value): "\(value)h"
        }
    }
}
