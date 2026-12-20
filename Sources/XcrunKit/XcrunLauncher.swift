/// How a tool that ships inside Xcode is started.
///
/// `Simctl`, `XCResultTool`, `Xccov`, and `Agvtool` in this module take one, as do `LLVMCov` in
/// `LLVMCovKit` and `DeviceCtl` in `DeviceCtlKit`.
///
/// ```swift
/// // `xcrun simctl list`: xcrun finds simctl in the selected Xcode.
/// let throughXcrun = Simctl(context: shell).list()
///
/// // `/path/to/simctl list`: no xcrun lookup on every call.
/// let direct = Simctl(context: shell, launcher: .direct(path: simctlPath)).list()
///
/// // `llvm-cov report …` on a host without xcrun, such as Linux.
/// let linux = LLVMCov(context: shell, launcher: .direct(path: "llvm-cov"))
/// ```
public enum XcrunLauncher: Sendable, Equatable, Hashable {
    /// Runs `<path> <tool> …`: `xcrun` locates the tool in the selected Xcode on every call.
    ///
    /// - Parameter path: The `xcrun` executable, resolved through `PATH` when it has no slash.
    case xcrun(path: String = "xcrun")

    /// Runs the tool's own executable, skipping `xcrun`.
    ///
    /// - Parameter path: The tool's executable, resolved through `PATH` when it has no slash. Find
    ///   it once with `xcrun --find <tool>`.
    case direct(path: String)

    /// The executable to launch.
    package var executable: String {
        switch self {
        case .xcrun(let path), .direct(let path): path
        }
    }

    /// The arguments that precede the tool's own, given the tool's `xcrun` name.
    package func prefix(tool: String) -> [String] {
        switch self {
        case .xcrun: [tool]
        case .direct: []
        }
    }
}
