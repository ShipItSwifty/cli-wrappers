/// A typed `jest` option and its raw arguments.
///
/// Pass the arguments to ``NpxCLI/custom(_:)`` after `jest`, or to a `package.json` script that runs
/// Jest. npm reads options after a script's name as its own unless `--` comes first; Yarn, pnpm, and
/// Bun forward them, and Jest reads every option after a forwarded `--` as a test path.
public struct JestOption: Sendable, Equatable, Hashable {
    /// The arguments this option renders.
    public let arguments: [String]

    /// Creates an option the factories below do not model.
    ///
    /// Jest reads a separate value that starts with a dash as another option; write such an option as
    /// `JestOption("--name=-value")`.
    public init(_ flag: String, _ values: String...) {
        self.arguments = [flag] + values
    }

    private init(arguments: [String]) {
        self.arguments = arguments
    }

    /// `--json`: print the results as JSON on stdout and everything else on stderr.
    public static let json = Self("--json")

    /// `--outputFile=<path>`: write the results to a file. Only applies together with ``json``.
    public static func outputFile(_ path: String) -> Self { Self("--outputFile=\(path)") }

    /// `--testNamePattern=<regex>`: run only the tests whose full name matches a regular expression.
    public static func testNamePattern(_ pattern: String) -> Self { Self("--testNamePattern=\(pattern)") }

    /// `--runTestsByPath <path>…`: run exactly these test files instead of matching patterns against
    /// every file. An empty list renders nothing, so Jest runs every test. A path that
    /// starts with a dash is rendered as `./-name`, because Jest would read it as an option.
    public static func runTestsByPath(_ paths: [String]) -> Self {
        Self(arguments: paths.isEmpty ? [] : ["--runTestsByPath"] + paths.map { $0.hasPrefix("-") ? "./\($0)" : $0 })
    }
}
