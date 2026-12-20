import Testing

@testable import WrapperSupport

@Suite("AndroidSDK")
struct AndroidSDKTests {
    @Test("Prefers ANDROID_HOME, then ANDROID_SDK_ROOT, then the first existing relative path")
    func resolution() {
        let existing: Set<String> = ["/root/tools/bin/avdmanager", "/home/cmdline-tools/latest/bin/avdmanager"]
        let paths = ["cmdline-tools/latest/bin/avdmanager", "tools/bin/avdmanager"]
        #expect(
            AndroidSDK.executable(paths, fallback: "avdmanager", environment: ["ANDROID_SDK_ROOT": "/root"], fileExists: existing.contains)
                == "/root/tools/bin/avdmanager")
        #expect(
            AndroidSDK.executable(
                paths, fallback: "avdmanager", environment: ["ANDROID_HOME": "/home", "ANDROID_SDK_ROOT": "/root"],
                fileExists: existing.contains
            ) == "/home/cmdline-tools/latest/bin/avdmanager")
        #expect(
            AndroidSDK.executable(paths, fallback: "avdmanager", environment: ["ANDROID_HOME": ""], fileExists: existing.contains)
                == "avdmanager")
    }

    @Test("Only the bare tool name is looked up in the SDK")
    func resolveExecutablePath() {
        let environment = ["ANDROID_HOME": "/sdk"]
        let exists: (String) -> Bool = { $0 == "/sdk/platform-tools/adb" }
        #expect(
            AndroidSDK.resolve("adb", tool: "adb", relativePaths: ["platform-tools/adb"], environment: environment, fileExists: exists)
                == "/sdk/platform-tools/adb")
        #expect(
            AndroidSDK.resolve("/opt/adb", tool: "adb", relativePaths: ["platform-tools/adb"], environment: environment, fileExists: exists)
                == "/opt/adb")
        #expect(
            AndroidSDK.resolve(
                "adb-wrapper", tool: "adb", relativePaths: ["platform-tools/adb"], environment: environment, fileExists: exists)
                == "adb-wrapper")
        #expect(
            AndroidSDK.resolve("adb", tool: "adb", relativePaths: ["platform-tools/adb"], environment: [:], fileExists: exists) == "adb")
    }
}
