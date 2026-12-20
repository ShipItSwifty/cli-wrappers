internal import WrapperSupport

extension XcodeProjCLI {
    /// `xcodeproj group ls [--recursive] [<parent>]`: the groups and files directly under a group.
    ///
    /// - Parameters:
    ///   - parent: A group path (such as `/ExampleApp/Sources`), a bare group name that is unique in
    ///     the project, or an object identifier `group ls` printed; `nil` lists the project root.
    ///   - recursive: Walk every nested group that is not filesystem-synchronized (`--recursive`).
    public func groupList(_ parent: String? = nil, recursive: Bool = false) -> Self {
        var flags = ArgumentList()
        flags.flag("--recursive", recursive)
        return select(["group", "ls"], flags.arguments, positionals: parent.map { [$0] } ?? [])
    }

    /// **Mutating**: `xcodeproj group add [--parent <parent>] [<folder>] <name>`: adds a group. Without
    /// `folder` it is backed by a directory named like the group ("Group with Folder").
    ///
    /// - Parameters:
    ///   - name: The new group's name. For a filesystem-synchronized group it must match the linked
    ///     directory's basename.
    ///   - parent: The group to add it under; `nil` adds it at the project root.
    ///   - folder: How the group maps to a directory instead of the default.
    public func groupAdd(_ name: String, parent: String? = nil, folder: XcodeProjGroupFolder? = nil) -> Self {
        var flags = ArgumentList()
        flags.attach("--parent", parent)
        flags.append(contentsOf: folder?.arguments ?? [])
        return select(["group", "add"], flags.arguments, positionals: [name])
    }

    /// **Mutating**: `xcodeproj group add-file --group <group> <path>`: adds a file reference to the
    /// Navigator only. Add it to a target with
    /// ``groupInclude(_:group:target:phase:)``.
    ///
    /// - Parameters:
    ///   - path: The file, relative to the group. It may start with a source-tree anchor such as
    ///     `<SDKROOT>/`.
    ///   - group: The regular group to add it to.
    public func groupAddFile(_ path: String, group: String) -> Self {
        select(["group", "add-file"], ["--group=\(group)"], positionals: [path])
    }

    /// **Mutating**: `xcodeproj group remove-file --group <group> [--force] <file>`.
    ///
    /// - Parameters:
    ///   - file: The file name as `group ls` shows it.
    ///   - group: The group that directly holds the file.
    ///   - force: Remove it even while it is a member of a target's build phase, removing those
    ///     memberships too (`--force`).
    public func groupRemoveFile(_ file: String, group: String, force: Bool = false) -> Self {
        var flags = ArgumentList(["--group=\(group)"])
        flags.flag("--force", force)
        return select(["group", "remove-file"], flags.arguments, positionals: [file])
    }

    /// **Mutating**: `xcodeproj group remove [--force] <path>`: removes a group and everything nested
    /// in it.
    ///
    /// - Parameters:
    ///   - path: The group path to remove.
    ///   - force: Remove it even while something inside is referenced by a target (`--force`).
    public func groupRemove(_ path: String, force: Bool = false) -> Self {
        var flags = ArgumentList()
        flags.flag("--force", force)
        return select(["group", "remove"], flags.arguments, positionals: [path])
    }

    /// **Mutating**: `xcodeproj group include --group <group> --target <target> [--phase <index>]
    /// [<file>]`: adds a file, a whole filesystem-synchronized group, or a whole variant group to a
    /// target.
    ///
    /// - Parameters:
    ///   - file: The file to include; `nil` includes the whole synchronized or variant group named by
    ///     `group`.
    ///   - group: The synchronized or variant group itself, or the regular group holding `file`.
    ///   - target: The target name.
    ///   - phase: The 1-based build phase index; required for a file in a regular group and rejected
    ///     otherwise.
    public func groupInclude(_ file: String? = nil, group: String, target: String, phase: Int? = nil) -> Self {
        select(["group", "include"], membershipFlags(group: group, target: target, phase: phase), positionals: file.map { [$0] } ?? [])
    }

    /// **Mutating**: `xcodeproj group exclude --group <group> --target <target> [--phase <index>]
    /// [<file>]`: the reverse of ``groupInclude(_:group:target:phase:)``.
    ///
    /// - Parameters:
    ///   - file: The file to exclude; `nil` excludes the whole synchronized or variant group named by
    ///     `group`.
    ///   - group: The synchronized or variant group itself, or the regular group holding `file`.
    ///   - target: The target name.
    ///   - phase: The 1-based build phase index; required for a file in a regular group and rejected
    ///     otherwise.
    public func groupExclude(_ file: String? = nil, group: String, target: String, phase: Int? = nil) -> Self {
        select(["group", "exclude"], membershipFlags(group: group, target: target, phase: phase), positionals: file.map { [$0] } ?? [])
    }

    /// **Mutating**: `xcodeproj group set-header-visibility --group <group> --target <target>
    /// --visibility <visibility> <file>`: sets a header's visibility in the target's Headers phase.
    ///
    /// - Parameters:
    ///   - file: The header file name; it must already be in one of the target's Headers phases.
    ///   - group: The synchronized group itself, or the regular group holding `file`.
    ///   - target: The target name.
    ///   - visibility: The visibility to apply.
    public func groupSetHeaderVisibility(
        _ file: String,
        group: String,
        target: String,
        visibility: XcodeProjHeaderVisibility
    ) -> Self {
        let flags = ["--group=\(group)", "--target=\(target)", "--visibility=\(visibility.rawValue)"]
        return select(["group", "set-header-visibility"], flags, positionals: [file])
    }

    private func membershipFlags(group: String, target: String, phase: Int?) -> [String] {
        var flags = ArgumentList(["--group=\(group)", "--target=\(target)"])
        flags.attach("--phase", phase)
        return flags.arguments
    }
}
