import Foundation
import FrameitKit
import SwiftyShell

/// Compiles the Swift samples in FrameitKit's DocC catalog and doc comments. Never called.
enum FrameitKitSnippets {
    /// A sample in `Sources/FrameitKit/FrameitKit.docc/FrameitKit.md`.
    static func frameitKitCatalogSample1(shell: ShellContext) async throws {
        let framed = try await Frameit(context: shell)
            .render(path: "screenshots/raw", output: "screenshots/framed")
            .run()
        _ = framed
    }
}
