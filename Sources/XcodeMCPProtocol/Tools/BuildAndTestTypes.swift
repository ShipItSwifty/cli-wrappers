#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

extension XcodeMCPTools {
    /// The outcome of a build, as ``BuildProject`` and ``GetBuildLog`` report it; an open set.
    ///
    /// The members are the values Xcode 27.3's binary declares; unverified against a live result.
    public struct BuildResult: Sendable, Hashable, Decodable {
        /// The value as sent.
        public let rawValue: String

        /// Creates a value the members below do not model.
        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }

        /// Decodes the value from a JSON string.
        public init(from decoder: any Decoder) throws {
            self.rawValue = try decoder.singleValueContainer().decode(String.self)
        }

        /// `success`.
        public static let success = Self("success")
        /// `failed`.
        public static let failed = Self("failed")
        /// `cancelled`.
        public static let cancelled = Self("cancelled")
    }

    /// The outcome of ``RunProject``; an open set.
    ///
    /// The members are the values Xcode 27.3's binary declares; unverified against a live result.
    public struct RunResult: Sendable, Hashable, Decodable {
        /// The value as sent.
        public let rawValue: String

        /// Creates a value the members below do not model.
        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }

        /// Decodes the value from a JSON string.
        public init(from decoder: any Decoder) throws {
            self.rawValue = try decoder.singleValueContainer().decode(String.self)
        }

        /// `launched`.
        public static let launched = Self("launched")
        /// `buildFailed`.
        public static let buildFailed = Self("buildFailed")
        /// `launchFailed`.
        public static let launchFailed = Self("launchFailed")
        /// `cancelled`.
        public static let cancelled = Self("cancelled")
    }

    /// The severity of a build or navigator issue; an open set.
    ///
    /// The members are the values Xcode 27.3's binary declares; unverified against a live result.
    public struct IssueSeverity: Sendable, Hashable, Decodable {
        /// The value as sent.
        public let rawValue: String

        /// Creates a value the members below do not model.
        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }

        /// Decodes the value from a JSON string.
        public init(from decoder: any Decoder) throws {
            self.rawValue = try decoder.singleValueContainer().decode(String.self)
        }

        /// `remark`.
        public static let remark = Self("remark")
        /// `warning`.
        public static let warning = Self("warning")
        /// `error`.
        public static let error = Self("error")
    }

    /// The state of one test result; an open set with no known members.
    public struct TestState: Sendable, Hashable, Decodable {
        /// The value as sent.
        public let rawValue: String

        /// Creates a value.
        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }

        /// Decodes the value from a JSON string.
        public init(from decoder: any Decoder) throws {
            self.rawValue = try decoder.singleValueContainer().decode(String.self)
        }
    }

    /// A build error that ``BuildProject`` and ``RunProject`` report.
    public struct BuildError: Sendable, Hashable, Decodable {
        /// `classification`.
        public var classification: String
        /// `filePath`.
        public var filePath: String?
        /// `lineNumber`.
        public var lineNumber: Int?
        /// `message`.
        public var message: String
    }

    /// The structured result of ``RunAllTests`` and ``RunSomeTests``.
    public struct TestRunOutput: Sendable, Hashable, Decodable {
        /// `activeTestPlanName`.
        public var activeTestPlanName: String?
        /// `counts`: results per outcome.
        public var counts: Counts
        /// `fullConsoleLogsPath`: a file with the tests' console output.
        public var fullConsoleLogsPath: String?
        /// `fullSummaryPath`: a file with the full summary.
        public var fullSummaryPath: String
        /// `message`.
        public var message: String?
        /// `results`.
        public var results: [TestResult]
        /// `schemeName`.
        public var schemeName: String
        /// `summary`: a human-readable summary.
        public var summary: String
        /// `totalResults`.
        public var totalResults: Int
        /// `truncated`: whether `results` is a prefix of all results.
        public var truncated: Bool
        /// `xcresultBundlePath`: the result bundle, for `xcresulttool`.
        public var xcresultBundlePath: String?

        /// `counts`.
        public struct Counts: Sendable, Hashable, Decodable {
            /// `expectedFailures`.
            public var expectedFailures: Int
            /// `failed`.
            public var failed: Int
            /// `notRun`.
            public var notRun: Int
            /// `passed`.
            public var passed: Int
            /// `skipped`.
            public var skipped: Int
            /// `total`.
            public var total: Int
        }

        /// An item of `results`.
        public struct TestResult: Sendable, Hashable, Decodable {
            /// `displayName`.
            public var displayName: String
            /// `errorMessages`.
            public var errorMessages: [String]
            /// `identifier`.
            public var identifier: String
            /// `state`.
            public var state: TestState
            /// `targetName`.
            public var targetName: String
        }
    }
}
