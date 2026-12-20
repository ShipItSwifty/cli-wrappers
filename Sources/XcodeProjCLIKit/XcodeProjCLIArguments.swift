internal import WrapperSupport

// `xcodeproj` reads an option value that starts with a dash (`--target -Lab`, `--project
// -Example.xcodeproj`) as the next option and fails, so every option value is attached to its option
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

    /// Appends `name=value` once per value, for options that repeat.
    mutating func attachEach(_ name: String, _ values: [String]) {
        for value in values {
            equalsOption(name, value)
        }
    }
}
