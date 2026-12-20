#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// `RunAllTests`: runs every test of the active scheme or test plan.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct RunAllTests: XcodeMCPToolCall, Hashable {
        /// `RunAllTests`.
        public static let name: XcodeMCPToolName = .runAllTests

        /// The workspace.
        public var scope: XcodeMCPScope

        /// Creates a `RunAllTests` call.
        public init(scope: XcodeMCPScope) {
            self.scope = scope
        }

        /// Encodes the scope key.
        public func encode(to encoder: any Encoder) throws {
            try scope.encode(to: encoder)
        }

        /// The structured result of `RunAllTests`.
        public typealias Output = XcodeMCPTools.TestRunOutput
    }

    /// `RunSomeTests`: runs the given tests.
    ///
    /// Xcode with UI and headless. **Mutating**. **Unverified schema** (Xcode 27.3 capture, see
    /// ``XcodeMCPTools``).
    public struct RunSomeTests: XcodeMCPToolCall, Hashable {
        /// `RunSomeTests`.
        public static let name: XcodeMCPToolName = .runSomeTests

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `tests`: the tests to run.
        public var tests: [TestSpecifier]

        /// Creates a `RunSomeTests` call.
        public init(scope: XcodeMCPScope, tests: [TestSpecifier]) {
            self.scope = scope
            self.tests = tests
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case tests
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(tests, forKey: .tests)
        }

        /// A test to run: its target and identifier, as ``GetTestList`` reports them.
        public struct TestSpecifier: Sendable, Hashable, Encodable {
            /// `targetName`.
            public var targetName: String
            /// `testIdentifier`.
            public var testIdentifier: String

            /// Creates a value; `nil` fields are omitted.
            public init(targetName: String, testIdentifier: String) {
                self.targetName = targetName
                self.testIdentifier = testIdentifier
            }
        }

        /// The structured result of `RunSomeTests`.
        public typealias Output = XcodeMCPTools.TestRunOutput
    }

    /// `GetTestList`: lists the tests of the active scheme or test plan.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetTestList: XcodeMCPToolCall, Hashable {
        /// `GetTestList`.
        public static let name: XcodeMCPToolName = .getTestList

        /// The workspace.
        public var scope: XcodeMCPScope

        /// Creates a `GetTestList` call.
        public init(scope: XcodeMCPScope) {
            self.scope = scope
        }

        /// Encodes the scope key.
        public func encode(to encoder: any Encoder) throws {
            try scope.encode(to: encoder)
        }

        /// The structured result of `GetTestList`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `activeTestPlanName`.
            public var activeTestPlanName: String?
            /// `counts`.
            public var counts: Counts
            /// `fullTestListPath`: a file with the full list.
            public var fullTestListPath: String
            /// `schemeName`.
            public var schemeName: String
            /// `summary`.
            public var summary: String
            /// `tests`.
            public var tests: [Test]
            /// `totalTests`.
            public var totalTests: Int
            /// `truncated`: whether `tests` is a prefix of the full list.
            public var truncated: Bool

            /// `counts`.
            public struct Counts: Sendable, Hashable, Decodable {
                /// `disabled`.
                public var disabled: Int
                /// `enabled`.
                public var enabled: Int
                /// `total`.
                public var total: Int
            }

            /// An item of `tests`.
            public struct Test: Sendable, Hashable, Decodable {
                /// `displayName`.
                public var displayName: String
                /// `filePath`.
                public var filePath: String?
                /// `identifier`.
                public var identifier: String
                /// `isEnabled`.
                public var isEnabled: Bool
                /// `lineNumber`.
                public var lineNumber: Int?
                /// `tags`.
                public var tags: [String]?
                /// `targetName`.
                public var targetName: String
            }
        }
    }

    /// `XcodeListTestPlans`: lists the test plans of the active scheme.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeListTestPlans: XcodeMCPToolCall, Hashable {
        /// `XcodeListTestPlans`.
        public static let name: XcodeMCPToolName = .xcodeListTestPlans

        /// The workspace.
        public var scope: XcodeMCPScope

        /// Creates an `XcodeListTestPlans` call.
        public init(scope: XcodeMCPScope) {
            self.scope = scope
        }

        /// Encodes the scope key.
        public func encode(to encoder: any Encoder) throws {
            try scope.encode(to: encoder)
        }

        /// The structured result of `XcodeListTestPlans`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `activeTestPlanName`.
            public var activeTestPlanName: String?
            /// `fullTestPlanListPath`: a file with the full list.
            public var fullTestPlanListPath: String
            /// `message`.
            public var message: String
            /// `schemeName`.
            public var schemeName: String
            /// `testPlans`.
            public var testPlans: [TestPlan]
            /// `totalTestPlans`.
            public var totalTestPlans: Int
            /// `truncated`: whether `testPlans` is a prefix of the full list.
            public var truncated: Bool
            /// `usesTestPlans`.
            public var usesTestPlans: Bool

            /// An item of `testPlans`.
            public struct TestPlan: Sendable, Hashable, Decodable {
                /// `isActive`.
                public var isActive: Bool
                /// `name`.
                public var name: String
                /// `path`.
                public var path: String?
            }
        }
    }

    /// `XcodeSwitchTestPlan`: makes a test plan of the active scheme active.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct XcodeSwitchTestPlan: XcodeMCPToolCall, Hashable {
        /// `XcodeSwitchTestPlan`.
        public static let name: XcodeMCPToolName = .xcodeSwitchTestPlan

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `testPlanName`: from ``XcodeListTestPlans/Output/TestPlan/name``.
        public var testPlanName: String

        /// Creates an `XcodeSwitchTestPlan` call.
        public init(scope: XcodeMCPScope, testPlanName: String) {
            self.scope = scope
            self.testPlanName = testPlanName
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case testPlanName
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encode(testPlanName, forKey: .testPlanName)
        }

        /// The structured result of `XcodeSwitchTestPlan`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `activeTestPlanName`.
            public var activeTestPlanName: String
            /// `activeTestPlanPath`.
            public var activeTestPlanPath: String?
            /// `message`.
            public var message: String
            /// `schemeName`.
            public var schemeName: String
        }
    }

    /// `GetCodeCoverage`: reports code coverage from the latest test run.
    ///
    /// Xcode with UI and headless. **Unverified schema** (Xcode 27.3 capture, see ``XcodeMCPTools``).
    public struct GetCodeCoverage: XcodeMCPToolCall, Hashable {
        /// `GetCodeCoverage`.
        public static let name: XcodeMCPToolName = .getCodeCoverage

        /// The workspace.
        public var scope: XcodeMCPScope
        /// `files`: limits the report to these files.
        public var files: [String]?
        /// `symbols`: limits the report to these symbols.
        public var symbols: [String]?
        /// `target`: limits the report to one target.
        public var target: String?

        /// Creates a `GetCodeCoverage` call; `nil` fields are omitted.
        public init(scope: XcodeMCPScope, files: [String]? = nil, symbols: [String]? = nil, target: String? = nil) {
            self.scope = scope
            self.files = files
            self.symbols = symbols
            self.target = target
        }

        private enum CodingKeys: String, CodingKey {
            case tabIdentifier
            case workspaceIdentifier
            case files
            case symbols
            case target
        }

        /// Encodes the scope key and the non-`nil` fields.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try scope.encode(to: &container, tab: .tabIdentifier, workspace: .workspaceIdentifier)
            try container.encodeIfPresent(files, forKey: .files)
            try container.encodeIfPresent(symbols, forKey: .symbols)
            try container.encodeIfPresent(target, forKey: .target)
        }

        /// The structured result of `GetCodeCoverage`.
        public struct Output: Sendable, Hashable, Decodable {
            /// `fullReportPath`: a file with the full report.
            public var fullReportPath: String
            /// `notFound`: requested files or symbols with no coverage data.
            public var notFound: [String]
            /// `overallCoverage`.
            public var overallCoverage: Double
            /// `resultBundlePath`.
            public var resultBundlePath: String
            /// `summary`.
            public var summary: String
            /// `totalFiles`.
            public var totalFiles: Int
        }
    }
}
