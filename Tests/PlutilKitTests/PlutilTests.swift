import Foundation
import SwiftyShell
import Testing

@testable import PlutilKit

@Suite("Plutil")
struct PlutilTests {
    private static func plutil() -> Plutil {
        Plutil(context: ShellContext(environment: [:]), executablePath: "plutil")
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.lint(["Info.plist", "Settings.plist"]) }, ["-lint", "--", "Info.plist", "Settings.plist"]),
            ({ @Sendable in $0.lint(["Info.plist"]) }, ["-lint", "--", "Info.plist"]),
            ({ @Sendable in $0.convert("Info.plist", to: .binary) }, ["-convert", "binary1", "--", "Info.plist"]),
            (
                { @Sendable in $0.convert("Info.plist", to: .json, output: .standardOutput, prettyPrinted: true) },
                ["-convert", "json", "-o", "-", "-r", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.convert("Info.plist", to: .xml, output: .file("Out.plist")) },
                ["-convert", "xml1", "-o", "Out.plist", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.extract("Metadata", as: .json, path: "Info.plist", output: .standardOutput) },
                ["-extract", "Metadata", "json", "-o", "-", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.extract("Metadata", as: .xml, expectedType: .dictionary, path: "Info.plist", output: .file("Out.plist"))
                },
                ["-extract", "Metadata", "xml1", "-expect", "dictionary", "-o", "Out.plist", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.extract("Metadata", as: .binary, path: "Info.plist", output: .replaceInput) },
                ["-extract", "Metadata", "binary1", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.extractRaw("CFBundleVersion", path: "Info.plist") },
                ["-extract", "CFBundleVersion", "raw", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.extractRaw("CFBundleVersion", expectedType: .string, path: "Info.plist", omitTrailingNewline: true) },
                ["-extract", "CFBundleVersion", "raw", "-expect", "string", "-n", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.insert(.integer(42), at: "Build", path: "Info.plist") },
                ["-insert", "Build", "-integer", "42", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.insert(.string("beta"), at: "Tags", path: "Info.plist", append: true) },
                ["-insert", "Tags", "-string", "beta", "-append", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.insert(.emptyDictionary, at: "Metadata", path: "Info.plist") },
                ["-insert", "Metadata", "-dictionary", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.insert(.emptyArray, at: "Tags", path: "Info.plist", append: true, output: .standardOutput) },
                ["-insert", "Tags", "-array", "-append", "-o", "-", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.replace(.string("42"), at: "CFBundleVersion", path: "Info.plist") },
                ["-replace", "CFBundleVersion", "-string", "42", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.replace(.emptyArray, at: "Tags", path: "Info.plist", output: .file("Out.plist")) },
                ["-replace", "Tags", "-array", "-o", "Out.plist", "--", "Info.plist"]
            ),
            (
                { @Sendable in $0.remove("Obsolete", path: "Info.plist", output: .standardOutput) },
                ["-remove", "Obsolete", "-o", "-", "--", "Info.plist"]
            ),
            ({ @Sendable in $0.remove("Obsolete", path: "Info.plist") }, ["-remove", "Obsolete", "--", "Info.plist"]),
        ] as [(@Sendable (Plutil) -> Plutil, [String])]
    )
    func operations(build: @Sendable (Plutil) -> Plutil, expected: [String]) {
        #expect(build(Self.plutil()).command().arguments == expected)
    }

    @Test(
        "Typed values render their type flag and value",
        arguments: [
            (PlutilValue.bool(true), ["-bool", "YES"]),
            (.bool(false), ["-bool", "NO"]),
            (.integer(-7), ["-integer", "-7"]),
            (.float(1.5), ["-float", "1.5"]),
            (.float(0.00001), ["-float", "0.00001"]),
            (.string("two words"), ["-string", "two words"]),
            (.string("-dash"), ["-string", "-dash"]),
            (.date(Date(timeIntervalSince1970: 0)), ["-date", "1970-01-01T00:00:00Z"]),
            (.data(Data([0, 1, 2])), ["-data", "AAEC"]),
            (.xml("<array/>"), ["-xml", "<array/>"]),
            (.json("[1,2]"), ["-json", "[1,2]"]),
            (.emptyArray, ["-array"]),
            (.emptyDictionary, ["-dictionary"]),
        ] as [(PlutilValue, [String])]
    )
    func values(value: PlutilValue, expected: [String]) {
        #expect(value.arguments == expected)
        #expect(
            Self.plutil().replace(value, at: "Value", path: "Info.plist").command().arguments
                == ["-replace", "Value"] + expected + ["--", "Info.plist"])
    }

    @Test("Outputs render -o only when the result goes elsewhere")
    func outputs() {
        #expect(PlutilOutput.replaceInput.arguments.isEmpty)
        #expect(PlutilOutput.file("Out.plist").arguments == ["-o", "Out.plist"])
        #expect(PlutilOutput.file("-out.plist").arguments == ["-o", "-out.plist"])
        #expect(PlutilOutput.standardOutput.arguments == ["-o", "-"])
    }

    @Test("Raw values match the names plutil documents")
    func rawValues() {
        #expect(PlutilConversionFormat.allCases.map(\.rawValue) == ["xml1", "binary1", "json", "swift", "objc"])
        #expect(PlutilExtractionFormat.allCases.map(\.rawValue) == ["xml1", "binary1", "json"])
        #expect(
            PlutilValueType.allCases.map(\.rawValue) == ["bool", "integer", "float", "string", "date", "data", "dictionary", "array"])
    }

    @Test("Value types are equatable and hashable")
    func conformances() {
        #expect(PlutilValue.string("a") == .string("a"))
        #expect(PlutilValue.string("a") != .xml("a"))
        #expect(Set([PlutilValue.integer(1), .integer(1), .float(1)]).count == 2)
        #expect(Set([PlutilOutput.file("a"), .file("a"), .standardOutput]).count == 2)
    }

    @Test("An empty lint list still ends the options, so plutil reports the missing file")
    func emptyLint() {
        #expect(Self.plutil().lint([]).command().arguments == ["-lint", "--"])
    }

    @Test("File names with spaces or a leading dash stay file names")
    func awkwardPaths() {
        #expect(Self.plutil().lint(["-odd.plist", "My Info.plist"]).command().arguments == ["-lint", "--", "-odd.plist", "My Info.plist"])
        #expect(Self.plutil().remove("A Key", path: "-odd.plist").command().arguments == ["-remove", "A Key", "--", "-odd.plist"])
    }

    @Test("The executable path is honoured")
    func executablePath() {
        let command = Plutil(context: ShellContext(environment: [:]), executablePath: "/usr/bin/plutil").lint(["a.plist"]).command()
        #expect(command.executableName == "/usr/bin/plutil")
        #expect(Self.plutil().command().arguments.isEmpty)
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(Self.plutil().lint(["a.plist"]).remove("Key", path: "b.plist").command().arguments == ["-remove", "Key", "--", "b.plist"])
        #expect(
            Self.plutil().lint(["a.plist"]).trailingArguments(["-s"]).remove("Key", path: "b.plist").command().arguments == [
                "-remove", "Key", "--", "b.plist",
            ])
    }

    @Test("Custom passes its arguments as given, with no separator")
    func custom() {
        #expect(Self.plutil().custom(["-p", "Info.plist"]).command().arguments == ["-p", "Info.plist"])
        #expect(Self.plutil().lint(["a.plist"]).custom(["-type", "Key", "b.plist"]).command().arguments == ["-type", "Key", "b.plist"])
        #expect(Self.plutil().custom([]).command().arguments.isEmpty)
        #expect(Self.plutil().custom(["-p"]).trailingArguments(["Info.plist"]).command().arguments == ["-p", "Info.plist"])
    }

    @Test("Trailing arguments go before the separator and a second call replaces the first")
    func trailingArguments() {
        #expect(
            Self.plutil().convert("Info.plist", to: .json).trailingArguments(["-s"]).command().arguments == [
                "-convert", "json", "-s", "--", "Info.plist",
            ])
        #expect(
            Self.plutil().convert("Info.plist", to: .json).trailingArguments(["-s"]).trailingArguments(["-e", "json"]).command().arguments
                == ["-convert", "json", "-e", "json", "--", "Info.plist"])
        #expect(
            Self.plutil().convert("Info.plist", to: .json).trailingArguments([]).command().arguments == [
                "-convert", "json", "--", "Info.plist",
            ])
    }
}
