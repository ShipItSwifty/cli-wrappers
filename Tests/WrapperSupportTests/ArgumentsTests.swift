import SwiftyShell
import Testing

@testable import WrapperSupport

@Suite("WrapperSupport arguments")
struct WrapperSupportArgumentsTests {
    @Test("One-expression helpers emit nothing for absent values")
    func helpers() {
        #expect(flag("--x", true) == ["--x"])
        #expect(flag("--x", false).isEmpty)
        #expect(option("--name", "value") == ["--name", "value"])
        #expect(option("--name", nil as String?).isEmpty)
        #expect(option("--count", 3) == ["--count", "3"])
        #expect(option("--count", nil as Int?).isEmpty)
        #expect(option("--ratio", 0.00001) == ["--ratio", "0.00001"])
        #expect(equalsOption("--name", "value") == ["--name=value"])
        #expect(equalsOption("--name", nil).isEmpty)
        #expect(toggle("open", true) == ["--open"])
        #expect(toggle("open", false) == ["--no-open"])
        #expect(toggle("open", nil).isEmpty)
        #expect(onOff("--contrast", true) == ["--contrast", "on"])
        #expect(onOff("--contrast", false) == ["--contrast", "off"])
        #expect(onOff("--contrast", nil).isEmpty)
        #expect(trueFalse("--dev", true) == ["--dev", "true"])
        #expect(trueFalse("--dev", false) == ["--dev", "false"])
        #expect(trueFalse("--dev", nil).isEmpty)
        #expect(repeated("--file", ["a", "b"]) == ["--file", "a", "--file", "b"])
        #expect(repeated("--file", []).isEmpty)
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(option("--name", "two words") == ["--name", "two words"])
        #expect(option("--name", "-dash") == ["--name", "-dash"])
        #expect(equalsOption("--name", "two words") == ["--name=two words"])
        #expect(repeated("--file", ["a b", "-c"]) == ["--file", "a b", "--file", "-c"])
    }

    @Test("Dictionaries render in key order")
    func sortedPairs() {
        #expect(sortedByKey(["b": "2", "a": "1", "c": "3"]).map(\.key) == ["a", "b", "c"])
        #expect(sortedByKey([:]).isEmpty)
    }

    @Test("ArgumentList accumulates in call order")
    func argumentList() {
        var args = ArgumentList(["tool", "sub"])
        args.flag("--on", true)
        args.flag("--off", false)
        args.option("--name", "value")
        args.option("--missing", nil as String?)
        args.option("--count", 2)
        args.option("--ratio", 1.5)
        args.equalsOption("--key", "v")
        args.equalsOption("--level", 4)
        args.equalsOption("--absent", nil as String?)
        args.toggle("clean", false)
        args.toggle("unset", nil)
        args.onOff("--motion", true)
        args.trueFalse("--minify", false)
        args.repeated("--tag", ["x", "y"])
        args.append("positional")
        args.append(contentsOf: ["a", "b"])
        #expect(
            args.arguments == [
                "tool", "sub", "--on", "--name", "value", "--count", "2", "--ratio", "1.5", "--key=v", "--level=4", "--no-clean",
                "--motion", "on", "--minify", "false", "--tag", "x", "--tag", "y", "positional", "a", "b",
            ])
        #expect(ArgumentList().arguments.isEmpty)
    }

    @Test(
        "Doubles render without an exponent",
        arguments: [
            (0.00001, "0.00001"),
            (-0.00001, "-0.00001"),
            (1.5e-7, "0.00000015"),
            (1e16, "10000000000000000.0"),
            (-2.5e20, "-250000000000000000000.0"),
            (37.3349, "37.3349"),
            (-122.009, "-122.009"),
            (5.0, "5.0"),
            (0.0, "0.0"),
            (0.25, "0.25"),
        ] as [(Double, String)]
    )
    func fixed(value: Double, expected: String) {
        #expect(fixedNotation(value) == expected)
        #expect(Double(fixedNotation(value)) == value)
    }

    @Test("Non-finite doubles keep their description")
    func nonFinite() {
        #expect(fixedNotation(.infinity) == "inf")
        #expect(fixedNotation(.nan) == "nan")
    }

    @Test(
        "Shell quoting leaves plain words alone and single-quotes the rest",
        arguments: [
            ("com.example.app/.MainActivity", "com.example.app/.MainActivity"),
            ("two words", "'two words'"),
            ("", "''"),
            ("it's", "'it'\\''s'"),
            ("a;rm -rf /", "'a;rm -rf /'"),
            ("$HOME", "'$HOME'"),
            ("-flag", "-flag"),
        ] as [(String, String)]
    )
    func quoting(value: String, expected: String) {
        #expect(quoteShellArgument(value) == expected)
    }
}

@Suite("WrapperSupport CommandSpec")
struct WrapperSupportCommandSpecTests {
    private func spec() -> CommandSpec {
        CommandSpec(executable: "host", prefix: ["tool"], context: ShellContext(environment: [:]))
    }

    @Test("argv orders prefix, global options, operation, trailing arguments, then passthrough")
    func argvOrder() {
        var spec = spec()
        spec.globalArguments = ["--global"]
        spec.arguments = ["run", "target"]
        spec.trailingArguments = ["--raw"]
        spec.passthroughArguments = ["-v"]
        #expect(spec.argv == ["tool", "--global", "run", "target", "--raw", "--", "-v"])
        #expect(spec.command().executableName == "host")
        #expect(spec.command().arguments == spec.argv)
    }

    @Test("An empty passthrough adds no separator")
    func noSeparator() {
        var spec = spec()
        spec.arguments = ["version"]
        #expect(spec.argv == ["tool", "version"])
    }

    @Test("Selecting an operation keeps the prefix and global options and drops the rest")
    func select() {
        var spec = spec()
        spec.globalArguments = ["--global"]
        spec.arguments = ["run", "target"]
        spec.trailingArguments = ["--raw"]
        spec.passthroughArguments = ["-v"]
        spec.select(["version"])
        #expect(spec.argv == ["tool", "--global", "version"])
    }

    @Test("Configuration overrides reach the built command")
    func configuration() {
        var spec = spec()
        spec.config = spec.config.executable("/opt/host").workingDirectory("/work").env("KEY", "value")
        let command = spec.command()
        #expect(command.executableOverride == "/opt/host")
        #expect(command.workingDirectoryOverride == "/work")
        #expect(command.environmentOverrides == ["KEY": "value"])
    }
}
