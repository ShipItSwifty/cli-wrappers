internal import WrapperSupport

extension XcodeProjCLI {
    // MARK: - target

    /// `xcodeproj target list`: every target with its product type.
    public func targetList() -> Self {
        select(["target", "list"])
    }

    /// `xcodeproj target info --target <target>`: a target's product type, dependencies, and numbered
    /// build phases. The phase numbers are the 1-based indexes the `phase…` operations take.
    ///
    /// - Parameter target: The target name.
    public func targetInfo(_ target: String) -> Self {
        select(["target", "info"], ["--target=\(target)"])
    }

    /// **Mutating**: `xcodeproj target add --product-type <type> <name>`: adds a target with no build
    /// phases. `xcodeproj` sets `PRODUCT_NAME`, and `GENERATE_INFOPLIST_FILE` for bundle-like
    /// product types, and nothing else.
    ///
    /// - Parameters:
    ///   - name: The new target's name.
    ///   - productType: A short product type name or a full `com.apple.product-type.*` identifier.
    public func targetAdd(_ name: String, productType: XcodeProjProductType) -> Self {
        select(["target", "add"], ["--product-type=\(productType.rawValue)"], positionals: [name])
    }

    /// **Mutating**: `xcodeproj target add-aggregate <name>`: adds an aggregate target, which groups
    /// dependencies and builds no product.
    ///
    /// - Parameter name: The new target's name.
    public func targetAddAggregate(_ name: String) -> Self {
        select(["target", "add-aggregate"], positionals: [name])
    }

    /// **Mutating**: `xcodeproj target remove <target>`. Rejected while another target depends on it.
    ///
    /// - Parameter target: The target name.
    public func targetRemove(_ target: String) -> Self {
        select(["target", "remove"], positionals: [target])
    }

    /// **Mutating**: `xcodeproj target add-dependency <target> <dependency>`: builds `dependency`
    /// before `target`. Rejected for a self-dependency, a duplicate, or a cycle.
    ///
    /// - Parameters:
    ///   - target: The target that gains the dependency.
    ///   - dependency: The target to build first, in the same project.
    public func targetAddDependency(_ target: String, dependency: String) -> Self {
        select(["target", "add-dependency"], positionals: [target, dependency])
    }

    /// **Mutating**: `xcodeproj target remove-dependency <target> <dependency>`. Rejected when no such
    /// dependency exists.
    ///
    /// - Parameters:
    ///   - target: The target to remove the dependency from.
    ///   - dependency: The dependency to remove.
    public func targetRemoveDependency(_ target: String, dependency: String) -> Self {
        select(["target", "remove-dependency"], positionals: [target, dependency])
    }

    // MARK: - target phase

    /// `xcodeproj target phase info --target <target> <index>`: kind-specific detail for one build
    /// phase.
    ///
    /// - Parameters:
    ///   - target: The target name.
    ///   - index: The 1-based phase index ``targetInfo(_:)`` prints. It is a live position, so read it
    ///     again after any change to the target's phases.
    public func phaseInfo(target: String, index: Int) -> Self {
        select(["target", "phase", "info"], ["--target=\(target)"], positionals: [String(index)])
    }

    /// **Mutating**: `xcodeproj target phase add --target <target> [<position>] <kind>`: adds a build
    /// phase that has no per-phase configuration. Rejected for an aggregate target.
    ///
    /// - Parameters:
    ///   - target: The target name.
    ///   - kind: The phase kind.
    ///   - position: Where to insert it; `nil` appends it.
    public func phaseAdd(target: String, kind: XcodeProjPhaseKind, position: XcodeProjPhasePosition? = nil) -> Self {
        var flags = ArgumentList(["--target=\(target)"])
        flags.append(contentsOf: position?.arguments ?? [])
        return select(["target", "phase", "add"], flags.arguments, positionals: [kind.rawValue])
    }

    /// **Mutating**: `xcodeproj target phase add-script --target <target> --script <script> […]`: adds
    /// a Run Script build phase.
    ///
    /// - Parameters:
    ///   - target: The target name.
    ///   - script: The script body, or a file to read it from.
    ///   - name: The phase name Xcode shows (`--name`); `nil` keeps `Run Script`.
    ///   - shell: The interpreter (`--shell`); `nil` keeps the system default, normally `/bin/sh`.
    ///   - inputs: Input file paths, one `--input` each.
    ///   - outputs: Output file paths, one `--output` each.
    ///   - inputFileLists: Input file list paths, one `--input-file-list` each.
    ///   - outputFileLists: Output file list paths, one `--output-file-list` each.
    ///   - runOnlyWhenInstalling: Run the phase only in install builds (`--run-only-when-installing`).
    ///   - echoEnvVars: `true` or `false` passes `--echo-env-vars` or `--no-echo-env-vars`; `nil` leaves
    ///     the tool's default, which echoes the build environment to the log.
    ///   - position: Where to insert it; `nil` appends it.
    public func phaseAddScript(
        target: String,
        script: XcodeProjScript,
        name: String? = nil,
        shell: String? = nil,
        inputs: [String] = [],
        outputs: [String] = [],
        inputFileLists: [String] = [],
        outputFileLists: [String] = [],
        runOnlyWhenInstalling: Bool = false,
        echoEnvVars: Bool? = nil,
        position: XcodeProjPhasePosition? = nil
    ) -> Self {
        var flags = ArgumentList(["--target=\(target)"])
        flags.attach("--script", script.argumentValue)
        flags.attach("--name", name)
        flags.attach("--shell", shell)
        flags.attachEach("--input", inputs)
        flags.attachEach("--output", outputs)
        flags.attachEach("--input-file-list", inputFileLists)
        flags.attachEach("--output-file-list", outputFileLists)
        flags.flag("--run-only-when-installing", runOnlyWhenInstalling)
        flags.toggle("echo-env-vars", echoEnvVars)
        flags.append(contentsOf: position?.arguments ?? [])
        return select(["target", "phase", "add-script"], flags.arguments)
    }

    /// **Mutating**: `xcodeproj target phase add-copy --target <target> --destination <destination>
    /// [--name <name>] [<position>]`: adds a Copy Files build phase.
    ///
    /// - Parameters:
    ///   - target: The target name.
    ///   - destination: Where the phase copies files.
    ///   - name: The phase name Xcode shows (`--name`); `nil` keeps `Copy Files`.
    ///   - position: Where to insert it; `nil` appends it.
    public func phaseAddCopy(
        target: String,
        destination: XcodeProjCopyDestination,
        name: String? = nil,
        position: XcodeProjPhasePosition? = nil
    ) -> Self {
        var flags = ArgumentList(["--target=\(target)"])
        flags.attach("--destination", destination.argumentValue)
        flags.attach("--name", name)
        flags.append(contentsOf: position?.arguments ?? [])
        return select(["target", "phase", "add-copy"], flags.arguments)
    }

    /// **Mutating**: `xcodeproj target phase move --target <target> --to <to> <index>`.
    ///
    /// - Parameters:
    ///   - target: The target name.
    ///   - index: The 1-based index of the phase to move.
    ///   - to: The 1-based destination index, counted after the phase is taken out of its current
    ///     position.
    public func phaseMove(target: String, index: Int, to: Int) -> Self {
        select(["target", "phase", "move"], ["--target=\(target)", "--to=\(to)"], positionals: [String(index)])
    }

    /// **Mutating**: `xcodeproj target phase remove --target <target> <index>`.
    ///
    /// - Parameters:
    ///   - target: The target name.
    ///   - index: The 1-based index of the phase to remove.
    public func phaseRemove(target: String, index: Int) -> Self {
        select(["target", "phase", "remove"], ["--target=\(target)"], positionals: [String(index)])
    }
}
