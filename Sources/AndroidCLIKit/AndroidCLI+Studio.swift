import Foundation
internal import WrapperSupport

// MARK: - Android Studio integration commands
//
// These talk to a running Android Studio instance. `pid` selects the Studio process when several
// are running; `project` selects the open project by name or path.

extension AndroidCLI {

    /// `android studio check` — Report the running Android Studio instances.
    public func studioCheck() -> Self {
        operation(["studio", "check"])
    }

    /// `android studio analyze-file [options] <path>` — Report Studio inspections for one file.
    public func studioAnalyzeFile(path: String, pid: Int? = nil, project: String? = nil) -> Self {
        operation(studioArguments(command: "analyze-file", pid: pid, project: project) + [path])
    }

    /// `android studio find-declaration [options] <symbol>` — Resolve where a symbol is declared.
    ///
    /// - Parameters:
    ///   - symbol: The symbol to resolve.
    ///   - contextFile: Pass `--context-file` with a file that references the symbol.
    ///   - short: Pass `--short` to print only the locations.
    ///   - pid: Pass `--pid` with the Studio process to query.
    ///   - project: Pass `--project` with the open project's name or path.
    public func studioFindDeclaration(
        symbol: String,
        contextFile: String? = nil,
        short: Bool = false,
        pid: Int? = nil,
        project: String? = nil
    ) -> Self {
        studioSymbolOperation("find-declaration", symbol: symbol, contextFile: contextFile, short: short, pid: pid, project: project)
    }

    /// `android studio find-usages [options] <symbol>` — List usages of a symbol across the project.
    ///
    /// The parameters match ``studioFindDeclaration(symbol:contextFile:short:pid:project:)``.
    public func studioFindUsages(
        symbol: String,
        contextFile: String? = nil,
        short: Bool = false,
        pid: Int? = nil,
        project: String? = nil
    ) -> Self {
        studioSymbolOperation("find-usages", symbol: symbol, contextFile: contextFile, short: short, pid: pid, project: project)
    }

    /// `android studio open-file [options] <path>` — Open a file in the Studio editor.
    public func studioOpenFile(path: String, pid: Int? = nil, project: String? = nil) -> Self {
        operation(studioArguments(command: "open-file", pid: pid, project: project) + [path])
    }

    /// `android studio render-compose-preview [options] <path> <composable>` — Render a `@Preview`
    /// composable to an image.
    ///
    /// - Parameters:
    ///   - path: The source file that declares the preview.
    ///   - composable: The preview function's name.
    ///   - outputImageFile: Pass `--output-image-file` with the image file to write.
    ///   - printSemantics: Pass `--print-semantics` to print the semantics tree.
    ///   - pid: Pass `--pid` with the Studio process to query.
    ///   - project: Pass `--project` with the open project's name or path.
    public func studioRenderComposePreview(
        path: String,
        composable: String,
        outputImageFile: String? = nil,
        printSemantics: Bool = false,
        pid: Int? = nil,
        project: String? = nil
    ) -> Self {
        var args = ArgumentList(studioArguments(command: "render-compose-preview", pid: pid, project: project))
        args.flag("--print-semantics", printSemantics)
        args.equalsOption("--output-image-file", outputImageFile)
        args.append(contentsOf: [path, composable])
        return operation(args.arguments)
    }

    /// `android studio version-lookup [options] <artifact>…` — Look up the latest versions of Maven
    /// artifacts (e.g. `androidx.compose.ui:ui`), Android versions, and SDK tools.
    public func studioVersionLookup(artifacts: [String], pid: Int? = nil, project: String? = nil) -> Self {
        operation(studioArguments(command: "version-lookup", pid: pid, project: project) + artifacts)
    }

    private func studioSymbolOperation(
        _ command: String,
        symbol: String,
        contextFile: String?,
        short: Bool,
        pid: Int?,
        project: String?
    ) -> Self {
        var args = ArgumentList(studioArguments(command: command, pid: pid, project: project))
        args.flag("--short", short)
        args.equalsOption("--context-file", contextFile)
        args.append(symbol)
        return operation(args.arguments)
    }

    private func studioArguments(command: String, pid: Int?, project: String?) -> [String] {
        var args = ArgumentList(["studio", command])
        args.equalsOption("--pid", pid)
        args.equalsOption("--project", project)
        return args.arguments
    }
}
