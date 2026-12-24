/// A typed `jest` option and its raw arguments.
///
/// Jest usually runs through a `package.json` script, so pass the arguments to
/// ``PackageManagerCLI/runScript(_:arguments:)``, or to ``NpxCLI/custom(_:)`` after `jest`.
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
    /// every file. An empty list renders nothing, so Jest runs every test.
    public static func runTestsByPath(_ paths: [String]) -> Self {
        Self(arguments: paths.isEmpty ? [] : ["--runTestsByPath"] + paths)
    }
}
