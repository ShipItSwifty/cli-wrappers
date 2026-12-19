import SwiftyShell
import Testing

@testable import IProxyKit

@Suite("IProxy")
struct IProxyTests {
    private func iproxy() -> IProxy {
        IProxy(context: ShellContext(environment: [:]), executablePath: "iproxy")
    }

    @Test("Forward maps a local port to a device port")
    func forward() {
        #expect(iproxy().forward(localPort: 1, devicePort: 2).command().arguments == ["1:2"])
        #expect(iproxy().forward(localPort: 1, devicePort: 2, device: "U").command().arguments == ["1:2", "-u", "U"])
    }

    @Test(
        "Each combination of options renders in a fixed order",
        arguments: [
            (false, nil as String?, ["8100:8100", "-u", "U"]),
            (true, nil, ["8100:8100", "-u", "U", "-n"]),
            (false, "0.0.0.0", ["8100:8100", "-u", "U", "-s", "0.0.0.0"]),
            (true, "0.0.0.0", ["8100:8100", "-u", "U", "-n", "-s", "0.0.0.0"]),
        ]
    )
    func forwardMatrix(network: Bool, address: String?, expected: [String]) {
        let command = iproxy().forward(localPort: 8100, devicePort: 8100, device: "U", network: network, listenAddress: address).command()
        #expect(command.arguments == expected)
    }

    @Test("The executable path is honoured")
    func executablePath() {
        let command = IProxy(context: ShellContext(environment: [:]), executablePath: "/opt/iproxy").version().command()
        #expect(command.executableName == "/opt/iproxy")
        #expect(command.arguments == ["--version"])
        #expect(iproxy().version().command().executableName == "iproxy")
    }

    @Test("Selecting another operation drops the previous positionals and trailing arguments")
    func operationReplacement() {
        #expect(iproxy().forward(localPort: 1, devicePort: 2, device: "U").version().command().arguments == ["--version"])
        #expect(
            iproxy().forward(localPort: 1, devicePort: 2).trailingArguments(["-d"]).version().command().arguments == ["--version"])
    }

    @Test("Custom selects an unmodelled operation")
    func custom() {
        #expect(iproxy().custom(["--help"]).command().arguments == ["--help"])
        #expect(iproxy().version().custom(["1:2", "3:4"]).command().arguments == ["1:2", "3:4"])
        #expect(iproxy().custom([]).command().arguments.isEmpty)
    }

    @Test("Trailing arguments follow the operation and a second call replaces the first")
    func trailingArguments() {
        #expect(
            iproxy().forward(localPort: 1, devicePort: 2, device: "U").trailingArguments(["-d"]).command().arguments == [
                "1:2", "-u", "U", "-d",
            ])
        #expect(
            iproxy().forward(localPort: 1, devicePort: 2).trailingArguments(["-d"]).trailingArguments(["-l"]).command().arguments == [
                "1:2", "-l",
            ])
        #expect(iproxy().forward(localPort: 1, devicePort: 2).trailingArguments([]).command().arguments == ["1:2"])
    }

    @Test("Values with spaces or a leading dash stay one argument")
    func awkwardValues() {
        #expect(
            iproxy().forward(localPort: 1, devicePort: 2, device: "my device", listenAddress: "-any").command().arguments == [
                "1:2", "-u", "my device", "-s", "-any",
            ])
    }
}
