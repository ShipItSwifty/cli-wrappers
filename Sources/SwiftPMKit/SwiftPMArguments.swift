internal import WrapperSupport

// `swift` reads an option value that starts with a dash (`--product -x`, `--filter -slow`) as the
// next option and fails, so every option value is attached to its option as one `--name=value`
// argument.
extension ArgumentList {
    /// Appends `name=value` when `value` is present.
    mutating func attach(_ name: String, _ value: String?) {
        equalsOption(name, value)
    }

    /// Appends `name=value` when `value` is present.
    mutating func attach(_ name: String, _ value: Int?) {
        equalsOption(name, value)
    }

    /// Appends `name` and `value` as two arguments when `value` is present, for the options whose
    /// two-argument form `swift` itself looks for in its own command line.
    ///
    /// `swift test` forwards its command line to Swift Testing and removes only a separate
    /// `--xunit-output <path>` pair before pointing Swift Testing at a sibling
    /// `<name>-swift-testing.<ext>` file. A joined `--xunit-output=<path>` is not removed, so Swift
    /// Testing reuses that path and overwrites XCTest's report.
    ///
    /// `swift` reads a separate value that starts with a dash as the next option, so such a value
    /// gets a `./` prefix, which names the same relative path.
    mutating func separate(_ name: String, _ value: String?) {
        guard let value else { return }
        append(contentsOf: [name, value.hasPrefix("-") ? "./" + value : value])
    }

    /// Appends `name=value` once per value, for options that repeat.
    mutating func attachEach(_ name: String, _ values: [String]) {
        for value in values {
            equalsOption(name, value)
        }
    }
}
