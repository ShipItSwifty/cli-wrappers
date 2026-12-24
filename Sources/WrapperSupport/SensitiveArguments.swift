import Foundation

/// Hides the values in an argv that can hold a credential, for the text of an error.
///
/// The argv a process runs with is never changed. Names stay readable, so an error still says which
/// option or property was passed. A reference to a credential (`@env:NAME`, `file:<path>`) stays
/// too. The rules match how the tools spell their options, so they also cover arguments passed
/// through `custom(_:)` and `trailingArguments(_:)`. That makes them a best effort: a wrapper records
/// a value whose spelling does not give it away with ``CommandSpec/select(_:sensitive:)``.
package struct SensitiveArguments: Sendable {
    /// What replaces a hidden value.
    package static let mask = "<redacted>"

    /// The argv with every value that can hold a credential replaced by ``mask``.
    package private(set) var arguments: [String] = []

    /// The values to remove from output: the recorded ones, and those an option or a name says are
    /// credentials. An argument hidden only because it could be one (`-Pvariant=release`) is not
    /// among them, because its value can be an ordinary word of the output.
    private var credentials: Set<String>

    /// Masks an argv.
    ///
    /// - Parameters:
    ///   - values: The argv after the executable.
    ///   - executable: The executable's name or path. A few tools need rules of their own: the
    ///     `-p` of `security create-keychain` is a password and the `-p` of `security export` is not.
    ///   - recorded: Values the wrapper knows to be sensitive, hidden wherever they are an argument.
    package init(_ values: [String], executable: String, recorded: [String] = []) {
        credentials = Set(recorded)
        let recordedArguments = Set(recorded.filter { !$0.isEmpty }.flatMap { [$0, quoteShellArgument($0)] })
        let tool = (executable as NSString).lastPathComponent
        let securityOptions = tool == "security" ? values.lazy.compactMap { Self.securityPasswordOptions[$0] }.first ?? [] : []
        // `bundle exec fastlane` and similar launchers put the tool's name in the argv.
        let isFastlane = tool == "fastlane" || values.prefix(3).contains("fastlane")

        for (index, argument) in values.enumerated() {
            let previous = index > 0 ? values[index - 1] : ""
            let beforePrevious = index > 1 ? values[index - 2] : ""
            if recordedArguments.contains(argument) {
                arguments.append(Self.mask)
            } else if securityOptions.contains(previous) || Self.namesCredentialOption(previous) {
                // `previous` can also be a flag without a value (`--show-token --password=…`), which
                // makes `argument` an option. It is hidden as well, since a credential can look like
                // an option, but the credential in it is still found for the output.
                _ = redactOne(argument, isFastlane: isFastlane)
                arguments.append(maskedValue(argument, of: previous))
            } else if previous == "--environment-variables" {
                arguments.append(maskedEnvironment(argument))
            } else if previous == "--extra-params" {
                arguments.append(maskedList(argument))
            } else if previous == "-http-proxy", !argument.contains("://"), let at = argument.lastIndex(of: "@") {
                arguments.append(maskedUserInfo(argument[..<at]) + argument[at...])
            } else if Self.assignmentOptions.contains(previous), argument.contains("=") {
                arguments.append(maskedAssignment(argument))
            } else if Self.isIntentExtra(beforePrevious, key: previous) {
                arguments.append(hidden(argument, isCredential: Self.namesCredential(previous)))
            } else if tool == "adb", beforePrevious == "pair" {
                arguments.append(hidden(argument, isCredential: true))
            } else {
                arguments.append(redactOne(argument, isFastlane: isFastlane))
            }
        }
    }

    // MARK: - Output

    /// `text` without the credentials in this argv.
    package func scrub(_ text: String) -> String {
        String(decoding: scrub(Data(text.utf8)), as: UTF8.self)
    }

    /// `output` without the credentials in this argv. Every other byte is kept, so output that is not
    /// UTF-8 stays as it was.
    package func scrub(_ output: Data) -> Data {
        // The longest first, so a credential that contains another one is replaced whole.
        let values = credentials.map { Data($0.utf8) }.filter { $0.count >= Self.shortestScrubbed }.sorted { $0.count > $1.count }
        return values.reduce(into: output) { output, value in
            guard Self.publicDefaults.allSatisfy({ Data($0.utf8) != value }) else { return }
            var start = output.startIndex
            while let range = output.range(of: value, in: start..<output.endIndex) {
                output.replaceSubrange(range, with: Data(Self.mask.utf8))
                start = range.lowerBound + Self.mask.utf8.count
            }
        }
    }

    /// Shorter values are part of too many ordinary words to remove from output.
    private static let shortestScrubbed = 4

    /// The published default passwords of the Android debug keystore and the JDK's `cacerts`. They
    /// protect nothing, and `android` is part of many paths.
    private static let publicDefaults = ["android", "changeit"]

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

    /// The options that take `name=value`, where the value can hold anything, a password included.
    private static let assignmentOptions: Set<String> = [
        "-P", "-D", "--project-prop", "--system-prop", "--dart-define", "--android-project-arg", "--env",
    ]

    /// An argument that carries its own value: `--name=value`, `NAME=value`, `key:value`, or a URL.
    private mutating func redactOne(_ argument: String, isFastlane: Bool) -> String {
        guard argument.hasPrefix("-") else {
            let assignment = maskedNamedValue(argument, separator: "=")
            if assignment != argument { return assignment }
            let parameter = isFastlane ? maskedNamedValue(argument, separator: ":") : argument
            return parameter != argument ? parameter : redactURL(argument)
        }
        guard let equals = argument.firstIndex(of: "=") else { return redactURL(argument) }
        let name = String(argument[..<equals])
        let value = String(argument[argument.index(after: equals)...])
        if Self.namesCredentialOption(name) {
            return "\(name)=\(maskedValue(value, of: name))"
        }
        if name == "--environment-variables" {
            return "\(name)=\(maskedEnvironment(value))"
        }
        if name == "--extra-params" {
            return "\(name)=\(maskedList(value))"
        }
        // `-Pname=value` and `-Dname=value`: a property can hold anything, a signing password included.
        if name.hasPrefix("-P") || name.hasPrefix("-D") {
            return "\(name)=\(hidden(value, isCredential: Self.namesCredential(name)))"
        }
        // `--remote_header=name=value`, `--dart-define=NAME=value`.
        if Self.assignmentOptions.contains(name) || name.hasSuffix("_header") {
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
        // `-grpc-use-token` takes no value. An option that carries its own value (`--profile=token`)
        // says nothing about the argument after it.
        guard option.hasPrefix("-"), option != "-grpc-use-token", !option.contains("=") else { return false }
        let name = normalized(option)
        return ["pass", "otp"].contains(name) || credentialOptionEndings.contains { name.hasSuffix($0) }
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
        "keycontent", "keydata", "authorization",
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
    private mutating func maskedValue(_ value: String, of option: String) -> String {
        let name = Self.normalized(option)
        // apksigner and bundletool: `pass:<password>`, `env:<name>`, `file:<path>`, `stdin`.
        if option.hasPrefix("--"), name.hasSuffix("kspass") || name.hasSuffix("keypass") {
            if value.hasPrefix("pass:") { return "pass:" + masked(String(value.dropFirst("pass:".count))) }
            if value.hasPrefix("env:") || value.hasPrefix("file:") || value == "stdin" { return value }
        }
        // altool and notarytool: `@env:<name>`, `@keychain:<item>`.
        if option == "--password", value.hasPrefix("@env:") || value.hasPrefix("@keychain:") { return value }
        return masked(value)
    }

    /// The mask for `value`, which is also removed from output.
    private mutating func masked(_ value: String) -> String {
        credentials.insert(value)
        // An `adb shell` word can be quoted for the device's shell, which prints it without the quotes.
        if value.count > 2, value.hasPrefix("'"), value.hasSuffix("'") {
            credentials.insert(value.dropFirst().dropLast().replacingOccurrences(of: #"'\''"#, with: "'"))
        }
        return Self.mask
    }

    /// The mask for a URL's or proxy's `user:password`. A user name as long as an access token can be
    /// one (`https://<token>@host`), so it is removed from output too; a shorter one can be a word.
    private mutating func maskedUserInfo(_ userInfo: Substring) -> String {
        let parts = userInfo.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
        if let user = parts.first, user.count >= 20 {
            credentials.insert(String(user))
        }
        if parts.count == 2 {
            credentials.insert(String(parts[1]))
        }
        return Self.mask
    }

    /// The mask for a JSON object of environment variables.
    private mutating func maskedEnvironment(_ json: String) -> String {
        let variables = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: String] ?? [:]
        credentials.formUnion(variables.filter { Self.namesCredential($0.key) }.values)
        return Self.mask
    }

    /// One argument that holds a command line of its own, joined with spaces.
    private mutating func maskedList(_ text: String) -> String {
        let list = Self(text.split(separator: " ", omittingEmptySubsequences: false).map(String.init), executable: "")
        credentials.formUnion(list.credentials)
        return list.arguments.joined(separator: " ")
    }

    /// `name=value` with the value hidden.
    private mutating func maskedAssignment(_ text: String) -> String {
        guard let equals = text.firstIndex(of: "=") else { return text }
        let value = String(text[text.index(after: equals)...])
        return text[...equals] + hidden(value, isCredential: Self.namesCredential(String(text[..<equals])))
    }

    /// `name<separator>value` with the value hidden when the name says it is a credential.
    private mutating func maskedNamedValue(_ text: String, separator: Character) -> String {
        guard let index = text.firstIndex(of: separator) else { return text }
        let name = String(text[..<index])
        guard name.allSatisfy({ $0.isLetter || $0.isNumber || "_-.".contains($0) }), Self.namesCredential(name) else { return text }
        return text[...index] + hidden(String(text[text.index(after: index)...]), isCredential: true)
    }

    /// The mask, or `value` itself when it is empty or a boolean: those hold no credential and say
    /// how the tool was configured. `isCredential` also removes it from output.
    private mutating func hidden(_ value: String, isCredential: Bool) -> String {
        guard !["", "true", "false", "YES", "NO"].contains(value) else { return value }
        return isCredential ? masked(value) : Self.mask
    }

    /// `argument` with the user info, query values, and fragment of the URL in it hidden.
    private mutating func redactURL(_ argument: String) -> String {
        guard let scheme = argument.range(of: "://") else { return argument }
        // `adb shell` words can arrive quoted for the device's shell.
        let quote = argument.hasSuffix("'") ? "'" : ""
        var rest = String(argument[scheme.upperBound...].dropLast(quote.count))

        var fragment = ""
        if let hash = rest.firstIndex(of: "#") {
            fragment = "#" + Self.mask
            rest = String(rest[..<hash])
        }
        var query = ""
        if let mark = rest.firstIndex(of: "?") {
            let parameters = rest[rest.index(after: mark)...].split(separator: "&", omittingEmptySubsequences: false).map(String.init)
            query =
                "?" + parameters.map { $0.contains("=") ? maskedAssignment($0) : hidden($0, isCredential: false) }.joined(separator: "&")
            rest = String(rest[..<mark])
        }
        if let at = rest.prefix(while: { $0 != "/" }).lastIndex(of: "@") {
            rest = maskedUserInfo(rest[..<at]) + rest[at...]
        }
        return argument[..<scheme.upperBound] + rest + query + fragment + quote
    }

    /// `name` in lower case without separators, so `STORE_PASSWORD` and `storePassword` compare equal.
    private static func normalized(_ name: String) -> String {
        name.lowercased().filter { $0.isLetter || $0.isNumber }
    }
}
