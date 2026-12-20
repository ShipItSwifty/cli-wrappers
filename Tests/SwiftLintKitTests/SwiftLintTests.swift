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
            ({ @Sendable in $0.lint(["Sources", "Tests"]) }, ["lint", "--", "Sources", "Tests"]),
            ({ @Sendable in $0.lint(["My Sources", "-odd.swift"]) }, ["lint", "--", "My Sources", "-odd.swift"]),
            ({ @Sendable in $0.analyze(["-odd.swift"]) }, ["analyze", "--", "-odd.swift"]),
            (
                { @Sendable in
                    $0.lint(
                        ["Sources"], useStdin: true, cachePath: "/tmp/lint cache", noCache: true, enableAllRules: true,
                        disableSourceKit: true, silenceDeprecationWarnings: true)
                },
                [
                    "lint", "--use-stdin", "--silence-deprecation-warnings", "--cache-path=/tmp/lint cache", "--no-cache",
                    "--enable-all-rules", "--disable-sourcekit", "--", "Sources",
                ]
            ),
            ({ @Sendable in $0.analyze() }, ["analyze"]),
            (
                { @Sendable in $0.analyze(["Sources"], compilerLogPath: "build.log", compileCommands: "compile_commands.json") },
                ["analyze", "--compiler-log-path=build.log", "--compile-commands=compile_commands.json", "--", "Sources"]
            ),
            ({ @Sendable in $0.baselineReport("baseline.json") }, ["baseline", "report", "--", "baseline.json"]),
            (
                { @Sendable in $0.baselineReport("-base line.json", reporter: .summary, output: "out.txt") },
                ["baseline", "report", "--reporter=summary", "--output=out.txt", "--", "-base line.json"]
            ),
            (
                { @Sendable in $0.baselineCompare("old.json", otherBaseline: "new.json") },
                ["baseline", "compare", "--other-baseline=new.json", "--", "old.json"]
            ),
            (
                { @Sendable in $0.baselineCompare("old.json", otherBaseline: "new.json", reporter: .json, output: "diff.json") },
                ["baseline", "compare", "--other-baseline=new.json", "--reporter=json", "--output=diff.json", "--", "old.json"]
            ),
            ({ @Sendable in $0.docs() }, ["docs"]),
            ({ @Sendable in $0.docs("line_length") }, ["docs", "line_length"]),
            ({ @Sendable in $0.generateDocs() }, ["generate-docs"]),
            (
                { @Sendable in $0.generateDocs(path: "docs/rules", config: ".swiftlint.yml", enablement: .disabled, correctable: true) },
                ["generate-docs", "--path=docs/rules", "--config=.swiftlint.yml", "--disabled", "--correctable"]
            ),
            ({ @Sendable in $0.reporters() }, ["reporters"]),
            ({ @Sendable in $0.rules() }, ["rules"]),
            (
                { @Sendable in
                    $0.rules(
                        "line_length", config: ".swiftlint.yml", enablement: .enabled, correctable: true, verbose: true, configOnly: true,
                        defaultConfig: true)
                },
                [
                    "rules", "--config=.swiftlint.yml", "--enabled", "--correctable", "--verbose", "--config-only", "--default-config",
                    "line_length",
                ]
            ),
            ({ @Sendable in $0.version() }, ["version"]),
            ({ @Sendable in $0.version(verbose: true, checkForUpdates: true) }, ["version", "--verbose", "--check-for-updates"]),
            ({ @Sendable in $0.help() }, ["help"]),
            ({ @Sendable in $0.help(["baseline", "report"]) }, ["help", "baseline", "report"]),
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
            (SwiftLintOption.config(".swiftlint.yml"), ["--config=.swiftlint.yml"]),
            (.strict, ["--strict"]),
            (.lenient, ["--lenient"]),
            (.quiet, ["--quiet"]),
            (.fix(), ["--fix"]),
            (.fix(format: true), ["--fix", "--format"]),
            (.useAlternativeExcluding, ["--use-alternative-excluding"]),
            (.benchmark, ["--benchmark"]),
            (.baseline("baseline.json"), ["--baseline=baseline.json"]),
            (.writeBaseline("new baseline.json"), ["--write-baseline=new baseline.json"]),
            (.progress, ["--progress"]),
            (.checkForUpdates, ["--check-for-updates"]),
            (.onlyRule("line_length"), ["--only-rule=line_length"]),
            (.forceExclude, ["--force-exclude"]),
            (.useScriptInputFiles, ["--use-script-input-files"]),
            (.useScriptInputFileLists, ["--use-script-input-file-lists"]),
            (.reporter(.githubActionsLogging), ["--reporter=github-actions-logging"]),
            (.reporter(SwiftLintReporter("future")), ["--reporter=future"]),
            (.output("build/swift lint.json"), ["--output=build/swift lint.json"]),
            (.workingDirectory("App"), ["--working-directory=App"]),
            (SwiftLintOption("--future-flag", "value"), ["--future-flag", "value"]),
            (SwiftLintOption("--future-switch"), ["--future-switch"]),
        ] as [(SwiftLintOption, [String])]
    )
    func factories(option: SwiftLintOption, expected: [String]) {
        #expect(option.arguments == expected)
        #expect(Self.swiftlint().option(option).lint(["Sources"]).command().arguments == ["lint"] + expected + ["--", "Sources"])
        #expect(Self.swiftlint().option(option).analyze(["Sources"]).command().arguments == ["analyze"] + expected + ["--", "Sources"])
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
                "lint", "--config=.swiftlint.yml", "--config=Tests/.swiftlint.yml", "--strict", "--quiet", "--", "Sources", "Tests",
            ])
    }

    @Test("Options persist across subcommands, in either call order, and reach only lint, analyze, and custom")
    func optionsPersist() {
        let configured = Self.swiftlint().option(.strict)
        #expect(configured.lint().command().arguments == ["lint", "--strict"])
        #expect(configured.analyze().command().arguments == ["analyze", "--strict"])
        #expect(Self.swiftlint().lint(["Sources"]).option(.strict).command().arguments == ["lint", "--strict", "--", "Sources"])
        #expect(configured.version().command().arguments == ["version"])
        #expect(configured.version().lint().command().arguments == ["lint", "--strict"])
        #expect(configured.custom(["future"]).command().arguments == ["future", "--strict"])
        #expect(configured.command().arguments == ["--strict"])
        #expect(configured.baselineReport("b.json").command().arguments == ["baseline", "report", "--", "b.json"])
        #expect(
            configured.baselineCompare("a.json", otherBaseline: "b.json").command().arguments == [
                "baseline", "compare", "--other-baseline=b.json", "--", "a.json",
            ])
        #expect(configured.docs().command().arguments == ["docs"])
        #expect(configured.generateDocs().command().arguments == ["generate-docs"])
        #expect(configured.reporters().command().arguments == ["reporters"])
        #expect(configured.rules().command().arguments == ["rules"])
        #expect(configured.help().command().arguments == ["help"])
    }

    @Test("Configured options render before a subcommand's own options and paths")
    func ownOptionsStayOnTheirSubcommand() {
        let configured = Self.swiftlint().options([.config(".swiftlint.yml"), .fix()])
        #expect(
            configured.lint(["Sources"], noCache: true).command().arguments == [
                "lint", "--config=.swiftlint.yml", "--fix", "--no-cache", "--", "Sources",
            ])
        #expect(
            configured.analyze(["Sources"], compilerLogPath: "build.log").command().arguments == [
                "analyze", "--config=.swiftlint.yml", "--fix", "--compiler-log-path=build.log", "--", "Sources",
            ])
        #expect(configured.lint(noCache: true).analyze().command().arguments == ["analyze", "--config=.swiftlint.yml", "--fix"])
        #expect(
            configured.analyze(compileCommands: "cc.json").lint().command().arguments == ["lint", "--config=.swiftlint.yml", "--fix"])
    }

    @Test("A new subcommand drops the previous paths and trailing arguments")
    func operationsReplace() {
        #expect(Self.swiftlint().lint(["Sources"]).version().command().arguments == ["version"])
        #expect(Self.swiftlint().lint(["Sources"]).trailingArguments(["--progress"]).lint().command().arguments == ["lint"])
        #expect(Self.swiftlint().custom(["rules"]).lint().command().arguments == ["lint"])
        #expect(Self.swiftlint().rules("line_length", verbose: true).reporters().command().arguments == ["reporters"])
        #expect(Self.swiftlint().baselineReport("b.json").trailingArguments(["--x"]).analyze().command().arguments == ["analyze"])
    }

    @Test("Trailing arguments follow the options, precede the paths' --, and a second call replaces the first")
    func trailingArguments() {
        let arguments = Self.swiftlint()
            .option(.quiet)
            .lint(["Sources"])
            .trailingArguments(["--first"])
            .trailingArguments(["--only-rule", "two words", "-dash"])
            .command()
            .arguments
        #expect(arguments == ["lint", "--quiet", "--only-rule", "two words", "-dash", "--", "Sources"])
        #expect(Self.swiftlint().lint().trailingArguments(["--progress"]).command().arguments == ["lint", "--progress"])
        #expect(Self.swiftlint().version().trailingArguments([]).command().arguments == ["version"])
        #expect(
            Self.swiftlint().rules("line_length").trailingArguments(["--future"]).command().arguments == [
                "rules", "line_length", "--future",
            ])
        #expect(
            Self.swiftlint().baselineReport("b.json").trailingArguments(["--future"]).command().arguments == [
                "baseline", "report", "--future", "--", "b.json",
            ])
    }

    @Test("Values that start with a dash stay attached to their option")
    func dashLeadingValues() {
        let arguments = Self.swiftlint()
            .options([.config("-lint.yml"), .onlyRule("-rule"), .output("-out.txt")])
            .lint(["-a.swift"], cachePath: "-cache")
            .command()
            .arguments
        #expect(
            arguments == [
                "lint", "--config=-lint.yml", "--only-rule=-rule", "--output=-out.txt", "--cache-path=-cache", "--", "-a.swift",
            ])
        #expect(
            Self.swiftlint().generateDocs(path: "-docs", config: "-lint.yml").command().arguments == [
                "generate-docs", "--path=-docs", "--config=-lint.yml",
            ])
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

    @Test("Rule enablement values match the swiftlint rules and generate-docs flags")
    func ruleEnablementValues() {
        #expect(SwiftLintRuleEnablement.allCases.map(\.arguments) == [["--enabled"], ["--disabled"]])
        #expect(Set([SwiftLintRuleEnablement.enabled, .enabled, .disabled]).count == 2)
    }
}
