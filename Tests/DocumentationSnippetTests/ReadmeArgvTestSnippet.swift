import SwiftyShell
import Testing
import XcrunKit

@Test func launchesWithEnvironment() {
    let command = Simctl(context: ShellContext(environment: [:]))
        .launch(device: "booted", bundleID: "com.example.app", environment: ["MODE": "test"])
        .command()

    #expect(command.arguments == ["simctl", "launch", "booted", "com.example.app"])
    #expect(command.environmentOverrides == ["SIMCTL_CHILD_MODE": "test"])
}
