// swift-tools-version: 6.2

import PackageDescription

let swiftyShell: Target.Dependency = .product(name: "SwiftyShell", package: "SwiftyShell")

/// One library per wrapped command-line tool. Every wrapper depends on SwiftyShell and the internal
/// `WrapperSupport` target, and the tools that run through `xcrun` also depend on `XcrunKit`, so a
/// client imports exactly the tools it drives.
let wrappers: [(name: String, dependencies: [Target.Dependency])] = [
    // Apple
    ("XcodeBuildKit", []),
    ("XcrunKit", []),
    // Every wrapper that lists XcrunKit below takes the `XcrunLauncher` that XcrunKit declares.
    ("LLVMCovKit", ["XcrunKit"]),
    ("LLVMProfdataKit", ["XcrunKit"]),
    ("LLDBDAPKit", ["XcrunKit"]),
    ("DeviceCtlKit", ["XcrunKit"]),
    ("XcodeMCPKit", ["XcrunKit"]),
    ("XcodeGenKit", []),
    ("XcodeProjCLIKit", ["XcrunKit"]),
    ("TuistCLIKit", []),
    ("CocoaPodsKit", []),
    ("PlutilKit", []),
    ("AltoolKit", ["XcrunKit"]),
    ("SecurityKit", []),
    ("CodesignKit", []),
    ("NotaryToolKit", ["XcrunKit"]),
    ("StaplerKit", ["XcrunKit"]),
    ("XCSigningToolKit", ["XcrunKit"]),
    ("IProxyKit", []),
    ("XCTraceKit", ["XcrunKit"]),
    ("XCStringsToolKit", ["XcrunKit"]),
    ("SwiftLintKit", []),
    // Android
    ("GradleKit", []),
    ("AdbKit", []),
    ("EmulatorKit", []),
    ("AVDManagerKit", []),
    ("SDKManagerKit", []),
    ("BundletoolKit", []),
    ("AndroidCLIKit", []),
    ("ApkAnalyzerKit", []),
    ("ApkSignerKit", []),
    ("ZipalignKit", []),
    ("AAPT2Kit", []),
    // Cross-platform
    ("FlutterKit", []),
    ("ReactNativeKit", []),
    ("SwiftPMKit", []),
    ("BazelKit", []),
    ("FastlaneKit", []),
    ("GitCLIKit", []),
    ("JavaCLIKit", []),
    ("NodeCLIKit", []),
]

/// `swift-docc-plugin` (and its SymbolKit dependency) is only needed to build the documentation
/// site, so it is declared only when `docs.yml` or a local docs build sets `CLI_WRAPPERS_DOCS`.
/// Consumers resolve and clone neither.
var dependencies: [Package.Dependency] = [
    .package(url: "https://github.com/maniramezan/SwiftyShell.git", from: "0.7.0")
]
if Context.environment["CLI_WRAPPERS_DOCS"] != nil {
    dependencies.append(.package(url: "https://github.com/swiftlang/swift-docc-plugin", from: "1.5.0"))
}

let package = Package(
    name: "CLIWrappers",
    platforms: [.macOS(.v15)],
    products: wrappers.map { .library(name: $0.name, targets: [$0.name]) }
        // Transport-free JSON-RPC and MCP value types; not a tool wrapper, so no dependencies.
        + [.library(name: "XcodeMCPProtocol", targets: ["XcodeMCPProtocol"])],
    dependencies: dependencies,
    targets: [
        .target(name: "WrapperSupport", dependencies: [swiftyShell]),
        .target(name: "XcodeMCPProtocol"),
    ]
        + wrappers.map { .target(name: $0.name, dependencies: $0.dependencies + ["WrapperSupport", swiftyShell]) }
        + [
            // One test target keeps a single build and link step; each tool's tests stay in
            // `Tests/<Tool>KitTests/`.
            .testTarget(
                name: "CLIWrappersTests",
                dependencies: ["WrapperSupport", "XcodeMCPProtocol", swiftyShell] + wrappers.map { .target(name: $0.name) },
                path: "Tests"
            )
        ],
    swiftLanguageModes: [.v6]
)
