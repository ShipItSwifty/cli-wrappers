import Foundation
import SwiftyShell
internal import WrapperSupport

/// A format accepted by `plutil -convert`.
public enum PlutilConversionFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// XML property list format, version 1.
    case xml = "xml1"
    /// Binary property list format, version 1.
    case binary = "binary1"
    /// JSON format.
    case json
    /// Swift literal syntax.
    case swift
    /// Objective-C literal syntax.
    case objectiveC = "objc"
}

/// A format accepted by `plutil -extract`.
public enum PlutilExtractionFormat: String, Sendable, Equatable, Hashable, CaseIterable {
    /// XML property list format, version 1.
    case xml = "xml1"
    /// Binary property list format, version 1.
    case binary = "binary1"
    /// JSON format.
    case json
}

/// A property list type that `plutil` can verify while extracting a value.
public enum PlutilValueType: String, Sendable, Equatable, Hashable, CaseIterable {
    /// A Boolean value.
    case bool
    /// A signed 64-bit integer.
    case integer
    /// A 64-bit floating-point value.
    case float
    /// A UTF-8 string.
    case string
    /// A property list date.
    case date
    /// Binary data.
    case data
    /// A dictionary.
    case dictionary
    /// An array.
    case array
}

/// A typed value accepted by `plutil -insert` and `plutil -replace`.
public enum PlutilValue: Sendable, Equatable, Hashable {
    /// A Boolean value.
    case bool(Bool)
    /// A signed 64-bit integer.
    case integer(Int64)
    /// A 64-bit floating-point value.
    case float(Double)
    /// A UTF-8 string.
    case string(String)
    /// A date encoded in the XML property list date format.
    case date(Date)
    /// Binary data, encoded as Base64 when passed to `plutil`.
    case data(Data)
    /// An XML property list fragment for a compound value.
    case xml(String)
    /// A JSON fragment for a compound value.
    case json(String)
    /// An empty array (`-array`).
    case emptyArray
    /// An empty dictionary (`-dictionary`).
    case emptyDictionary

    /// The `-<type> [<value>]` arguments this value renders.
    public var arguments: [String] {
        switch self {
        case .bool(let value):
            ["-bool", value ? "YES" : "NO"]
        case .integer(let value):
            ["-integer", String(value)]
        case .float(let value):
            ["-float", fixedNotation(value)]
        case .string(let value):
            ["-string", value]
        case .date(let value):
            ["-date", value.formatted(.iso8601)]
        case .data(let value):
            ["-data", value.base64EncodedString()]
        case .xml(let value):
            ["-xml", value]
        case .json(let value):
            ["-json", value]
        case .emptyArray:
            ["-array"]
        case .emptyDictionary:
            ["-dictionary"]
        }
    }
}

/// Where `plutil` writes the result of a conversion, an extraction, or an edit.
public enum PlutilOutput: Sendable, Equatable, Hashable {
    /// **Mutating**: writes the result over the input file. Renders no `-o`, which is `plutil`'s
    /// default for every verb but `-extract … raw`.
    case replaceInput
    /// `-o <path>`: writes the result to a file and leaves the input unchanged.
    case file(String)
    /// `-o -`: writes the result to standard output and leaves the input unchanged.
    case standardOutput

    /// The `-o <path>` arguments this destination renders; none when the input is replaced.
    public var arguments: [String] {
        switch self {
        case .replaceInput:
            []
        case .file(let path):
            ["-o", path]
        case .standardOutput:
            ["-o", "-"]
        }
    }
}

/// A typed wrapper for macOS `plutil`: property list validation, conversion, extraction, and mutation.
///
/// Build one operation and execute it through SwiftyShell with ``run()``. Every modelled operation
/// ends `plutil`'s options with `--`, so a file name that starts with a dash is still a file name.
///
/// ```swift
/// let version = try await Plutil(context: shell).extractRaw("CFBundleShortVersionString", path: "Info.plist").run()
/// ```
public struct Plutil: RunnableCommandFamily {
    private var spec: CommandSpec
    private var operation: Operation?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `plutil` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "plutil") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `plutil` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `plutil` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// `plutil -lint -- <paths>`: checks property list files for syntax errors.
    ///
    /// - Parameter paths: The property lists to check. An empty list builds an argv `plutil` rejects.
    public func lint(_ paths: [String]) -> Self {
        select(.lint(paths))
    }

    /// `plutil -convert <format> [-o <output>] [-r] -- <path>`: converts a property list to another
    /// representation. **Mutating** with ``PlutilOutput/replaceInput``, the default.
    ///
    /// - Parameters:
    ///   - path: The property list to convert.
    ///   - format: The representation to write.
    ///   - output: Where the result goes; by default it replaces the input file.
    ///   - prettyPrinted: Write human-readable JSON (`-r`); only affects JSON output.
    public func convert(
        _ path: String,
        to format: PlutilConversionFormat,
        output: PlutilOutput = .replaceInput,
        prettyPrinted: Bool = false
    ) -> Self {
        select(.convert(path: path, format: format, output: output, prettyPrinted: prettyPrinted))
    }

    /// `plutil -extract <keyPath> <format> [-expect <type>] [-o <output>] -- <path>`: extracts a
    /// value as a standalone property list, optionally asserting its type.
    ///
    /// Like the edit verbs, `plutil -extract` overwrites its input with the result unless `-o` says
    /// otherwise, so `output` is required: pass ``PlutilOutput/standardOutput`` to read the value.
    /// **Mutating** with ``PlutilOutput/replaceInput``.
    ///
    /// - Parameters:
    ///   - keyPath: The key path of the value.
    ///   - format: The representation to write.
    ///   - expectedType: Fail unless the value has this type (`-expect`).
    ///   - path: The property list to read.
    ///   - output: Where the extracted property list goes.
    public func extract(
        _ keyPath: String,
        as format: PlutilExtractionFormat,
        expectedType: PlutilValueType? = nil,
        path: String,
        output: PlutilOutput
    ) -> Self {
        select(.extract(keyPath: keyPath, format: format, expectedType: expectedType, path: path, output: output))
    }

    /// `plutil -extract <keyPath> raw [-expect <type>] [-n] -- <path>`: prints the unencapsulated
    /// representation of a value to standard output.
    ///
    /// - Parameters:
    ///   - keyPath: The key path of the value.
    ///   - expectedType: Fail unless the value has this type (`-expect`).
    ///   - path: The property list to read.
    ///   - omitTrailingNewline: Do not print a terminating newline (`-n`).
    public func extractRaw(
        _ keyPath: String,
        expectedType: PlutilValueType? = nil,
        path: String,
        omitTrailingNewline: Bool = false
    ) -> Self {
        select(
            .extractRaw(
                keyPath: keyPath,
                expectedType: expectedType,
                path: path,
                omitTrailingNewline: omitTrailingNewline
            ))
    }

    /// `plutil -insert <keyPath> -<type> [<value>] [-append] [-o <output>] -- <path>`: inserts a typed
    /// value at a key path that does not already exist, or appends it to the array there.
    /// **Mutating** with ``PlutilOutput/replaceInput``, the default.
    ///
    /// - Parameters:
    ///   - value: The value to insert; ``PlutilValue/emptyArray`` and
    ///     ``PlutilValue/emptyDictionary`` insert an empty collection.
    ///   - keyPath: The key path to insert at. A numeric last component inserts into an array at
    ///     that index.
    ///   - path: The property list to edit.
    ///   - append: Append `value` to the array at `keyPath` instead (`-append`).
    ///   - output: Where the edited property list goes; by default it replaces the input file.
    public func insert(
        _ value: PlutilValue,
        at keyPath: String,
        path: String,
        append: Bool = false,
        output: PlutilOutput = .replaceInput
    ) -> Self {
        select(.insert(keyPath: keyPath, value: value, path: path, append: append, output: output))
    }

    /// `plutil -replace <keyPath> -<type> [<value>] [-o <output>] -- <path>`: replaces the value at
    /// a key path, or inserts it when the key path does not exist. **Mutating** with
    /// ``PlutilOutput/replaceInput``, the default.
    ///
    /// - Parameters:
    ///   - value: The new value; ``PlutilValue/emptyArray`` and ``PlutilValue/emptyDictionary``
    ///     store an empty collection.
    ///   - keyPath: The key path to replace.
    ///   - path: The property list to edit.
    ///   - output: Where the edited property list goes; by default it replaces the input file.
    public func replace(_ value: PlutilValue, at keyPath: String, path: String, output: PlutilOutput = .replaceInput) -> Self {
        select(.replace(keyPath: keyPath, value: value, path: path, output: output))
    }

    /// `plutil -remove <keyPath> [-o <output>] -- <path>`: removes the value at a key path.
    /// **Mutating** with ``PlutilOutput/replaceInput``, the default.
    ///
    /// - Parameters:
    ///   - keyPath: The key path to remove.
    ///   - path: The property list to edit.
    ///   - output: Where the edited property list goes; by default it replaces the input file.
    public func remove(_ keyPath: String, path: String, output: PlutilOutput = .replaceInput) -> Self {
        select(.remove(keyPath: keyPath, path: path, output: output))
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation
    /// and are passed as given, with no `--` added.
    public func custom(_ arguments: [String]) -> Self {
        select(.custom(arguments))
    }

    /// Sets raw arguments placed after the selected operation's own options, replacing earlier
    /// ones, for a flag this wrapper does not model. Selecting another operation drops them.
    ///
    /// For a modelled operation they go before the `--` that ends `plutil`'s options, so they are
    /// read as options (`-s`, `-e <extension>`) and never as file names.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `plutil` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { built in
            guard let operation else { return }
            var arguments = operation.options
            arguments += built.trailingArguments
            if let files = operation.files {
                arguments.append("--")
                arguments += files
            }
            built.arguments = arguments
            built.trailingArguments = []
        }.command()
    }

    private func select(_ value: Operation) -> Self {
        modified(self) {
            $0.spec.select([])
            $0.operation = value
        }
    }
}

extension Plutil {
    private enum Operation: Sendable {
        case lint([String])
        case convert(path: String, format: PlutilConversionFormat, output: PlutilOutput, prettyPrinted: Bool)
        case extract(keyPath: String, format: PlutilExtractionFormat, expectedType: PlutilValueType?, path: String, output: PlutilOutput)
        case extractRaw(keyPath: String, expectedType: PlutilValueType?, path: String, omitTrailingNewline: Bool)
        case insert(keyPath: String, value: PlutilValue, path: String, append: Bool, output: PlutilOutput)
        case replace(keyPath: String, value: PlutilValue, path: String, output: PlutilOutput)
        case remove(keyPath: String, path: String, output: PlutilOutput)
        case custom([String])

        /// The arguments that precede the `--` separator.
        var options: [String] {
            switch self {
            case .lint:
                return ["-lint"]
            case .convert(_, let format, let output, let prettyPrinted):
                var args = ArgumentList(["-convert", format.rawValue])
                args.append(contentsOf: output.arguments)
                args.flag("-r", prettyPrinted)
                return args.arguments
            case .extract(let keyPath, let format, let expectedType, _, let output):
                var args = ArgumentList(["-extract", keyPath, format.rawValue])
                args.option("-expect", expectedType?.rawValue)
                args.append(contentsOf: output.arguments)
                return args.arguments
            case .extractRaw(let keyPath, let expectedType, _, let omitTrailingNewline):
                var args = ArgumentList(["-extract", keyPath, "raw"])
                args.option("-expect", expectedType?.rawValue)
                args.flag("-n", omitTrailingNewline)
                return args.arguments
            case .insert(let keyPath, let value, _, let append, let output):
                var args = ArgumentList(["-insert", keyPath])
                args.append(contentsOf: value.arguments)
                args.flag("-append", append)
                args.append(contentsOf: output.arguments)
                return args.arguments
            case .replace(let keyPath, let value, _, let output):
                var args = ArgumentList(["-replace", keyPath])
                args.append(contentsOf: value.arguments)
                args.append(contentsOf: output.arguments)
                return args.arguments
            case .remove(let keyPath, _, let output):
                return ["-remove", keyPath] + output.arguments
            case .custom(let arguments):
                return arguments
            }
        }

        /// The file names that follow the `--` separator; `nil` when the operation adds no separator.
        var files: [String]? {
            switch self {
            case .lint(let paths):
                paths
            case .convert(let path, _, _, _), .extract(_, _, _, let path, _), .extractRaw(_, _, let path, _),
                .insert(_, _, let path, _, _), .replace(_, _, let path, _), .remove(_, let path, _):
                [path]
            case .custom:
                nil
            }
        }
    }
}
