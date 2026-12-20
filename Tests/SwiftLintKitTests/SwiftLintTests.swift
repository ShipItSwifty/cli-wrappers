import Foundation
import SwiftyShell
import Testing

@testable import SwiftLintKit

@Suite("SwiftLint")
struct SwiftLintTests {
    private static func swiftlint() -> SwiftLint {
        SwiftLint(context: ShellContext(environment: [:]), executablePath: "swiftlint")
    }

    @Test("Defaults to the swiftlint executable with no arguments, and honours the executable path")
    func defaults() {
        let command = SwiftLint(context: ShellContext(environment: [:])).command()
        #expect(command.executableName == "swiftlint")
        #expect(command.arguments.isEmpty)
        let custom = SwiftLint(context: ShellContext(environment: [:]), executablePath: "/opt/homebrew/bin/swiftlint").version().command()
        #expect(custom.executableName == "/opt/homebrew/bin/swiftlint")
        #expect(custom.arguments == ["version"])
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.lint() }, ["lint"]),
            ({ @Sendable in $0.lint(["Sources", "Tests"]) }, ["lint", "Sources", "Tests"]),
            ({ @Sendable in $0.lint(["My Sources", "-odd.swift"]) }, ["lint", "My Sources", "-odd.swift"]),
            ({ @Sendable in $0.version() }, ["version"]),
            ({ @Sendable in $0.custom(["rules", "--enabled"]) }, ["rules", "--enabled"]),
            ({ @Sendable in $0.custom([]) }, []),
        ] as [(@Sendable (SwiftLint) -> SwiftLint, [String])]
    )
    func operations(build: @Sendable (SwiftLint) -> SwiftLint, expected: [String]) {
        #expect(build(Self.swiftlint()).command().arguments == expected)
    }

    @Test(
        "Each option factory renders its flag",
        arguments: [
            (SwiftLintOption.config(".swiftlint.yml"), ["--config", ".swiftlint.yml"]),
            (.strict, ["--strict"]),
            (.lenient, ["--lenient"]),
            (.quiet, ["--quiet"]),
            (.noCache, ["--no-cache"]),
            (.forceExclude, ["--force-exclude"]),
            (.useScriptInputFiles, ["--use-script-input-files"]),
            (.useScriptInputFileLists, ["--use-script-input-file-lists"]),
            (.reporter(.githubActionsLogging), ["--reporter", "github-actions-logging"]),
            (.reporter(SwiftLintReporter("future")), ["--reporter", "future"]),
            (.output("build/swift lint.json"), ["--output", "build/swift lint.json"]),
            (.workingDirectory("App"), ["--working-directory", "App"]),
            (SwiftLintOption("--baseline", "baseline.json"), ["--baseline", "baseline.json"]),
            (SwiftLintOption("--enable-all-rules"), ["--enable-all-rules"]),
        ] as [(SwiftLintOption, [String])]
    )
    func factories(option: SwiftLintOption, expected: [String]) {
        #expect(option.arguments == expected)
        #expect(Self.swiftlint().option(option).lint(["Sources"]).command().arguments == ["lint"] + expected + ["Sources"])
    }

    @Test("Options render before the paths, in order, and repeat for a --config chain")
    func optionsBeforePaths() {
        let arguments = Self.swiftlint()
            .option(.config(".swiftlint.yml"))
            .option(.config("Tests/.swiftlint.yml"))
            .options([.strict, .quiet])
            .options([])
            .lint(["Sources", "Tests"])
            .command()
            .arguments
        #expect(
            arguments == [
                "lint", "--config", ".swiftlint.yml", "--config", "Tests/.swiftlint.yml", "--strict", "--quiet", "Sources", "Tests",
            ])
    }

    @Test("Options persist across subcommands, in either call order, and never reach version")
    func optionsPersist() {
        let configured = Self.swiftlint().option(.strict)
        #expect(configured.lint().command().arguments == ["lint", "--strict"])
        #expect(Self.swiftlint().lint(["Sources"]).option(.strict).command().arguments == ["lint", "--strict", "Sources"])
        #expect(configured.version().command().arguments == ["version"])
        #expect(configured.version().lint().command().arguments == ["lint", "--strict"])
        #expect(configured.custom(["analyze"]).command().arguments == ["analyze", "--strict"])
        #expect(configured.command().arguments == ["--strict"])
    }

    @Test("A new subcommand drops the previous paths and trailing arguments")
    func operationsReplace() {
        #expect(Self.swiftlint().lint(["Sources"]).version().command().arguments == ["version"])
        #expect(Self.swiftlint().lint(["Sources"]).trailingArguments(["--progress"]).lint().command().arguments == ["lint"])
        #expect(Self.swiftlint().custom(["rules"]).lint().command().arguments == ["lint"])
    }

    @Test("Trailing arguments come last and a second call replaces the first")
    func trailingArguments() {
        let arguments = Self.swiftlint()
            .option(.quiet)
            .lint(["Sources"])
            .trailingArguments(["--first"])
            .trailingArguments(["--only-rule", "two words", "-dash"])
            .command()
            .arguments
        #expect(arguments == ["lint", "--quiet", "Sources", "--only-rule", "two words", "-dash"])
        #expect(Self.swiftlint().version().trailingArguments([]).command().arguments == ["version"])
    }

    @Test("The process working directory is set through the command family, not a SwiftLint flag")
    func processWorkingDirectory() {
        let command = Self.swiftlint().lint().workingDirectory("App").command()
        #expect(command.arguments == ["lint"])
        #expect(command.workingDirectoryOverride == "App")
    }

    @Test("Reporters match the identifiers swiftlint lists")
    func reporters() {
        let reporters: [SwiftLintReporter] = [
            .csv, .checkstyle, .codeClimate, .emoji, .githubActionsLogging, .gitLab, .html, .json, .junit, .markdown, .relativePath,
            .sarif, .sonarQube, .summary, .xcode,
        ]
        #expect(
            reporters.map(\.rawValue) == [
                "csv", "checkstyle", "codeclimate", "emoji", "github-actions-logging", "gitlab", "html", "json", "junit", "markdown",
                "relative-path", "sarif", "sonarqube", "summary", "xcode",
            ])
        #expect(Set([SwiftLintReporter.json, SwiftLintReporter("json"), .xcode]).count == 2)
        #expect(Set([SwiftLintOption.strict, .strict, .quiet]).count == 2)
    }
}
