import SwiftyShell
import Testing

@testable import FrameitKit

@Suite("Frameit")
struct FrameitTests {
    private func frameit() -> Frameit {
        Frameit(context: ShellContext(environment: [:]), executablePath: "frameit")
    }

    @Test("Render names the screenshot directory and the output directory")
    func render() {
        let command = frameit().render(path: "screens", output: "framed").command()
        #expect(command.executableName == "frameit")
        #expect(command.arguments == ["--path", "screens", "--output", "framed"])
    }

    @Test("The executable path is honoured")
    func executablePath() {
        let command = Frameit(context: ShellContext(environment: [:]), executablePath: "/opt/frameit").render(path: "a", output: "b")
            .command()
        #expect(command.executableName == "/opt/frameit")
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        let first = frameit().render(path: "a", output: "b").trailingArguments(["--force_device_type", "iPhone"])
        #expect(first.render(path: "c", output: "d").command().arguments == ["--path", "c", "--output", "d"])
    }

    @Test("Custom selects an unmodelled operation")
    func custom() {
        #expect(frameit().custom(["silver"]).command().arguments == ["silver"])
        #expect(frameit().render(path: "a", output: "b").custom(["--version"]).command().arguments == ["--version"])
        #expect(frameit().custom([]).command().arguments.isEmpty)
    }

    @Test("Trailing arguments follow the operation and a second call replaces the first")
    func trailingArguments() {
        #expect(
            frameit().render(path: "a", output: "b").trailingArguments(["--one"]).trailingArguments(["--two"]).command().arguments == [
                "--path", "a", "--output", "b", "--two",
            ])
        #expect(frameit().render(path: "a", output: "b").trailingArguments([]).command().arguments == ["--path", "a", "--output", "b"])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            frameit().render(path: "my screens", output: "-out").command().arguments == ["--path", "my screens", "--output", "-out"])
    }
}
