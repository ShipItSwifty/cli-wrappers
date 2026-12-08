import Foundation
import SwiftyShell
import Testing

@testable import SwiftLintKit

@Suite("SwiftLint")
struct SwiftLintTests {

    @Test("SwiftLint builds a strict lint with a configuration before its paths")
    func strictLintWithConfigAndPaths() {
        let command = SwiftLint(context: .init(environment: [:]), executablePath: "swiftlint")
            .lint()
            .paths(["Sources", "Tests"])
            .config(".swiftlint.yml")
            .strict()
            .quiet()
            .command()

        #expect(command.executableName == "swiftlint")
        #expect(command.arguments == ["lint", "--config", ".swiftlint.yml", "--strict", "--quiet", "Sources", "Tests"])
    }

    @Test("SwiftLint repeats --config for a parent-child chain")
    func configChain() {
        let command = SwiftLint(context: .init(environment: [:]), executablePath: "swiftlint")
            .lint()
            .config(".swiftlint.yml")
            .config("Tests/.swiftlint.yml")
            .command()

        #expect(command.arguments == ["lint", "--config", ".swiftlint.yml", "--config", "Tests/.swiftlint.yml"])
    }

    @Test("SwiftLint writes a report in the chosen format to a file")
    func reporterAndOutput() {
        let command = SwiftLint(context: .init(environment: [:]), executablePath: "swiftlint")
            .lint()
            .reporter("json")
            .output("build/swiftlint.json")
            .option(.workingDirectory("App"))
            .command()

        #expect(
            command.arguments == [
                "lint", "--reporter", "json", "--output", "build/swiftlint.json", "--working-directory", "App",
            ])
    }

    @Test("SwiftLint lints script input files")
    func scriptInputFiles() {
        let command = SwiftLint(context: .init(environment: [:]), executablePath: "swiftlint")
            .lint()
            .option(.useScriptInputFiles)
            .option(.useScriptInputFileLists)
            .option(.forceExclude)
            .command()

        #expect(command.arguments == ["lint", "--use-script-input-files", "--use-script-input-file-lists", "--force-exclude"])
    }

    @Test("Paths replace earlier paths")
    func pathsReplace() {
        let command = SwiftLint(context: .init(environment: [:]), executablePath: "swiftlint")
            .lint()
            .paths(["Sources"])
            .paths(["App"])
            .command()

        #expect(command.arguments == ["lint", "App"])
    }

    @Test("Selecting a subcommand replaces the previous one with its options and paths")
    func selectingReplaces() {
        let command = SwiftLint(context: .init(environment: [:]), executablePath: "swiftlint")
            .lint()
            .strict()
            .paths(["Sources"])
            .version()
            .command()

        #expect(command.arguments == ["version"])
    }

    @Test("The process working directory is set through the command family, not a SwiftLint flag")
    func processWorkingDirectory() {
        let command = SwiftLint(context: .init(environment: [:]), executablePath: "swiftlint")
            .lint()
            .workingDirectory("App")
            .command()

        #expect(command.arguments == ["lint"])
        #expect(command.workingDirectoryOverride == "App")
    }

    @Test("SwiftLint honours a custom executable path")
    func executablePath() {
        let command = SwiftLint(context: .init(environment: [:]), executablePath: "/opt/homebrew/bin/swiftlint").version().command()

        #expect(command.executableName == "/opt/homebrew/bin/swiftlint")
        #expect(command.arguments == ["version"])
    }

    @Test("SwiftLint custom and lenient options")
    func customOption() {
        let command = SwiftLint(context: .init(environment: [:]), executablePath: "swiftlint")
            .lint()
            .option(.lenient)
            .option(.noCache)
            .option(.custom("--baseline", values: "baseline.json"))
            .command()

        #expect(command.arguments == ["lint", "--lenient", "--no-cache", "--baseline", "baseline.json"])
    }
}
