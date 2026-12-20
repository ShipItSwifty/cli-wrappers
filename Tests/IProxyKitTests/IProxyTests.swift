import SwiftyShell
import Testing

@testable import IProxyKit

@Suite("IProxy")
struct IProxyTests {
    private func iproxy() -> IProxy {
        IProxy(context: ShellContext(environment: [:]), executablePath: "iproxy")
    }

    private static let mapping = IProxyPortMapping(localPort: 8100, devicePort: 8100)

    @Test("Forward maps local ports to device ports, after the options")
    func forward() {
        #expect(iproxy().forward([IProxyPortMapping(localPort: 1, devicePort: 2)]).command().arguments == ["1:2"])
        #expect(
            iproxy().forward([IProxyPortMapping(localPort: 1, devicePort: 2)], device: "U").command().arguments == ["-u", "U", "1:2"])
        #expect(
            iproxy().forward([IProxyPortMapping(localPort: 1, devicePort: 2), IProxyPortMapping(localPort: 3, devicePort: 4)], device: "U")
                .command().arguments == ["-u", "U", "1:2", "3:4"])
    }

    @Test("An empty mapping list renders only the options, so iproxy prints its usage")
    func emptyMappings() {
        #expect(iproxy().forward([]).command().arguments.isEmpty)
        #expect(iproxy().forward([], device: "U").command().arguments == ["-u", "U"])
    }

    @Test(
        "Each combination of options renders in a fixed order before the mappings",
        arguments: [
            (false, nil as String?, ["-u", "U", "8100:8100"]),
            (true, nil, ["-u", "U", "-n", "8100:8100"]),
            (false, "0.0.0.0", ["-u", "U", "-s", "0.0.0.0", "8100:8100"]),
            (true, "0.0.0.0", ["-u", "U", "-n", "-s", "0.0.0.0", "8100:8100"]),
        ]
    )
    func forwardMatrix(network: Bool, source: String?, expected: [String]) {
        let command = iproxy().forward([Self.mapping], device: "U", network: network, source: source).command()
        #expect(command.arguments == expected)
    }

    @Test("A port mapping renders local:device")
    func portMapping() {
        #expect(IProxyPortMapping(localPort: 22087, devicePort: 8080).argumentValue == "22087:8080")
        #expect(
            Set([Self.mapping, IProxyPortMapping(localPort: 8100, devicePort: 8100), IProxyPortMapping(localPort: 1, devicePort: 2)]).count
                == 2)
    }

    @Test("The executable path is honoured")
    func executablePath() {
        let command = IProxy(context: ShellContext(environment: [:]), executablePath: "/opt/iproxy").version().command()
        #expect(command.executableName == "/opt/iproxy")
        #expect(command.arguments == ["--version"])
        #expect(iproxy().version().command().executableName == "iproxy")
    }

    @Test("Selecting another operation drops the previous mappings and trailing arguments")
    func operationReplacement() {
        #expect(iproxy().forward([Self.mapping], device: "U").version().command().arguments == ["--version"])
        #expect(iproxy().forward([Self.mapping]).trailingArguments(["-d"]).version().command().arguments == ["--version"])
        #expect(iproxy().forward([Self.mapping]).custom(["--help"]).command().arguments == ["--help"])
    }

    @Test("Custom selects an unmodelled operation")
    func custom() {
        #expect(iproxy().custom(["--help"]).command().arguments == ["--help"])
        #expect(iproxy().version().custom(["1:2", "3:4"]).command().arguments == ["1:2", "3:4"])
        #expect(iproxy().custom([]).command().arguments.isEmpty)
    }

    @Test("Trailing arguments go before the mappings and a second call replaces the first")
    func trailingArguments() {
        #expect(
            iproxy().forward([Self.mapping], device: "U").trailingArguments(["-d"]).command().arguments == [
                "-u", "U", "-d", "8100:8100",
            ])
        #expect(
            iproxy().forward([Self.mapping]).trailingArguments(["-d"]).trailingArguments(["-l"]).command().arguments == ["-l", "8100:8100"])
        #expect(iproxy().forward([Self.mapping]).trailingArguments([]).command().arguments == ["8100:8100"])
        #expect(iproxy().custom(["--help"]).trailingArguments(["-d"]).command().arguments == ["--help", "-d"])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            iproxy().forward([IProxyPortMapping(localPort: 1, devicePort: 2)], device: "my device", source: "-any").command().arguments == [
                "-u", "my device", "-s", "-any", "1:2",
            ])
    }
}
