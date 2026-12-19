import Foundation

// MARK: - One-expression helpers

/// `name` when `enabled`.
package func flag(_ name: String, _ enabled: Bool) -> [String] {
    enabled ? [name] : []
}

/// `name value` when `value` is present.
package func option(_ name: String, _ value: String?) -> [String] {
    value.map { [name, $0] } ?? []
}

/// `name value` when `value` is present.
package func option(_ name: String, _ value: Int?) -> [String] {
    value.map { [name, String($0)] } ?? []
}

/// `name value` when `value` is present, in fixed notation.
package func option(_ name: String, _ value: Double?) -> [String] {
    value.map { [name, fixedNotation($0)] } ?? []
}

/// `name=value` as one argument when `value` is present.
package func equalsOption(_ name: String, _ value: String?) -> [String] {
    value.map { ["\(name)=\($0)"] } ?? []
}

/// `--name` or `--no-name` for a boolean the tool declares as `--name/--no-name`; `nil` leaves the
/// tool's own default.
package func toggle(_ name: String, _ value: Bool?) -> [String] {
    guard let value else { return [] }
    return [value ? "--\(name)" : "--no-\(name)"]
}

/// `name on` or `name off` for an option that takes `on` or `off`.
package func onOff(_ name: String, _ value: Bool?) -> [String] {
    value.map { [name, $0 ? "on" : "off"] } ?? []
}

/// `name true` or `name false` for an option that takes a boolean value.
package func trueFalse(_ name: String, _ value: Bool?) -> [String] {
    value.map { [name, $0 ? "true" : "false"] } ?? []
}

/// `name value` once per value, for options that repeat.
package func repeated(_ name: String, _ values: [String]) -> [String] {
    values.flatMap { [name, $0] }
}

/// The entries of `values` ordered by key, so a dictionary renders the same argv every time.
package func sortedByKey(_ values: [String: String]) -> [(key: String, value: String)] {
    values.sorted { $0.key < $1.key }
}

// MARK: - Accumulator

/// Builds an argv step by step.
///
/// Use it instead of a long `+` chain of `[String]` values, which Swift 6.2 on Linux can fail to
/// type-check in reasonable time:
///
/// ```swift
/// var args = ArgumentList(["device", "info", "files"])
/// args.option("--username", username)
/// args.toggle("recurse", recurse)
/// args.append(contentsOf: filter.arguments)
/// return args.arguments
/// ```
package struct ArgumentList: Sendable, Equatable {
    /// The arguments accumulated so far.
    package private(set) var arguments: [String]

    package init(_ arguments: [String] = []) {
        self.arguments = arguments
    }

    /// Appends one argument.
    package mutating func append(_ value: String) {
        arguments.append(value)
    }

    /// Appends several arguments.
    package mutating func append(contentsOf values: [String]) {
        arguments += values
    }

    /// Appends `name` when `enabled`.
    package mutating func flag(_ name: String, _ enabled: Bool) {
        if enabled {
            arguments.append(name)
        }
    }

    /// Appends `name value` when `value` is present.
    package mutating func option(_ name: String, _ value: String?) {
        if let value {
            arguments += [name, value]
        }
    }

    /// Appends `name value` when `value` is present.
    package mutating func option(_ name: String, _ value: Int?) {
        if let value {
            arguments += [name, String(value)]
        }
    }

    /// Appends `name value` in fixed notation when `value` is present.
    package mutating func option(_ name: String, _ value: Double?) {
        if let value {
            arguments += [name, fixedNotation(value)]
        }
    }

    /// Appends `name=value` as one argument when `value` is present.
    package mutating func equalsOption(_ name: String, _ value: String?) {
        if let value {
            arguments.append("\(name)=\(value)")
        }
    }

    /// Appends `name=value` as one argument when `value` is present.
    package mutating func equalsOption(_ name: String, _ value: Int?) {
        if let value {
            arguments.append("\(name)=\(value)")
        }
    }

    /// Appends `--name` or `--no-name`; `nil` appends nothing.
    package mutating func toggle(_ name: String, _ value: Bool?) {
        if let value {
            arguments.append(value ? "--\(name)" : "--no-\(name)")
        }
    }

    /// Appends `name on` or `name off`; `nil` appends nothing.
    package mutating func onOff(_ name: String, _ value: Bool?) {
        if let value {
            arguments += [name, value ? "on" : "off"]
        }
    }

    /// Appends `name true` or `name false`; `nil` appends nothing.
    package mutating func trueFalse(_ name: String, _ value: Bool?) {
        if let value {
            arguments += [name, value ? "true" : "false"]
        }
    }

    /// Appends `name value` once per value.
    package mutating func repeated(_ name: String, _ values: [String]) {
        for value in values {
            arguments += [name, value]
        }
    }
}

// MARK: - Value rendering

/// Renders `value` without an exponent, so a tool that parses plain decimals accepts it.
///
/// `Double.description` switches to scientific notation for small and large magnitudes
/// (`1e-05`, `1e+16`); this keeps its shortest round-trip digits and moves the decimal point
/// instead (`0.00001`, `10000000000000000.0`). Non-finite values keep their description.
package func fixedNotation(_ value: Double) -> String {
    let text = value.description
    guard let exponentIndex = text.firstIndex(where: { $0 == "e" || $0 == "E" }) else { return text }
    guard let exponent = Int(text[text.index(after: exponentIndex)...]) else { return text }

    var mantissa = text[..<exponentIndex]
    let isNegative = mantissa.hasPrefix("-")
    if isNegative {
        mantissa = mantissa.dropFirst()
    }
    let parts = mantissa.split(separator: ".", omittingEmptySubsequences: false)
    let integerDigits = String(parts.first ?? "")
    let fractionDigits = parts.count > 1 ? String(parts[1]) : ""
    let digits = integerDigits + fractionDigits
    let pointPosition = integerDigits.count + exponent

    var result: String
    if pointPosition <= 0 {
        result = "0." + String(repeating: "0", count: -pointPosition) + digits
    } else if pointPosition >= digits.count {
        result = digits + String(repeating: "0", count: pointPosition - digits.count) + ".0"
    } else {
        let index = digits.index(digits.startIndex, offsetBy: pointPosition)
        result = String(digits[..<index]) + "." + String(digits[index...])
    }
    while result.hasSuffix("0") && !result.hasSuffix(".0") {
        result.removeLast()
    }
    return isNegative ? "-" + result : result
}

/// Quotes `argument` for a POSIX shell when it holds anything but plain word characters.
///
/// Use it for tools that join their arguments into one shell command line on the far side, such as
/// `adb shell`, so a value with spaces or metacharacters stays one word there.
package func quoteShellArgument(_ argument: String) -> String {
    if !argument.isEmpty && argument.unicodeScalars.allSatisfy(unquotedShellCharacters.contains) {
        return argument
    }
    let escaped = argument.replacingOccurrences(of: "'", with: "'\\''")
    return "'\(escaped)'"
}

private let unquotedShellCharacters = CharacterSet(
    charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_@%+=:,./-"
)
