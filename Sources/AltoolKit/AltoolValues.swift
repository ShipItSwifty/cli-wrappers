internal import WrapperSupport

/// How `altool` authenticates with App Store Connect, for ``Altool/authentication(_:)``.
public enum AltoolAuthentication: Sendable, Equatable, Hashable {
    /// `--username <username> [--password <password>]`: an App Store Connect username and password.
    ///
    /// - Parameters:
    ///   - username: The App Store Connect username.
    ///   - password: Where altool reads the password; `nil` makes it read the password from stdin.
    case password(username: String, password: AltoolPassword?)

    /// `--api-key <key> --api-issuer <issuer> [--p8-file-path <path>|--auth-string <key>]
    /// [--api-key-subject user]`: an App Store Connect API key.
    ///
    /// - Parameters:
    ///   - apiKey: The API key identifier (`--api-key`).
    ///   - apiIssuer: The issuer identifier (`--api-issuer`).
    ///   - privateKey: The private key; `nil` lets altool search its default key folders for
    ///     `AuthKey_<apiKey>.p8`.
    ///   - userSubject: Pass `--api-key-subject user`, for key files without the `ApiKey_` prefix.
    case apiKey(String, apiIssuer: String, privateKey: AltoolPrivateKey? = nil, userSubject: Bool = false)

    /// The arguments this authentication renders.
    public var arguments: [String] {
        var values = ArgumentList()
        switch self {
        case .password(let username, let password):
            values.option("--username", username)
            values.option("--password", password?.argumentValue)
        case .apiKey(let apiKey, let apiIssuer, let privateKey, let userSubject):
            values.option("--api-key", apiKey)
            values.option("--api-issuer", apiIssuer)
            values.append(contentsOf: privateKey?.arguments ?? [])
            if userSubject {
                values.append(contentsOf: ["--api-key-subject", "user"])
            }
        }
        return values.arguments
    }
}

/// Where `altool --password` reads a password.
public enum AltoolPassword: Sendable, Equatable, Hashable {
    /// `@keychain:<name>`: a keychain item, such as one saved with
    /// ``Altool/storePasswordInKeychainItem(_:username:password:storage:)``.
    case keychainItem(String)
    /// `@env:<variable>`: an environment variable of the altool process.
    case environment(String)
    /// The password itself. Other local users can read it from the process list.
    case plain(String)

    /// The value altool expects after `--password`.
    public var argumentValue: String {
        switch self {
        case .keychainItem(let name): "@keychain:\(name)"
        case .environment(let variable): "@env:\(variable)"
        case .plain(let password): password
        }
    }
}

/// The App Store Connect API private key `altool` signs with.
public enum AltoolPrivateKey: Sendable, Equatable, Hashable {
    /// `--p8-file-path <path>`: the `.p8` key file.
    case p8File(String)
    /// `--auth-string <key>`: the key's contents between its BEGIN and END lines. Other local users
    /// can read it from the process list.
    case authString(String)

    /// The arguments this key renders.
    public var arguments: [String] {
        switch self {
        case .p8File(let path): ["--p8-file-path", path]
        case .authString(let key): ["--auth-string", key]
        }
    }
}

/// A UDP upload method for `altool --transport`, which needs iTMSTransporter from the Transporter
/// app. altool's help marks `--throttle` as required with it.
public enum AltoolTransport: Sendable, Equatable, Hashable {
    /// `--transport Aspera --throttle <kbps>`.
    case aspera(throttleKbps: Int)
    /// `--transport Signiant --throttle <kbps>`.
    case signiant(throttleKbps: Int)

    /// The arguments this transport renders.
    public var arguments: [String] {
        switch self {
        case .aspera(let kbps): ["--transport", "Aspera", "--throttle", String(kbps)]
        case .signiant(let kbps): ["--transport", "Signiant", "--throttle", String(kbps)]
        }
    }
}

/// The asset pack version ``Altool/assetPackStatus(_:)`` reports on.
public enum AltoolAssetPackQuery: Sendable, Equatable, Hashable {
    /// `--asset-pack-version-id <id>`.
    case versionID(String)
    /// `--apple-id <id> --asset-pack-identifier <identifier> --version <version>`.
    ///
    /// - Parameters:
    ///   - appleID: The app's Apple ID in App Store Connect.
    ///   - assetPackIdentifier: The asset pack's developer name.
    ///   - version: The asset pack version number.
    case identifier(appleID: String, assetPackIdentifier: String, version: String)

    /// The arguments this query renders.
    public var arguments: [String] {
        switch self {
        case .versionID(let id):
            ["--asset-pack-version-id", id]
        case .identifier(let appleID, let assetPackIdentifier, let version):
            ["--apple-id", appleID, "--asset-pack-identifier", assetPackIdentifier, "--version", version]
        }
    }
}

/// The build ``Altool/buildStatus(_:wait:)`` reports on.
public enum AltoolBuildQuery: Sendable, Equatable, Hashable {
    /// `--delivery-id <id>`: the delivery identifier a successful upload prints.
    case deliveryID(String)
    /// `--apple-id <id> --bundle-version <version> --bundle-short-version-string <version>
    /// --platform <platform>`.
    ///
    /// - Parameters:
    ///   - appleID: The app's Apple ID in App Store Connect.
    ///   - bundleVersion: The build's `CFBundleVersion`.
    ///   - bundleShortVersionString: The build's `CFBundleShortVersionString`.
    ///   - platform: The app's platform.
    case app(appleID: String, bundleVersion: String, bundleShortVersionString: String, platform: AltoolPlatform)

    /// The arguments this query renders.
    public var arguments: [String] {
        switch self {
        case .deliveryID(let id):
            ["--delivery-id", id]
        case .app(let appleID, let bundleVersion, let bundleShortVersionString, let platform):
            [
                "--apple-id", appleID, "--bundle-version", bundleVersion, "--bundle-short-version-string", bundleShortVersionString,
                "--platform", platform.rawValue,
            ]
        }
    }
}

/// Filters for ``Altool/listApps(providerPublicID:filter:)``; each set value renders its
/// `--filter-*` flag.
public struct AltoolAppFilter: Sendable, Equatable, Hashable {
    /// `--filter-apple-id <id>`.
    public var appleID: String?
    /// `--filter-bundle-id <id>`.
    public var bundleID: String?
    /// `--filter-name <name>`.
    public var name: String?
    /// `--filter-sku <sku>`.
    public var sku: String?
    /// `--filter-platform <platform>`.
    public var platform: AltoolPlatform?

    /// Creates a filter; every value defaults to `nil`, which filters nothing.
    ///
    /// - Parameters:
    ///   - appleID: Only the app with this Apple ID.
    ///   - bundleID: Only the app with this bundle identifier.
    ///   - name: Only apps with this name.
    ///   - sku: Only the app with this SKU.
    ///   - platform: Only apps for this platform.
    public init(
        appleID: String? = nil,
        bundleID: String? = nil,
        name: String? = nil,
        sku: String? = nil,
        platform: AltoolPlatform? = nil
    ) {
        self.appleID = appleID
        self.bundleID = bundleID
        self.name = name
        self.sku = sku
        self.platform = platform
    }

    /// The arguments this filter renders.
    public var arguments: [String] {
        var values = ArgumentList()
        values.option("--filter-apple-id", appleID)
        values.option("--filter-bundle-id", bundleID)
        values.option("--filter-name", name)
        values.option("--filter-sku", sku)
        values.option("--filter-platform", platform?.rawValue)
        return values.arguments
    }
}

/// A platform value `altool` accepts for `--platform` and `--filter-platform`.
public enum AltoolPlatform: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `macos`.
    case macOS = "macos"
    /// `ios`.
    case iOS = "ios"
    /// `appletvos`.
    case tvOS = "appletvos"
    /// `visionos`.
    case visionOS = "visionos"
}

/// An output format of `altool --output-format`.
public enum AltoolOutputFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// An XML property list.
    case xml
    /// JSON.
    case json
    /// Human-readable text (altool's default).
    case normal
}

/// The direction of ``Altool/appStoreText(_:transfer:appleID:bundleShortVersionString:platform:beta:)``.
public enum AltoolTextTransfer: String, Sendable, Equatable, Hashable, CaseIterable {
    /// `--upload`: send the folder's text to App Store Connect.
    case upload
    /// `--download`: write the current text into the folder.
    case download

    /// The arguments this direction renders.
    public var arguments: [String] { ["--\(rawValue)"] }
}

/// Where `altool` stores a keychain item.
public enum AltoolKeychainStorage: Sendable, Equatable, Hashable {
    /// `--keychain <path>`: a specific keychain file.
    case keychain(path: String)
    /// `--sync`: lets the keychain item sync with iCloud.
    case iCloudSync

    /// The arguments this storage renders.
    public var arguments: [String] {
        switch self {
        case .keychain(let path): ["--keychain", path]
        case .iCloudSync: ["--sync"]
        }
    }
}
