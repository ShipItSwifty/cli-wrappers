import Foundation
import Testing

/// Keeps the documentation's Swift samples compiling.
///
/// Every `swift` code block in `README.md`, in a DocC catalog under `Sources/<Module>/<Module>.docc/`,
/// or in a `///` doc comment under `Sources/` must also appear, line for line, in one of the snippet
/// files next to this one. Those files build with the rest of the test target (with warnings as errors
/// in CI), so a sample that stops compiling, calls a deprecated API, or drops a result fails the build.
///
/// Indentation and blank lines are ignored when comparing. A sample's `import` lines are matched
/// separately: the snippet file that holds such a sample must import exactly those modules, so a
/// missing import fails the build too. A block that cannot compile in a test target, such as a
/// `Package.swift` excerpt, is skipped when the line before its fence is an HTML comment containing
/// `not compiled`.
@Suite("Documentation snippets")
struct DocumentationSnippetTests {
    private static let snippetDirectory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    private static let repositoryRoot = snippetDirectory.deletingLastPathComponent().deletingLastPathComponent()

    @Test("Every Swift sample in the README, the DocC catalogs, and doc comments is compiled")
    func everySampleIsCompiled() throws {
        let snippetFiles = try Self.snippetFiles()
        let samples = try Self.documentationSamples()
        #expect(!samples.isEmpty)
        for sample in samples where !snippetFiles.contains(where: { $0.compiles(sample) }) {
            Issue.record(
                """
                \(sample.location): this Swift sample is not compiled. Copy it, line for line, into a snippet \
                file in Tests/DocumentationSnippetTests that has exactly the sample's imports.
                """
            )
        }
    }

    @Test("Every wrapper module has a DocC catalog and a README row")
    func everyWrapperIsDocumented() throws {
        let readme = try String(contentsOf: Self.repositoryRoot.appendingPathComponent("README.md"), encoding: .utf8)
        let wrappers = try Self.wrapperModules()
        #expect(!wrappers.isEmpty)
        for module in wrappers {
            let catalog = Self.repositoryRoot.appendingPathComponent("Sources/\(module)/\(module).docc/\(module).md")
            #expect(FileManager.default.fileExists(atPath: catalog.path), "\(module) has no DocC catalog at \(catalog.path)")
            #expect(readme.contains("`\(module)`"), "README.md does not list \(module)")
        }
    }

    // MARK: - Samples

    /// Swift code, split into its `import` lines and the rest, each trimmed and without blank lines.
    private struct Code {
        var imports: Set<String> = []
        var lines: [String] = []

        init(_ lines: [String]) {
            for line in lines.map({ $0.trimmingCharacters(in: .whitespaces) }) where !line.isEmpty {
                if line.hasPrefix("import ") {
                    imports.insert(line)
                } else {
                    self.lines.append(line)
                }
            }
        }

        /// Whether this snippet file holds `sample`: its imports, when it lists any, and its other
        /// lines as one contiguous run.
        func compiles(_ sample: Sample) -> Bool {
            if !sample.code.imports.isEmpty && sample.code.imports != imports {
                return false
            }
            let needle = sample.code.lines
            guard !needle.isEmpty else { return true }
            guard needle.count <= lines.count else { return false }
            for start in 0...(lines.count - needle.count) where lines[start] == needle[0] {
                if Array(lines[start..<(start + needle.count)]) == needle {
                    return true
                }
            }
            return false
        }
    }

    private struct Sample {
        let location: String
        let code: Code
    }

    private static func snippetFiles() throws -> [Code] {
        try files(under: snippetDirectory)
            .filter { $0.pathExtension == "swift" && $0.lastPathComponent != "DocumentationSnippetTests.swift" }
            .map { Code(try String(contentsOf: $0, encoding: .utf8).components(separatedBy: "\n")) }
    }

    private static func documentationSamples() throws -> [Sample] {
        var samples = try markdownSamples(in: repositoryRoot.appendingPathComponent("README.md"), name: "README.md")
        for file in try files(under: repositoryRoot.appendingPathComponent("Sources")) {
            let path = file.path
            let name = path.hasPrefix(repositoryRoot.path + "/") ? String(path.dropFirst(repositoryRoot.path.count + 1)) : path
            if file.pathExtension == "md" && name.contains(".docc/") {
                samples += try markdownSamples(in: file, name: name)
            } else if file.pathExtension == "swift" {
                samples += try docCommentSamples(in: file, name: name)
            }
        }
        return samples
    }

    private static func markdownSamples(in file: URL, name: String) throws -> [Sample] {
        let lines = try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n")
        return fencedBlocks(lines.map { $0.trimmingCharacters(in: .whitespaces) }, name: name)
    }

    private static func docCommentSamples(in file: URL, name: String) throws -> [Sample] {
        let lines = try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n")
        let docLines = lines.map { line -> String in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("///") else { return "" }
            return String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
        }
        return fencedBlocks(docLines, name: name)
    }

    /// Returns the `swift` code blocks of already trimmed lines, minus those marked `not compiled`.
    private static func fencedBlocks(_ lines: [String], name: String) -> [Sample] {
        var samples: [Sample] = []
        var index = 0
        while index < lines.count {
            guard lines[index] == "```swift" else {
                index += 1
                continue
            }
            let fence = index
            var body: [String] = []
            index += 1
            while index < lines.count && lines[index] != "```" {
                body.append(lines[index])
                index += 1
            }
            let previous = lines[..<fence].last { !$0.isEmpty } ?? ""
            let skipped = previous.hasPrefix("<!--") && previous.contains("not compiled")
            let code = Code(body)
            if !skipped && !(code.lines.isEmpty && code.imports.isEmpty) {
                samples.append(Sample(location: "\(name):\(fence + 1)", code: code))
            }
            index += 1
        }
        return samples
    }

    // MARK: - Package layout

    /// The wrapper modules named in the `wrappers` list of `Package.swift`, one `("<Name>", [...])` per line.
    private static func wrapperModules() throws -> [String] {
        let manifest = try String(contentsOf: repositoryRoot.appendingPathComponent("Package.swift"), encoding: .utf8)
        return manifest.components(separatedBy: "\n").compactMap { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("(\"") else { return nil }
            let name = trimmed.dropFirst(2).prefix { $0 != "\"" }
            return name.isEmpty ? nil : String(name)
        }
    }

    private static func files(under directory: URL) throws -> [URL] {
        guard let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil) else {
            return []
        }
        return enumerator.compactMap { $0 as? URL }.sorted { $0.path < $1.path }
    }
}
