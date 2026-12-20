import SwiftyShell
import Testing
import XcrunKit

@testable import XCStringsToolKit

@Suite("XCStringsTool")
struct XCStringsToolTests {
    private static func tool() -> XCStringsTool {
        XCStringsTool(context: ShellContext(environment: [:]))
    }

    @Test(
        "Every operation emits its full argv behind xcrun xcstringstool",
        arguments: [
            ({ @Sendable in $0.printKeys("Localizable.xcstrings") }, ["print", "Localizable.xcstrings"]),
            (
                { @Sendable in $0.compile("Localizable.xcstrings", outputDirectory: "out") },
                ["compile", "Localizable.xcstrings", "--output-directory", "out"]
            ),
            (
                { @Sendable in
                    $0.compile(
                        "Localizable.xcstrings",
                        outputDirectory: "out",
                        format: .stringsdictOnly,
                        languages: ["en", "fr"],
                        serializationFormat: .binary,
                        dryRun: true
                    )
                },
                [
                    "compile", "Localizable.xcstrings", "--output-directory", "out", "--format", "stringsdictOnly", "--language", "en",
                    "--language", "fr", "--serialization-format", "binary", "--dry-run",
                ]
            ),
            (
                { @Sendable in $0.sync(["A.xcstrings", "B.xcstrings"], stringsdata: ["a.stringsdata", "b.stringsdata"]) },
                ["sync", "A.xcstrings", "B.xcstrings", "--stringsdata", "a.stringsdata", "--stringsdata", "b.stringsdata"]
            ),
            (
                { @Sendable in $0.sync(["A.xcstrings"], stringsdata: ["a.stringsdata"], skipMarkingStringsStale: true) },
                ["sync", "A.xcstrings", "--stringsdata", "a.stringsdata", "--skip-marking-strings-stale"]
            ),
            (
                { @Sendable in $0.extract(["A.swift", "B.m"], outputDirectory: "out") },
                ["extract", "A.swift", "B.m", "--output-directory", "out"]
            ),
            (
                { @Sendable in
                    $0.extract(
                        ["A.swift"],
                        outputDirectory: "out",
                        options: [
                            .modernLocalizableStrings, .function("ExampleLocalized"), .table("Main"), .outputFormat(.xcstrings), .append,
                        ]
                    )
                },
                [
                    "extract", "--modern-localizable-strings", "-s", "ExampleLocalized", "--table", "Main", "--output-format", "xcstrings",
                    "--append", "A.swift", "--output-directory", "out",
                ]
            ),
            (
                { @Sendable in $0.generateSymbols("Localizable.xcstrings", outputDirectory: "out", languages: [.swift, .objc]) },
                ["generate-symbols", "Localizable.xcstrings", "--output-directory", "out", "--language", "swift", "--language", "objc"]
            ),
            (
                { @Sendable in $0.installLoc("Resources", outputDirectory: "out") },
                ["installloc", "Resources", "--output-directory", "out"]
            ),
            (
                { @Sendable in
                    $0.installLoc("Resources", outputDirectory: "out", binary: false, xcstringsSources: false, languages: ["de", "ja"])
                },
                [
                    "installloc", "Resources", "--output-directory", "out", "--no-binary", "--no-xcstrings-sources", "--languages", "de",
                    "--languages", "ja",
                ]
            ),
        ] as [(@Sendable (XCStringsTool) -> XCStringsTool, [String])]
    )
    func operations(build: @Sendable (XCStringsTool) -> XCStringsTool, expected: [String]) {
        let command = build(Self.tool()).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["xcstringstool"] + expected)
    }

    @Test("A direct launcher runs xcstringstool's own executable")
    func directLauncher() {
        let command = XCStringsTool(context: ShellContext(environment: [:]), launcher: .direct(path: "xcstringstool"))
            .printKeys("L.xcstrings")
            .command()
        #expect(command.executableName == "xcstringstool")
        #expect(command.arguments == ["print", "L.xcstrings"])
    }

    @Test("Empty lists render no flag or positional")
    func emptyLists() {
        #expect(
            Self.tool().compile("L.xcstrings", outputDirectory: "out", languages: []).command().arguments == [
                "xcstringstool", "compile", "L.xcstrings", "--output-directory", "out",
            ])
        #expect(Self.tool().sync([], stringsdata: []).command().arguments == ["xcstringstool", "sync"])
        #expect(
            Self.tool().extract([], outputDirectory: "out", options: []).command().arguments == [
                "xcstringstool", "extract", "--output-directory", "out",
            ])
        #expect(
            Self.tool().generateSymbols("L.xcstrings", outputDirectory: "out", languages: []).command().arguments == [
                "xcstringstool", "generate-symbols", "L.xcstrings", "--output-directory", "out",
            ])
    }

    @Test("Extract options keep their given order, repeats included")
    func extractOptionOrder() {
        let options: [XCStringsExtractOption] = [.skipTable("B"), .swiftUI, .skipTable("A"), .function("f"), .function("g")]
        #expect(
            Self.tool().extract(["A.swift"], outputDirectory: "o", options: options).command().arguments == [
                "xcstringstool", "extract", "--skipTable", "B", "--SwiftUI", "--skipTable", "A", "-s", "f", "-s", "g", "A.swift",
                "--output-directory", "o",
            ])
    }

    @Test("Selecting another operation drops the previous one and its trailing arguments")
    func operationReplacement() {
        let compiled = Self.tool().compile("L.xcstrings", outputDirectory: "out", dryRun: true).trailingArguments(["--x"])
        #expect(compiled.printKeys("M.xcstrings").command().arguments == ["xcstringstool", "print", "M.xcstrings"])
    }

    @Test("custom and trailingArguments are the escape hatches")
    func escapeHatches() {
        #expect(Self.tool().custom(["future", "x"]).command().arguments == ["xcstringstool", "future", "x"])
        #expect(Self.tool().custom([]).command().arguments == ["xcstringstool"])
        let printed = Self.tool().printKeys("L.xcstrings")
        #expect(printed.trailingArguments(["--new", "v"]).command().arguments == ["xcstringstool", "print", "L.xcstrings", "--new", "v"])
        #expect(
            printed.trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "xcstringstool", "print", "L.xcstrings", "-b",
            ])
        #expect(printed.trailingArguments(["-a"]).trailingArguments([]).command().arguments == ["xcstringstool", "print", "L.xcstrings"])
    }

    @Test("Values with spaces or a leading dash stay single arguments")
    func awkwardValues() {
        #expect(
            Self.tool().compile("-My Strings.xcstrings", outputDirectory: "Build Output", languages: ["-x"]).command().arguments == [
                "xcstringstool", "compile", "-My Strings.xcstrings", "--output-directory", "Build Output", "--language", "-x",
            ])
    }

    @Test("Option factories and raw values match xcstringstool help")
    func rawValues() {
        #expect(XCStringsCompileFormat.allCases.map(\.rawValue) == ["stringsAndStringsdict", "stringsdictOnly"])
        #expect(XCStringsSerializationFormat.allCases.map(\.rawValue) == ["text", "binary"])
        #expect(XCStringsSymbolLanguage.allCases.map(\.rawValue) == ["swift", "objc"])
        #expect(XCStringsExtractOutputFormat.allCases.map(\.rawValue) == ["stringsdata", "xcstrings", "strings"])
        let flags: [XCStringsExtractOption] = [
            .allPotentialSwiftKeys, .legacyLocalizableStrings, .modernLocalizableStrings, .swiftUIText, .swiftUI, .extractFromComments,
            .autoDNT, .omitEmptyStringsdata, .avoidArgPlaceholder, .append,
        ]
        #expect(
            flags.map(\.arguments) == [
                ["--all-potential-swift-keys"], ["--legacy-localizable-strings"], ["--modern-localizable-strings"], ["--SwiftUI-Text"],
                ["--SwiftUI"], ["--extract-from-comments"], ["--auto-dnt"], ["--omit-empty-stringsdata"], ["--avoid-arg-placeholder"],
                ["--append"],
            ])
        #expect(XCStringsExtractOption.skipTable("T").arguments == ["--skipTable", "T"])
        #expect(XCStringsExtractOption.outputFormat(.strings).arguments == ["--output-format", "strings"])
        #expect(XCStringsExtractOption("--future", "a", "b").arguments == ["--future", "a", "b"])
    }

    @Test("compileOutputPaths reads the dry-run listing and drops blank lines")
    func compileOutputPathsDecoder() {
        let output = """
            /tmp/ExampleApp/out/en.lproj/Localizable.strings
            /tmp/ExampleApp/out/en.lproj/Localizable.stringsdict

            /tmp/ExampleApp/out/fr.lproj/Localizable Strings.strings
            \("   ")
            """
        #expect(
            XCStringsTool.compileOutputPaths(output) == [
                "/tmp/ExampleApp/out/en.lproj/Localizable.strings",
                "/tmp/ExampleApp/out/en.lproj/Localizable.stringsdict",
                "/tmp/ExampleApp/out/fr.lproj/Localizable Strings.strings",
            ])
        #expect(XCStringsTool.compileOutputPaths("a\r\nb\n") == ["a", "b"])
        #expect(XCStringsTool.compileOutputPaths("").isEmpty)
    }
}
