import Foundation
import SwiftyShell
import Testing

@testable import XcrunKit

@Suite("Simctl log")
struct SimctlLogTests {
    private static func simctl() -> Simctl {
        Simctl(context: ShellContext(environment: [:]))
    }

    @Test("log show with no options spawns the tool in the simulator")
    func showDefaults() {
        let command = Self.simctl().logShow(device: "UDID").command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == ["simctl", "spawn", "UDID", "log", "show"])
    }

    @Test("log show renders every option in a fixed order")
    func showAllOptions() {
        let options = SimctlLogShowOptions(
            last: .minutes(5), start: Date(timeIntervalSince1970: 1_766_000_000.9), end: Date(timeIntervalSince1970: 1_766_000_600),
            style: .ndjson, predicate: "subsystem == \"com.example.app\"", process: "ExampleApp", info: true, debug: true, signpost: true)
        let arguments = Self.simctl().logShow(device: "booted", options: options).command().arguments
        #expect(
            arguments == [
                "simctl", "spawn", "booted", "log", "show", "--last", "5m", "--start", "@1766000000", "--end", "@1766000600",
                "--style", "ndjson", "--predicate", "subsystem == \"com.example.app\"", "--process", "ExampleApp",
                "--info", "--debug", "--signpost",
            ])
    }

    @Test("A false toggle renders the --no- form and nil omits it")
    func showToggles() {
        let arguments = SimctlCommand.logShow(device: "U", options: SimctlLogShowOptions(info: false, debug: nil, signpost: false))
            .arguments
        #expect(arguments == ["spawn", "U", "log", "show", "--no-info", "--no-signpost"])
    }

    @Test(
        "Durations render with their unit",
        arguments: [
            (SimctlLogDuration.seconds(30), "30s"), (.minutes(2), "2m"), (.hours(1), "1h"), (.days(3), "3d"), (.sinceBoot, "boot"),
        ])
    func durations(duration: SimctlLogDuration, expected: String) {
        let arguments = SimctlCommand.logShow(device: "U", options: SimctlLogShowOptions(last: duration)).arguments
        #expect(arguments == ["spawn", "U", "log", "show", "--last", expected])
    }

    @Test("Every style renders its raw value", arguments: SimctlLogStyle.allCases)
    func styles(style: SimctlLogStyle) {
        let arguments = SimctlCommand.logShow(device: "U", options: SimctlLogShowOptions(style: style)).arguments
        #expect(arguments == ["spawn", "U", "log", "show", "--style", style.rawValue])
    }

    @Test("A predicate stays one argument")
    func predicateIsOneArgument() {
        let predicate = "eventMessage CONTAINS \"a b\" AND messageType == 'Error'"
        let arguments = SimctlCommand.logShow(device: "U", options: SimctlLogShowOptions(predicate: predicate)).arguments
        #expect(arguments == ["spawn", "U", "log", "show", "--predicate", predicate])
    }

    @Test("log stream renders its options")
    func streamOptions() {
        let options = SimctlLogStreamOptions(
            level: .debug, style: .compact, predicate: "category == \"ui\"", process: "123", eventType: .log, signpost: true)
        let arguments = Self.simctl().logStream(device: "U", options: options).command().arguments
        #expect(
            arguments == [
                "simctl", "spawn", "U", "log", "stream", "--level", "debug", "--style", "compact", "--predicate", "category == \"ui\"",
                "--process", "123", "--type", "log", "--signpost",
            ])
        #expect(SimctlCommand.logStream(device: "U").arguments == ["spawn", "U", "log", "stream"])
        #expect(SimctlLogStreamOptions(signpost: false).arguments == ["--no-signpost"])
        #expect(SimctlLogStreamOptions().arguments.isEmpty)
        #expect(SimctlLogShowOptions().arguments.isEmpty)
    }

    @Test("Selecting log show replaces the previous operation")
    func replacesOperation() {
        let arguments = Self.simctl().boot(device: "U").trailingArguments(["-x"]).logShow(device: "U").command().arguments
        #expect(arguments == ["simctl", "spawn", "U", "log", "show"])
    }
}

@Suite("Simctl log result")
struct SimctlLogResultTests {
    private static let jsonArray = """
        [
          {"timestamp": "2026-12-19 10:15:30.123456+0000", "eventMessage": "launched", "messageType": "Default",
           "eventType": "logEvent", "subsystem": "com.example.app", "category": "lifecycle",
           "processImagePath": "/Applications/Example.app/Example", "processID": 412, "extra": {"ignored": true}},
          {"eventMessage": "bare"}
        ]
        """

    @Test("A json result decodes events and ignores unknown fields")
    func decodesJSON() throws {
        let entries = try SimctlLogResult(style: .json, text: Self.jsonArray).entries()
        #expect(entries.count == 2)
        #expect(entries[0].eventMessage == "launched")
        #expect(entries[0].subsystem == "com.example.app")
        #expect(entries[0].processID == 412)
        #expect(entries[1].subsystem == nil)
    }

    @Test("An ndjson result decodes one event per line and skips blank lines")
    func decodesNDJSON() throws {
        let text = "{\"eventMessage\":\"one\"}\n\n{\"eventMessage\":\"two\",\"processID\":7}\n"
        let entries = try SimctlLogResult(style: .ndjson, text: text).entries()
        #expect(entries.map(\.eventMessage) == ["one", "two"])
    }

    @Test("Empty output is an empty list")
    func emptyOutput() throws {
        #expect(try SimctlLogResult(style: .json, text: "  \n").entries().isEmpty)
        #expect(try SimctlLogResult(style: .ndjson, text: "").entries().isEmpty)
    }

    @Test("Malformed output reports where it failed")
    func malformed() {
        #expect(throws: SimctlLogParseError.malformedDocument) { try SimctlLogResult(style: .json, text: "{\"a\":1}").entries() }
        #expect(throws: SimctlLogParseError.malformedLine(2)) {
            try SimctlLogResult(style: .ndjson, text: "{\"eventMessage\":\"ok\"}\nnot json").entries()
        }
    }

    @Test("Unstructured styles cannot be decoded")
    func unstructured() {
        #expect(throws: SimctlLogParseError.unstructuredStyle(.compact)) { try SimctlLogResult(style: .compact, text: "x").entries() }
        #expect(throws: SimctlLogParseError.unstructuredStyle(nil)) { try SimctlLogResult(style: nil, text: "x").entries() }
    }

    @Test("lines drops empty lines")
    func lines() {
        #expect(SimctlLogResult(style: .compact, text: "a\n\nb\n").lines == ["a", "b"])
    }

    @Test("readLog runs the built command and wraps stdout")
    func readLogRunsThroughExecutor() async throws {
        let mock = MockExecutor(stdout: "{\"eventMessage\":\"hello\"}\n")
        let result = try await Simctl(context: ShellContext(executor: mock, environment: [:]))
            .readLog(device: "UDID", options: SimctlLogShowOptions(last: .seconds(10), style: .ndjson))
        #expect(try result.entries().map(\.eventMessage) == ["hello"])
        #expect(
            mock.recordedCommands.map(\.arguments) == [["simctl", "spawn", "UDID", "log", "show", "--last", "10s", "--style", "ndjson"]])
    }

    @Test("readLog propagates a failing exit")
    func readLogFailure() async {
        let mock = MockExecutor(stubs: [.init("xcrun", returning: ShellOutput(stderr: "boom", exitCode: 1))])
        await #expect(throws: ShellError.self) {
            try await Simctl(context: ShellContext(executor: mock, environment: [:])).readLog(device: "UDID")
        }
    }
}
