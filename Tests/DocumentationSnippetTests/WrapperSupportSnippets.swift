import DeviceCtlKit
import Foundation
import SwiftyShell
import WrapperSupport

/// Compiles the Swift samples in WrapperSupport's DocC catalog and doc comments. Never called.
enum WrapperSupportSnippets {
    /// A sample in `Sources/WrapperSupport/Arguments.swift`.
    static func argumentsSample1(username: String?, recurse: Bool?, filter: DeviceCtlFilterOptions) async throws -> [String] {
        var args = ArgumentList(["device", "info", "files"])
        args.option("--username", username)
        args.toggle("recurse", recurse)
        args.append(contentsOf: filter.arguments)
        return args.arguments
    }
}
