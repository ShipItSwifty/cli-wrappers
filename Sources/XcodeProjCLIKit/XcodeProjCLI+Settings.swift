internal import WrapperSupport

extension XcodeProjCLI {
    // MARK: - setting

    /// `xcodeproj setting get [--target <target>] [--config <config>] <key>`: one build setting's raw,
    /// unevaluated value per configuration, tagged `(single)` or `(multi)`.
    ///
    /// - Parameters:
    ///   - key: The build setting name, such as `SWIFT_VERSION`.
    ///   - target: The target to read; `nil` reads the project-level settings.
    ///   - config: One configuration to read; `nil` prints every configuration.
    public func settingGet(_ key: String, target: String? = nil, config: String? = nil) -> Self {
        select(["setting", "get"], scopeFlags(target: target, config: config), positionals: [key])
    }

    /// `xcodeproj setting list [--target <target>] [--config <config>]`: every build setting key and
    /// raw value on a target or the project.
    ///
    /// - Parameters:
    ///   - target: The target to read; `nil` reads the project-level settings.
    ///   - config: One configuration to read; `nil` prints every configuration.
    public func settingList(target: String? = nil, config: String? = nil) -> Self {
        select(["setting", "list"], scopeFlags(target: target, config: config))
    }

    /// **Mutating**: writes a build setting verbatim, with no macro substitution or quoting.
    ///
    /// ``XcodeProjSettingValue/string(_:)`` renders `setting set [--target <target>]
    /// [--config <config>] -- <key> <value>` and ``XcodeProjSettingValue/list(_:)`` renders
    /// `setting set-multi … -- <key> <values>…`. The `--` that precedes every operation's
    /// positionals is the separator `xcodeproj` documents for values that start with a dash
    /// (`-Wall`, `-lz`), so every value stays a value. `set-multi` needs at least one value.
    ///
    /// - Parameters:
    ///   - key: The build setting name. `xcodeproj` rejects a key with a `[config=…]` condition.
    ///   - value: One string, or a list for the multi-valued settings `xcodeproj` lists
    ///     (`ARCHS`, `OTHER_LDFLAGS`, `HEADER_SEARCH_PATHS`, and the like).
    ///   - target: The target to change; `nil` changes the project-level settings.
    ///   - config: One configuration to change; `nil` changes every configuration.
    public func settingSet(_ key: String, value: XcodeProjSettingValue, target: String? = nil, config: String? = nil) -> Self {
        switch value {
        case .string(let string):
            select(["setting", "set"], scopeFlags(target: target, config: config), positionals: [key, string])
        case .list(let values):
            select(["setting", "set-multi"], scopeFlags(target: target, config: config), positionals: [key] + values)
        }
    }

    /// **Mutating**: `xcodeproj setting unset [--target <target>] [--config <config>] <key>`: removes a
    /// build setting, whatever its type, so inheritance resumes.
    ///
    /// - Parameters:
    ///   - key: The build setting name.
    ///   - target: The target to change; `nil` changes the project-level settings.
    ///   - config: One configuration to change; `nil` changes every configuration.
    public func settingUnset(_ key: String, target: String? = nil, config: String? = nil) -> Self {
        select(["setting", "unset"], scopeFlags(target: target, config: config), positionals: [key])
    }

    // MARK: - config

    /// **Mutating**: `xcodeproj config set --group <group> [--target <target>] [--config <config>]
    /// <file>`: makes an xcconfig file the base configuration of one or more build configurations.
    ///
    /// - Parameters:
    ///   - file: The xcconfig file name.
    ///   - group: The group path that holds the file (a synchronized group or the regular group
    ///     containing it).
    ///   - target: The target to change; `nil` changes the project-level configurations.
    ///   - config: One configuration to change; `nil` changes every configuration.
    public func configSet(_ file: String, group: String, target: String? = nil, config: String? = nil) -> Self {
        var flags = ArgumentList()
        flags.option("--group", group)
        flags.append(contentsOf: scopeFlags(target: target, config: config))
        return select(["config", "set"], flags.arguments, positionals: [file])
    }

    /// **Mutating**: `xcodeproj config unset [--target <target>] [--config <config>]`: removes the
    /// xcconfig file backing one or more build configurations.
    ///
    /// - Parameters:
    ///   - target: The target to change; `nil` changes the project-level configurations.
    ///   - config: One configuration to change; `nil` changes every configuration.
    public func configUnset(target: String? = nil, config: String? = nil) -> Self {
        select(["config", "unset"], scopeFlags(target: target, config: config))
    }

    private func scopeFlags(target: String?, config: String?) -> [String] {
        var flags = ArgumentList()
        flags.option("--target", target)
        flags.option("--config", config)
        return flags.arguments
    }
}
