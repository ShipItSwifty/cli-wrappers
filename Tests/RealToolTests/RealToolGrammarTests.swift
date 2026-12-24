import AndroidCLIKit
import FlutterKit
import Foundation
import JavaCLIKit
import NodeCLIKit
import SwiftyShell
import Testing
import XcodeGenKit

/// Whether `CLI_GRAMMAR_TESTS=1` is set and `tool` is on `PATH`.
private func isEnabled(_ tool: String) -> Bool {
    guard ProcessInfo.processInfo.environment["CLI_GRAMMAR_TESTS"] == "1" else { return false }
    return ShellContext.defaultSearchPaths.contains { FileManager.default.isExecutableFile(atPath: "\($0)/\(tool)") }
}

/// Whether the `android` on `PATH` is the Android CLI. The SDK's retired `tools/android` has the same
/// name, and does not print a version.
private func isAndroidCLIEnabled() async -> Bool {
    guard isEnabled("android"), let result = try? await output(of: AndroidCLI(searchesAndroidSDK: false).version()) else { return false }
    return result.exitCode == 0 && result.text.first?.isNumber == true
}

/// Runs `body` with an empty directory that is removed afterwards.
private func withScratchDirectory(_ body: (URL) async throws -> Void) async throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: "cli-grammar-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    try await body(directory)
}

/// The output of a run whatever its exit status.
private func output(of family: some RunnableCommandFamily) async throws -> (exitCode: Int32, text: String) {
    do {
        let output = try await family.timeout(.seconds(120)).run()
        return (output.exitCode, output.stdout + output.stderr)
    } catch ShellError.exitFailure(_, let output) {
        return (output.exitCode, output.stdout + output.stderr)
    }
}

/// Feeds wrapper argv to the installed tools, in forms that change nothing outside a scratch
/// directory. Set `CLI_GRAMMAR_TESTS=1` to enable; a tool that is not on `PATH` is skipped.
@Suite("Real tool grammar", .serialized)
struct RealToolGrammarTests {
    @Test("android reads a dash-leading name as the device", .enabled { await isAndroidCLIEnabled() })
    func android() async throws {
        let android = AndroidCLI(searchesAndroidSDK: false)
        // `--help` keeps the command from acting; the operand is still parsed.
        for (command, family) in [
            ("create", android.emulatorCreate(profile: "-odd")),
            ("start", android.emulatorStart(device: "-odd", cold: true)),
            ("stop", android.emulatorStop(device: "-odd")),
            ("remove", android.emulatorRemove(device: "-odd", force: true)),
        ] {
            let result = try await output(of: family.trailingArguments(["--help"]))
            #expect(result.text.contains("Usage: android emulator \(command)"), "\(result.text)")
            #expect(!result.text.contains("Unrecognized option"), "\(result.text)")
        }
    }

    @Test("flutter create reads a dash-leading path as the project", .enabled(if: isEnabled("flutter")))
    func flutter() async throws {
        try await withScratchDirectory { directory in
            // Not a valid package name, so Flutter stops before it creates anything.
            let result = try await output(
                of: Flutter().create("-odd dir", pub: false, offline: true).workingDirectory(directory.path))
            #expect(result.text.contains("not a valid Dart package name"), "\(result.text)")
        }
    }

    @Test("flutter test reads a dash-leading path as a test file", .enabled(if: isEnabled("flutter")))
    func flutterTest() async throws {
        try await withScratchDirectory { directory in
            // Without the `flutter_test` dependency Flutter stops after it has parsed the arguments.
            try "name: example\nenvironment:\n  sdk: ^3.0.0\n"
                .write(to: directory.appending(path: "pubspec.yaml"), atomically: true, encoding: .utf8)
            let result = try await output(of: Flutter().test(paths: ["-odd_test.dart"], pub: false).workingDirectory(directory.path))
            #expect(result.text.contains("flutter_test"), "\(result.text)")
            #expect(!result.text.contains("Could not find an option"), "\(result.text)")
        }
    }

    @Test("xcodegen reads dash-leading paths as values", .enabled(if: isEnabled("xcodegen")))
    func xcodegen() async throws {
        try await withScratchDirectory { directory in
            try "name: Example\n".write(to: directory.appending(path: "-spec.yml"), atomically: true, encoding: .utf8)
            // xcodegen does not create the output directory.
            try FileManager.default.createDirectory(at: directory.appending(path: "-out"), withIntermediateDirectories: false)
            let xcodegen = XcodeGen().spec("-spec.yml").workingDirectory(directory.path)
            let generated = try await output(of: xcodegen.generate(project: "-out", useCache: true, cachePath: "-cache"))
            #expect(generated.exitCode == 0, "\(generated.text)")
            let dumped = try await output(of: xcodegen.dump(type: .json, file: "-dump.json"))
            #expect(dumped.exitCode == 0, "\(dumped.text)")
            for path in ["-out/Example.xcodeproj", "-cache", "-dump.json"] {
                #expect(FileManager.default.fileExists(atPath: directory.appending(path: path).path), "\(path)")
            }
        }
    }

    @Test("jest takes every option, dash-leading values included", .enabled(if: isEnabled("jest")))
    func jest() async throws {
        try await withScratchDirectory { directory in
            try #"{"name": "example"}"#.write(to: directory.appending(path: "package.json"), atomically: true, encoding: .utf8)
            for file in ["-dash.test.js", "other.test.js"] {
                try #"test("-dash name", () => {}); test("second", () => {})"#
                    .write(to: directory.appending(path: file), atomically: true, encoding: .utf8)
            }
            let options: [JestOption] = [
                .json, .outputFile("-report.json"), .testNamePattern("-dash name"), .runTestsByPath(["-dash.test.js"]),
            ]
            let result = try await output(
                of: NpxCLI(executablePath: "jest").custom(options.flatMap(\.arguments)).workingDirectory(directory.path))
            #expect(result.exitCode == 0, "\(result.text)")
            let report = try #require(
                try JSONSerialization.jsonObject(with: Data(contentsOf: directory.appending(path: "-report.json"))) as? [String: Any])
            // One of the two files ran, and one of its two tests matched the pattern.
            #expect(report["numTotalTestSuites"] as? Int == 1)
            #expect(report["numPassedTests"] as? Int == 1)
            #expect(report["numPendingTests"] as? Int == 1)
        }
    }

    @Test("A failing keytool run does not print the password", .enabled(if: isEnabled("keytool")))
    func keytool() async throws {
        try await withScratchDirectory { directory in
            let list = KeytoolCLI().list(keystorePath: "missing.jks", storePassword: .plain("hunter2-EXAMPLE"))
                .workingDirectory(directory.path)
            let error = try await #require(throws: ShellError.self) { try await list.run() }
            #expect(!"\(error)".contains("hunter2-EXAMPLE"))
            #expect("\(error)".contains("-storepass '<redacted>'"))
        }
    }
}
