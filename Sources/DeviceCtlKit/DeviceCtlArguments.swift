internal import WrapperSupport

// devicectl reads an option value that starts with a dash (`--name -Lab`, `--latitude -33.8`) as
// the next option and fails with "Missing value", so every option value is attached to its option
// as one `--name=value` argument.
extension ArgumentList {
    /// Appends `name=value` when `value` is present.
    mutating func attach(_ name: String, _ value: String?) {
        equalsOption(name, value)
    }

    /// Appends `name=value` when `value` is present.
    mutating func attach(_ name: String, _ value: Int?) {
        equalsOption(name, value)
    }

    /// Appends `name=value` in fixed notation when `value` is present.
    mutating func attach(_ name: String, _ value: Double?) {
        equalsOption(name, value.map(fixedNotation))
    }

    /// Appends `name=on` or `name=off`; `nil` appends nothing.
    mutating func attachOnOff(_ name: String, _ value: Bool?) {
        equalsOption(name, value.map { $0 ? "on" : "off" })
    }

    /// Appends `name=true` or `name=false`; `nil` appends nothing.
    mutating func attachTrueFalse(_ name: String, _ value: Bool?) {
        equalsOption(name, value.map { $0 ? "true" : "false" })
    }

    /// Appends `name=value` once per value, for options that repeat.
    mutating func attachEach(_ name: String, _ values: [String]) {
        for value in values {
            equalsOption(name, value)
        }
    }
}
