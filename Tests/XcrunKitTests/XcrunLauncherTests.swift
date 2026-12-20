import Testing

@testable import XcrunKit

@Suite("XcrunLauncher")
struct XcrunLauncherTests {
    @Test("xcrun hosts the tool by name")
    func hosted() {
        #expect(XcrunLauncher.xcrun().executable == "xcrun")
        #expect(XcrunLauncher.xcrun().prefix(tool: "simctl") == ["simctl"])
        #expect(XcrunLauncher.xcrun(path: "/usr/bin/xcrun").executable == "/usr/bin/xcrun")
    }

    @Test("A direct launcher runs the tool's own executable")
    func direct() {
        #expect(XcrunLauncher.direct(path: "/tools/simctl").executable == "/tools/simctl")
        #expect(XcrunLauncher.direct(path: "/tools/simctl").prefix(tool: "simctl").isEmpty)
    }

    @Test("Launchers compare by case and path")
    func equality() {
        #expect(XcrunLauncher.xcrun() == .xcrun(path: "xcrun"))
        #expect(XcrunLauncher.xcrun() != .direct(path: "xcrun"))
        #expect(Set([XcrunLauncher.xcrun(), .xcrun(), .direct(path: "a")]).count == 2)
    }
}
