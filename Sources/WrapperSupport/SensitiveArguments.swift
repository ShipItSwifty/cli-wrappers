import Foundation

/// Hides the values in an argv that can hold a credential, for the text of an error.
///
/// The argv a process runs with is never changed. Names stay readable, so an error still says which
/// option or property was passed. A reference to a credential (`@env:NAME`, `file:<path>`) stays
/// too. The rules match how the tools spell their options, so they also cover arguments passed
/// through `custom(_:)` and `trailingArguments(_:)`.
package enum SensitiveArguments {
    /// What replaces a hidden value.
    package static let mask = "<redacted>"

    /// `arguments` with every value that can hold a credential replaced by ``mask``.
    ///
    /// - Parameters:
    ///   - arguments: The argv after the executable.
    ///   - executable: The executable's name or path. A few tools need rules of their own: the
    ///     `-p` of `security create-keychain` is a password and the `-p` of `security export` is not.
    package static func redact(_ arguments: [String], executable: String) -> [String] {
        let tool = (executable as NSString).lastPathComponent
        let securityOptions = tool == "security" ? arguments.lazy.compactMap { securityPasswordOptions[$0] }.first ?? [] : []
        // `bundle exec fastlane` and similar launchers put the tool's name in the argv.
        let isFastlane = tool == "fastlane" || arguments.prefix(3).contains("fastlane")

        var result: [String] = []
        // Whether the argument before the current one was itself a hidden value, so not an option.
        var previousIsValue = false
        for (index, argument) in arguments.enumerated() {
            let previous = index > 0 && !previousIsValue ? arguments[index - 1] : ""
            let beforePrevious = index > 1 ? arguments[index - 2] : ""
            previousIsValue = true
            if securityOptions.contains(previous) || namesCredentialOption(previous) {
                result.append(maskedValue(argument, of: previous))
            } else if previous == "--environment-variables" {
                result.append(mask)
            } else if previous == "-http-proxy", !argument.contains("://"), let at = argument.lastIndex(of: "@") {
                result.append(mask + argument[at...])
            } else if ["-P", "-D", "--dart-define"].contains(previous), argument.contains("=") {
                result.append(maskedAssignment(argument))
            } else if isIntentExtra(beforePrevious, key: previous) || (tool == "adb" && beforePrevious == "pair") {
                result.append(hidden(argument))
            } else {
                previousIsValue = false
                result.append(redactOne(argument, isFastlane: isFastlane))
            }
        }
        return result
    }

    // MARK: - Rules

    /// The options that take a password, by `security` subcommand.
    private static let securityPasswordOptions: [String: Set<String>] = [
        "create-keychain": ["-p"],
        "unlock-keychain": ["-p"],
        "set-keychain-password": ["-o", "-p"],
        "set-key-partition-list": ["-k"],
        "set-generic-password-partition-list": ["-k"],
        "set-internet-password-partition-list": ["-k"],
        "import": ["-P"],
        "export": ["-P"],
        "add-generic-password": ["-p", "-w", "-X"],
        "add-internet-password": ["-w", "-X"],
    ]

    /// An argument that carries its own value: `--name=value`, `NAME=value`, `key:value`, or a URL.
    private static func redactOne(_ argument: String, isFastlane: Bool) -> String {
        guard argument.hasPrefix("-") else {
            let assignment = maskedNamedValue(argument, separator: "=")
            if assignment != argument { return assignment }
            let parameter = isFastlane ? maskedNamedValue(argument, separator: ":") : argument
            return parameter != argument ? parameter : redactURL(argument)
        }
        guard let equals = argument.firstIndex(of: "=") else { return redactURL(argument) }
        let name = String(argument[..<equals])
        let value = String(argument[argument.index(after: equals)...])
        if namesCredentialOption(name) {
            return "\(name)=\(maskedValue(value, of: name))"
        }
        if name == "--environment-variables" {
            return "\(name)=\(mask)"
        }
        // `-Pname=value` and `-Dname=value`: a property can hold anything, a signing password included.
        if name.hasPrefix("-P") || name.hasPrefix("-D") {
            return "\(name)=\(hidden(value))"
        }
        // `--remote_header=name=value`, `--dart-define=NAME=value`.
        if name == "--dart-define" || name.hasSuffix("_header") {
            return "\(name)=\(maskedAssignment(value))"
        }
        // `--action_env=NAME=value`, `--define=name=value`.
        if name.hasSuffix("_env") || name == "--define" {
            return "\(name)=\(maskedNamedValue(value, separator: "="))"
        }
        return redactURL(argument)
    }

    /// Whether `option` is an option whose value is a credential. The name has to end in the word, so
    /// `--password-file` and `--store-password-in-keychain-item` are not among them.
    private static func namesCredentialOption(_ option: String) -> Bool {
        // `-grpc-use-token` takes no value.
        guard option.hasPrefix("-"), option != "-grpc-use-token" else { return false }
        let name = normalized(option)
        return name == "pass" || credentialOptionEndings.contains { name.hasSuffix($0) }
    }

    private static let credentialOptionEndings = [
        "password", "passphrase", "storepass", "keypass", "kspass", "secret", "token", "authstring", "mapskey",
    ]

    /// Whether `name` is the name of a property, variable, or parameter that holds a credential.
    private static func namesCredential(_ name: String) -> Bool {
        let name = normalized(name)
        guard !name.hasSuffix("path"), !name.hasSuffix("file") else { return false }
        return credentialWords.contains { name.contains($0) }
    }

    private static let credentialWords = [
        "passw", "passphrase", "secret", "token", "credential", "apikey", "privatekey", "accesskey",
    ]

    /// Whether `option` and `key` are the start of an `am` intent extra (`--es <key> <value>`). The
    /// short `-e` is also an option of other commands, so it counts only when the key names a credential.
    private static func isIntentExtra(_ option: String, key: String) -> Bool {
        option == "-e" ? namesCredential(key) : intentExtras.contains(option)
    }

    private static let intentExtras: Set<String> = [
        "--es", "--ez", "--ei", "--el", "--ef", "--ed", "--eu", "--ecn", "--eia", "--eial", "--ela", "--elal", "--efa", "--efal",
        "--eda", "--edal", "--esa", "--esal",
    ]

    // MARK: - Masking

    /// `value` masked, unless it says where the tool finds the credential.
    private static func maskedValue(_ value: String, of option: String) -> String {
        let name = normalized(option)
        // apksigner and bundletool: `pass:<password>`, `env:<name>`, `file:<path>`, `stdin`.
        if option.hasPrefix("--"), name.hasSuffix("kspass") || name.hasSuffix("keypass") {
            if value.hasPrefix("pass:") { return "pass:" + mask }
            if value.hasPrefix("env:") || value.hasPrefix("file:") || value == "stdin" { return value }
        }
        // altool and notarytool: `@env:<name>`, `@keychain:<item>`.
        if option == "--password", value.hasPrefix("@env:") || value.hasPrefix("@keychain:") { return value }
        return mask
    }

    /// `name=value` with the value hidden.
    private static func maskedAssignment(_ text: String) -> String {
        guard let equals = text.firstIndex(of: "=") else { return text }
        return text[...equals] + hidden(String(text[text.index(after: equals)...]))
    }

    /// `name<separator>value` with the value hidden when the name says it is a credential.
    private static func maskedNamedValue(_ text: String, separator: Character) -> String {
        guard let index = text.firstIndex(of: separator) else { return text }
        let name = String(text[..<index])
        guard name.allSatisfy({ $0.isLetter || $0.isNumber || "_-.".contains($0) }), namesCredential(name) else { return text }
        return text[...index] + hidden(String(text[text.index(after: index)...]))
    }

    /// The mask, or `value` itself when it is empty or a boolean: those hold no credential and say
    /// how the tool was configured.
    private static func hidden(_ value: String) -> String {
        ["", "true", "false", "YES", "NO"].contains(value) ? value : mask
    }

    /// `argument` with the user info, query values, and fragment of the URL in it hidden.
    private static func redactURL(_ argument: String) -> String {
        guard let scheme = argument.range(of: "://") else { return argument }
        // `adb shell` words can arrive quoted for the device's shell.
        let quote = argument.hasSuffix("'") ? "'" : ""
        var rest = String(argument[scheme.upperBound...].dropLast(quote.count))

        var fragment = ""
        if let hash = rest.firstIndex(of: "#") {
            fragment = "#" + mask
            rest = String(rest[..<hash])
        }
        var query = ""
        if let mark = rest.firstIndex(of: "?") {
            let parameters = rest[rest.index(after: mark)...].split(separator: "&", omittingEmptySubsequences: false).map(String.init)
            query = "?" + parameters.map { $0.contains("=") ? maskedAssignment($0) : hidden($0) }.joined(separator: "&")
            rest = String(rest[..<mark])
        }
        if let at = rest.prefix(while: { $0 != "/" }).lastIndex(of: "@") {
            rest = mask + rest[at...]
        }
        return argument[..<scheme.upperBound] + rest + query + fragment + quote
    }

    /// `name` in lower case without separators, so `STORE_PASSWORD` and `storePassword` compare equal.
    private static func normalized(_ name: String) -> String {
        name.lowercased().filter { $0.isLetter || $0.isNumber }
    }
}
