import SwiftyShell
import XcodeProjCLIKit

enum XcodeProjCLIKitSnippets {
    static func settingSample(shell: ShellContext) async throws {
        _ = try await XcodeProjCLI(context: shell)
            .project("/tmp/ExampleApp/ExampleApp.xcodeproj")
            .settingSet("SWIFT_VERSION", value: .string("6.0"), target: "ExampleApp")
            .run()
    }

    static func catalogSample(shell: ShellContext) {
        let set = XcodeProjCLI(context: shell)
            .project("/tmp/ExampleApp/ExampleApp.xcodeproj")
            .settingSet("OTHER_LDFLAGS", value: .list(["-ObjC", "-lz"]), target: "ExampleApp")
        _ = set
    }
}
