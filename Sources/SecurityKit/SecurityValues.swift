import Foundation

/// Which keychains `lock-keychain` locks.
public enum SecurityLockTarget: Sendable, Equatable, Hashable {
    /// The default keychain; adds nothing.
    case defaultKeychain
    /// One keychain, by file name or path.
    case keychain(String)
    /// Every keychain (`-a`).
    case all
}

/// A policy `find-identity -p` evaluates. `security help find-identity` lists these.
public enum SecurityIdentityPolicy: String, Sendable, Equatable, Hashable, CaseIterable {
    /// The X.509 basic policy, which `security` uses when none is given.
    case basic
    /// SSL client authentication.
    case sslClient = "ssl-client"
    /// SSL server authentication.
    case sslServer = "ssl-server"
    /// S/MIME.
    case smime
    /// EAP.
    case eap
    /// IPsec.
    case ipsec
    /// iChat.
    case ichat
    /// Code signing.
    case codesigning
    /// The system default policy.
    case sysDefault = "sys-default"
    /// Kerberos KDC.
    case sysKerberosKDC = "sys-kerberos-kdc"
    /// Mac App Store receipts.
    case macAppStore = "macappstore"
    /// Apple ID sharing.
    case appleID
}

/// Picks the one certificate `delete-certificate` or `delete-identity` removes.
public enum SecurityCertificateSelector: Sendable, Equatable, Hashable {
    /// `-c <name>`: a string found in the certificate's common name.
    case name(String)
    /// `-Z <hash>`: the certificate's SHA-256 or SHA-1 hash.
    case hash(String)

    /// The arguments this selector renders.
    public var arguments: [String] {
        switch self {
        case .name(let name): ["-c", name]
        case .hash(let hash): ["-Z", hash]
        }
    }
}

/// How `find-generic-password` and `find-internet-password` show the password of the item they find.
///
/// The password goes to the command's output, never into argv; capture or discard that output
/// accordingly.
public enum SecurityPasswordDisplay: Sendable, Equatable, Hashable, CaseIterable {
    /// `-g`: the item's attributes, plus its password on standard error.
    case withAttributes
    /// `-w`: only the password, on standard output.
    case passwordOnly

    /// The arguments this choice renders.
    public var arguments: [String] {
        switch self {
        case .withAttributes: ["-g"]
        case .passwordOnly: ["-w"]
        }
    }
}

/// A criterion `find-generic-password` uses to pick the item it finds.
public struct SecurityGenericPasswordMatch: Sendable, Equatable, Hashable {
    /// The arguments this criterion renders.
    public let arguments: [String]

    /// Creates a criterion the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-a <account>`: matches the account.
    public static func account(_ account: String) -> Self { Self("-a", account) }
    /// `-s <service>`: matches the service.
    public static func service(_ service: String) -> Self { Self("-s", service) }
    /// `-c <creator>`: matches the four-character creator code.
    public static func creator(_ code: String) -> Self { Self("-c", code) }
    /// `-C <type>`: matches the four-character item type code.
    public static func itemType(_ code: String) -> Self { Self("-C", code) }
    /// `-D <kind>`: matches the kind.
    public static func kind(_ kind: String) -> Self { Self("-D", kind) }
    /// `-G <value>`: matches the generic attribute.
    public static func value(_ value: String) -> Self { Self("-G", value) }
    /// `-j <comment>`: matches the comment.
    public static func comment(_ comment: String) -> Self { Self("-j", comment) }
    /// `-l <label>`: matches the label.
    public static func label(_ label: String) -> Self { Self("-l", label) }
}

/// A criterion `find-internet-password` uses to pick the item it finds.
public struct SecurityInternetPasswordMatch: Sendable, Equatable, Hashable {
    /// The arguments this criterion renders.
    public let arguments: [String]

    /// Creates a criterion the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-a <account>`: matches the account.
    public static func account(_ account: String) -> Self { Self("-a", account) }
    /// `-s <server>`: matches the server.
    public static func server(_ server: String) -> Self { Self("-s", server) }
    /// `-c <creator>`: matches the four-character creator code.
    public static func creator(_ code: String) -> Self { Self("-c", code) }
    /// `-C <type>`: matches the four-character item type code.
    public static func itemType(_ code: String) -> Self { Self("-C", code) }
    /// `-d <domain>`: matches the security domain.
    public static func securityDomain(_ domain: String) -> Self { Self("-d", domain) }
    /// `-D <kind>`: matches the kind.
    public static func kind(_ kind: String) -> Self { Self("-D", kind) }
    /// `-j <comment>`: matches the comment.
    public static func comment(_ comment: String) -> Self { Self("-j", comment) }
    /// `-l <label>`: matches the label.
    public static func label(_ label: String) -> Self { Self("-l", label) }
    /// `-p <path>`: matches the path.
    public static func path(_ path: String) -> Self { Self("-p", path) }
    /// `-P <port>`: matches the port number.
    public static func port(_ port: Int) -> Self { Self("-P", String(port)) }
    /// `-r <protocol>`: matches the four-character protocol code.
    public static func networkProtocol(_ code: String) -> Self { Self("-r", code) }
    /// `-t <type>`: matches the four-character authentication type code.
    public static func authenticationType(_ code: String) -> Self { Self("-t", code) }
}

/// The items `export -t` writes.
public enum SecurityExportType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Certificates.
    case certs
    /// Every key.
    case allKeys
    /// Public keys.
    case pubKeys
    /// Private keys.
    case privKeys
    /// Identities: certificates with their private keys.
    case identities
    /// Everything; `security`'s default.
    case all
}

/// A data format for `export -f`. `security help export` and `man security` list these.
public enum SecurityExportFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// OpenSSL.
    case openssl
    /// OpenSSH version 1.
    case openssh1
    /// OpenSSH version 2.
    case openssh2
    /// BSAFE.
    case bsafe
    /// PKCS #7.
    case pkcs7
    /// PKCS #8.
    case pkcs8
    /// PKCS #12.
    case pkcs12
    /// A PEM sequence.
    case pemseq
    /// X.509.
    case x509
}

/// A trust policy for `add-trusted-cert -p` and `verify-cert -p`.
///
/// `security help add-trusted-cert`, `security help verify-cert`, and `man security` each list a
/// slightly different set; a command reports a policy it does not accept. `verify-cert` also takes
/// a policy OID, through ``init(_:)``.
public struct SecurityTrustPolicy: Sendable, Equatable, Hashable {
    /// The policy name the tool reads.
    public let rawValue: String

    /// Creates a policy the static members below do not name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `basic`.
    public static let basic = Self("basic")
    /// `ssl`.
    public static let ssl = Self("ssl")
    /// `smime`.
    public static let smime = Self("smime")
    /// `codeSign`.
    public static let codeSign = Self("codeSign")
    /// `IPSec`.
    public static let ipSec = Self("IPSec")
    /// `iChat`; listed for `add-trusted-cert` only.
    public static let iChat = Self("iChat")
    /// `swUpdate`.
    public static let swUpdate = Self("swUpdate")
    /// `pkgSign`.
    public static let pkgSign = Self("pkgSign")
    /// `pkinitClient`; listed for `add-trusted-cert` only.
    public static let pkinitClient = Self("pkinitClient")
    /// `pkinitServer`; listed for `add-trusted-cert` only.
    public static let pkinitServer = Self("pkinitServer")
    /// `eap`.
    public static let eap = Self("eap")
    /// `macappstore`.
    public static let macAppStore = Self("macappstore")
    /// `appleID`.
    public static let appleID = Self("appleID")
    /// `timestamping`.
    public static let timestamping = Self("timestamping")
}

/// The trust result `add-trusted-cert -r` records.
public enum SecurityTrustResult: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Trust the certificate as a root; `security`'s default.
    case trustRoot
    /// Trust a non-root certificate as if it were a root.
    case trustAsRoot
    /// Explicitly distrust the certificate.
    case deny
    /// Neither trust nor distrust; other constraints still apply.
    case unspecified
}

/// An error `add-trusted-cert -e` allows: one of the names `man security` lists, or a numeric code.
public struct SecurityAllowedTrustError: Sendable, Equatable, Hashable {
    /// The value the tool reads.
    public let rawValue: String

    /// Creates an allowed error the static members below do not name.
    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// `certExpired`.
    public static let certExpired = Self("certExpired")
    /// `hostnameMismatch`.
    public static let hostnameMismatch = Self("hostnameMismatch")
    /// A numeric error code.
    public static func code(_ value: Int) -> Self { Self(String(value)) }
}

/// A trust-settings constraint or file option for `add-trusted-cert`.
public struct SecurityTrustSettingsOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-r <resultType>`.
    public static func resultType(_ result: SecurityTrustResult) -> Self { Self("-r", result.rawValue) }
    /// `-p <policy>`: a policy constraint; may be given more than once.
    public static func policy(_ policy: SecurityTrustPolicy) -> Self { Self("-p", policy.rawValue) }
    /// `-a <appPath>`: an application constraint.
    public static func application(_ path: String) -> Self { Self("-a", path) }
    /// `-s <policyString>`: a policy-specific string; may be given more than once.
    public static func policyString(_ value: String) -> Self { Self("-s", value) }
    /// `-e <allowedError>`: an allowed error; may be given more than once.
    public static func allowedError(_ error: SecurityAllowedTrustError) -> Self { Self("-e", error.rawValue) }
    /// `-u <keyUsage>`: the key usage, a sum of the codes `man security` lists (`-1` for any).
    public static func keyUsage(_ usage: Int) -> Self { Self("-u", String(usage)) }
    /// `-k <keychain>`: the keychain the certificate is added to.
    public static func keychain(_ keychain: String) -> Self { Self("-k", keychain) }
    /// `-i <settingsFileIn>`: an input trust settings file instead of the domain's settings.
    public static func settingsFileIn(_ path: String) -> Self { Self("-i", path) }
    /// `-o <settingsFileOut>`: an output trust settings file instead of the domain's settings.
    public static func settingsFileOut(_ path: String) -> Self { Self("-o", path) }
}

/// The trust settings domain `dump-trust-settings` reads.
public enum SecurityTrustSettingsDomain: Sendable, Equatable, Hashable, CaseIterable {
    /// The user's trust settings; `security`'s default, adds nothing.
    case user
    /// The admin trust settings (`-d`).
    case admin
    /// The system trust settings (`-s`).
    case system

    /// The arguments this domain renders.
    public var arguments: [String] {
        switch self {
        case .user: []
        case .admin: ["-d"]
        case .system: ["-s"]
        }
    }
}

/// A revocation check for `verify-cert -R`. `security help verify-cert` lists these.
public enum SecurityRevocationCheck: String, Sendable, Equatable, Hashable, CaseIterable {
    /// Check revocation status with OCSP.
    case ocsp
    /// Require a positive response for verification to succeed.
    case require
    /// Consult cached responses only, with no network requests.
    case offline
}

/// An option for `verify-cert`.
public struct SecurityVerifyCertOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    /// `-c <certFile>`: a certificate to verify; repeat it for a chain, leaf first.
    public static func certificate(_ path: String) -> Self { Self("-c", path) }
    /// `-r <rootCertFile>`: a root certificate; may be given more than once.
    public static func root(_ path: String) -> Self { Self("-r", path) }
    /// `-p <policy>`: the policy to verify against; `security` uses `basic` when none is given.
    public static func policy(_ policy: SecurityTrustPolicy) -> Self { Self("-p", policy.rawValue) }
    /// `-C`: use the client policy instead of the server policy (`ssl`, `IPSec`, `eap`).
    public static let client = Self("-C")
    /// `-d <date>`: verify as of this GMT date, `YYYY-MM-DD-hh:mm:ss` or `YYYY-MM-DD`.
    public static func date(_ date: String) -> Self { Self("-d", date) }
    /// `-k <keychain>`: a keychain to search; may be given more than once.
    public static func keychain(_ keychain: String) -> Self { Self("-k", keychain) }
    /// `-n <name>`: the name to verify (`ssl`, `IPSec`, `smime`). `security` reads a name that
    /// starts with `-` as ``noKeychainSearchList`` followed by an option.
    public static func name(_ name: String) -> Self { Self("-n", name) }
    /// `-N`: do not search the keychain search list.
    public static let noKeychainSearchList = Self("-N")
    /// `-L`: use local certificates only; do not fetch missing CA certificates.
    public static let localOnly = Self("-L")
    /// `-l`: the leaf certificate is a CA.
    public static let leafIsCA = Self("-l")
    /// `-q`: quiet.
    public static let quiet = Self("-q")
    /// `-R <revCheckOption>`: a revocation check; may be given more than once.
    public static func revocationCheck(_ check: SecurityRevocationCheck) -> Self { Self("-R", check.rawValue) }
    /// `-P`: print the constructed chain in PEM format.
    public static let pemChain = Self("-P")
    /// `-t`: print certificate contents as text.
    public static let text = Self("-t")
    /// `-v`: verbose output, with per-certificate trust results.
    public static let verbose = Self("-v")
}
