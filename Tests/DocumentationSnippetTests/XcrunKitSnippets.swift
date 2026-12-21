import Foundation
import LLVMCovKit
import SwiftyShell
import XcrunKit

/// Compiles the Swift samples in XcrunKit's DocC catalog and doc comments. Never called.
enum XcrunKitSnippets {
    /// A sample in `Sources/XcrunKit/Agvtool.swift`.
    static func agvtoolSample1(shell: ShellContext) async throws {
        let build = try await Agvtool(context: shell).whatVersion(terse: true).workingDirectory("App").run().stdout
        _ = build
    }

    /// A sample in `Sources/XcrunKit/Simctl.swift`.
    static func simctlSample1(shell: ShellContext, udid: String) async throws {
        let boot = try await Simctl(context: shell).boot(device: udid).run()
        let launch = try await Simctl(context: shell)
            .launch(device: "booted", bundleID: "com.example.app", environment: ["MODE": "test"])
            .run()
        _ = boot
        _ = launch
    }

    /// A sample in `Sources/XcrunKit/XCResultTool.swift`.
    static func xcResultToolSample1(shell: ShellContext) async throws {
        let summary = try await XCResultTool(context: shell).testResultsSummary(path: "build/tests.xcresult", compact: true).run()
        _ = summary
    }

    /// A sample in `Sources/XcrunKit/Xccov.swift`.
    static func xccovSample1(shell: ShellContext) async throws {
        let report = try await Xccov(context: shell).viewReport(.resultBundle("build/tests.xcresult"), json: true).run()
        _ = report
    }

    /// A sample in `Sources/XcrunKit/Xcrun.swift`.
    static func xcrunSample1(shell: ShellContext) async throws {
        let path = try await Xcrun(context: shell).find("simctl").run().stdout
        let sdk = try await Xcrun(context: shell).option(.sdk("iphoneos")).showSDKPath().run().stdout
        _ = path
        _ = sdk
    }

    /// A sample in `Sources/XcrunKit/XcrunKit.docc/XcrunKit.md`.
    static func xcrunKitCatalogSample1(shell: ShellContext, simctlPath: String) async throws {
        let launch = Simctl(context: shell)
            .launch(
                device: "booted", bundleID: "com.example.app",
                arguments: ["-ui-test"], environment: ["MODE": "test"], terminateRunning: true
            )

        let set = Simctl(context: shell, launcher: .direct(path: simctlPath))
            .deviceSet("/tmp/ExampleDevices")
            .list(.devices, json: true)
        _ = launch
        _ = set
    }

    /// A sample in `Sources/XcrunKit/XcrunKit.docc/XcrunKit.md`.
    static func xcrunKitCatalogSample2(shell: ShellContext) async throws {
        let result = try await Simctl(context: shell)
            .timeout(.seconds(30))
            .readLog(
                device: "booted",
                options: SimctlLogShowOptions(last: .minutes(5), style: .ndjson, predicate: "subsystem == \"com.example.app\"")
            )
        let entries = try result.entries()
        _ = result
        _ = entries
    }

    /// A sample in `Sources/XcrunKit/XcrunLauncher.swift`.
    static func xcrunLauncherSample1(shell: ShellContext, simctlPath: String) async throws {
        // `xcrun simctl list`: xcrun finds simctl in the selected Xcode.
        let throughXcrun = Simctl(context: shell).list()

        // `/path/to/simctl list`: no xcrun lookup on every call.
        let direct = Simctl(context: shell, launcher: .direct(path: simctlPath)).list()

        // `llvm-cov report …` on a host without xcrun, such as Linux.
        let linux = LLVMCov(context: shell, launcher: .direct(path: "llvm-cov"))
        _ = throughXcrun
        _ = direct
        _ = linux
    }

    /// A sample in `Sources/XcrunKit/Agvtool.swift`.
    static func agvtoolSample2(shell: ShellContext) async throws {
        let build = try await Agvtool(context: shell).whatVersion(terse: true).workingDirectory("App").run().stdout

        let bump = Agvtool(context: shell).scm(.disabled).nextVersion(all: true)
        // bump.command().arguments == ["agvtool", "-noscm", "next-version", "-all"]
        _ = build
        _ = bump
    }

    /// A sample in `Sources/XcrunKit/Xccov.swift`.
    static func xccovSample2(shell: ShellContext) async throws {
        let report = try await Xccov(context: shell).viewReport(.resultBundle("build/tests.xcresult"), json: true).run()

        let merged = Xccov(context: shell).viewReport(.file("merged.xccovreport"), scope: .onlyTargets)
        _ = merged
        _ = report
    }

    /// A sample in `Sources/XcrunKit/XCResultTool.swift`.
    static func xcResultToolSample2(shell: ShellContext) async throws {
        let summary = try await XCResultTool(context: shell).testResultsSummary(path: "build/tests.xcresult", compact: true).run()

        let pinned = XCResultTool(context: shell)
            .schemaVersion("0.5.0")
            .testResultsTests(path: "build/tests.xcresult", compact: true)
        _ = pinned
        _ = summary
    }
}
