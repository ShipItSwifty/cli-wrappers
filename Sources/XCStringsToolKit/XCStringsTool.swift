import Foundation
import SwiftyShell
internal import WrapperSupport
import XcrunKit

/// A typed wrapper for `xcstringstool`, which reads, compiles, syncs, and extracts string catalogs
/// (`.xcstrings` files).
///
/// `xcstringstool` has no global options, so selecting an operation replaces everything but the
/// launcher and the shared configuration. List parameters (`languages`, `stringsdata`) repeat
/// their flag once per value.
///
/// `xcstringstool` reads a separate value that starts with `-` as another flag, so every option
/// with a value renders as one `--name=value` argument, and the files an operation acts on follow
/// a `--` after every option and the ``trailingArguments(_:)``. A file or directory whose name starts
/// with a dash is still read as a file.
///
/// ```swift
/// let output = try await XCStringsTool(context: shell)
///     .compile("Localizable.xcstrings", outputDirectory: "build/strings", dryRun: true)
///     .run()
/// let paths = XCStringsTool.compileOutputPaths(output.stdout)
/// ```
public struct XCStringsTool: RunnableCommandFamily {
    private var spec: CommandSpec

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates an `xcstringstool` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - launcher: How `xcstringstool` is started; by default `xcrun xcstringstool`.
    ///     `.direct(path:)` runs the executable that `xcrun --find xcstringstool` reports.
    public init(context: ShellContext = ShellContext(), launcher: XcrunLauncher = .xcrun()) {
        self.spec = CommandSpec(executable: launcher.executable, prefix: launcher.prefix(tool: "xcstringstool"), context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `xcstringstool` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `xcstringstool` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Operations

    /// `xcstringstool print -- <path>`: prints every string key in a string catalog.
    ///
    /// - Parameter path: The `.xcstrings` file to read.
    public func printKeys(_ path: String) -> Self {
        operation(["print"], files: [path])
    }

    /// `xcstringstool compile --output-directory=<dir> [--format=<format>] [--language=<language>]…
    /// [--serialization-format=<format>] [--dry-run] -- <path>`: produces the `.strings` and
    /// `.stringsdict` build products of a string catalog.
    ///
    /// - Parameters:
    ///   - path: The `.xcstrings` file to compile.
    ///   - outputDirectory: The directory to place output files in.
    ///   - format: What to produce overall; `nil` leaves xcstringstool's default,
    ///     ``XCStringsCompileFormat/stringsAndStringsdict``.
    ///   - languages: Compile only these languages, one `--language` per value; empty compiles all.
    ///   - serializationFormat: The representation of files that have more than one; `nil` leaves
    ///     xcstringstool's default, ``XCStringsSerializationFormat/text``.
    ///   - dryRun: Print the newline-separated paths a compilation would produce and compile
    ///     nothing (`--dry-run`); ``compileOutputPaths(_:)`` reads that output.
    public func compile(
        _ path: String,
        outputDirectory: String,
        format: XCStringsCompileFormat? = nil,
        languages: [String] = [],
        serializationFormat: XCStringsSerializationFormat? = nil,
        dryRun: Bool = false
    ) -> Self {
        var values = ArgumentList(["compile"])
        values.equalsOption("--output-directory", outputDirectory)
        values.equalsOption("--format", format?.rawValue)
        for language in languages {
            values.equalsOption("--language", language)
        }
        values.equalsOption("--serialization-format", serializationFormat?.rawValue)
        values.flag("--dry-run", dryRun)
        return operation(values.arguments, files: [path])
    }

    /// **Mutating**: `xcstringstool sync --stringsdata=<file>… [--skip-marking-strings-stale] --
    /// <catalog>…`: updates string catalogs in place from the strings the `.stringsdata` files list.
    ///
    /// xcstringstool requires at least one catalog and one `.stringsdata` file, and reports a
    /// missing argument when either list is empty.
    ///
    /// - Parameters:
    ///   - catalogs: The `.xcstrings` files to merge into.
    ///   - stringsdata: The `.stringsdata` files that list the strings used in source, one
    ///     `--stringsdata` per value.
    ///   - skipMarkingStringsStale: Keep strings the `.stringsdata` files no longer mention instead
    ///     of marking them stale or removing them (`--skip-marking-strings-stale`).
    public func sync(_ catalogs: [String], stringsdata: [String], skipMarkingStringsStale: Bool = false) -> Self {
        var values = ArgumentList(["sync"])
        for file in stringsdata {
            values.equalsOption("--stringsdata", file)
        }
        values.flag("--skip-marking-strings-stale", skipMarkingStringsStale)
        return operation(values.arguments, files: catalogs)
    }

    /// `xcstringstool extract <options> --output-directory=<dir> -- <source-file>…`: extracts
    /// localizable strings from source files with lightweight parsing, without the compiler.
    ///
    /// Writes into `outputDirectory`; with ``XCStringsExtractOption/outputFormat(_:)`` set to
    /// `xcstrings` or `strings` and without ``XCStringsExtractOption/append``, existing files of the
    /// same name there are overwritten.
    ///
    /// - Parameters:
    ///   - sourceFiles: The source files to extract from.
    ///   - outputDirectory: The directory to place the output files in.
    ///   - options: What to extract and how to write it, rendered in the given order.
    public func extract(_ sourceFiles: [String], outputDirectory: String, options: [XCStringsExtractOption] = []) -> Self {
        var values = ArgumentList(["extract"])
        for option in options {
            values.append(contentsOf: option.arguments)
        }
        values.equalsOption("--output-directory", outputDirectory)
        return operation(values.arguments, files: sourceFiles)
    }

    /// `xcstringstool generate-symbols --output-directory=<dir> --language=<language>… -- <path>`:
    /// generates code symbols for the manually defined strings of a catalog. A catalog without such
    /// strings produces an empty file.
    ///
    /// - Parameters:
    ///   - path: The `.xcstrings` file to generate symbols for.
    ///   - outputDirectory: The directory to place output files in.
    ///   - languages: The languages to generate symbols in, one `--language` per value.
    ///     xcstringstool requires at least one and reports a missing argument for an empty list.
    public func generateSymbols(_ path: String, outputDirectory: String, languages: [XCStringsSymbolLanguage]) -> Self {
        var values = ArgumentList(["generate-symbols"])
        values.equalsOption("--output-directory", outputDirectory)
        for language in languages {
            values.equalsOption("--language", language.rawValue)
        }
        return operation(values.arguments, files: [path])
    }

    /// `xcstringstool installloc --output-directory=<dir> [--no-binary] [--no-xcstrings-sources]
    /// [--languages=<language>]… -- <input-directory>`: copies the string catalogs and the contents
    /// of `.lproj` directories from one directory to another, compiling them on the way.
    ///
    /// - Parameters:
    ///   - inputDirectory: The source directory.
    ///   - outputDirectory: The root destination directory.
    ///   - binary: `false` passes `--no-binary`, leaving `.strings` and `.stringsdict` files as they
    ///     are instead of converting them to binary property lists (xcstringstool's default).
    ///   - xcstringsSources: `false` passes `--no-xcstrings-sources`, which skips building
    ///     development-language strings in the `new` state. Pass `false` when combining with
    ///     ``sync(_:stringsdata:skipMarkingStringsStale:)``.
    ///   - languages: Install only these languages, one `--languages` per value; empty installs all.
    public func installLoc(
        _ inputDirectory: String,
        outputDirectory: String,
        binary: Bool = true,
        xcstringsSources: Bool = true,
        languages: [String] = []
    ) -> Self {
        var values = ArgumentList(["installloc"])
        values.equalsOption("--output-directory", outputDirectory)
        values.flag("--no-binary", !binary)
        values.flag("--no-xcstrings-sources", !xcstringsSources)
        for language in languages {
            values.equalsOption("--languages", language)
        }
        return operation(values.arguments, files: [inputDirectory])
    }

    // MARK: - Decoders

    /// The output paths `compile --dry-run` prints, one per line, in order. Blank lines are dropped;
    /// each path is kept exactly as printed.
    ///
    /// - Parameter output: The standard output of
    ///   ``compile(_:outputDirectory:format:languages:serializationFormat:dryRun:)`` with `dryRun`.
    public static func compileOutputPaths(_ output: String) -> [String] {
        output
            .split(whereSeparator: \.isNewline)
            .map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    // MARK: - Escape hatches

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation
    /// and are passed as given, with no `--` added.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments, files: [])
    }

    /// Sets raw arguments placed after the selected operation's own options, replacing earlier
    /// ones, for a flag this wrapper does not model. Selecting another operation drops them.
    ///
    /// For a modelled operation they go before the `--` that precedes its files, so they are read
    /// as options. Pass a value that may start with a dash in the same argument, as `--name=value`.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `xcstringstool` command. Pure: launches nothing.
    public func command() -> Command {
        spec.command()
    }

    private func operation(_ values: [String], files: [String]) -> Self {
        modified(self) {
            $0.spec.select(values)
            $0.spec.passthroughArguments = files
        }
    }
}
