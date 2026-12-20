import Foundation
internal import WrapperSupport

// MARK: - Agent skill commands

extension AndroidCLI {

    /// **Mutating**: `android skills add [options] [skill]` — Install Android agent skills.
    ///
    /// - Parameters:
    ///   - skill: The skill id to add; omit it with `all: true` to add every skill.
    ///   - all: Pass `--all` to add every available skill.
    ///   - agents: Pass `--agent` with the agents to install for (e.g. `["claude", "gemini"]`),
    ///     joined with commas. Empty installs for every detected agent.
    ///   - project: Pass `--project` with the project root.
    public func skillsAdd(skill: String? = nil, all: Bool = false, agents: [String] = [], project: String? = nil) -> Self {
        operation(skillsArguments(command: "add", skill: skill, all: all, agents: agents, project: project))
    }

    /// **Mutating**: `android skills update [options] [skill]` — Update installed skills.
    ///
    /// - Parameters:
    ///   - skill: The skill id to update; omit it with `all: true` to update every installed skill.
    ///   - all: Pass `--all` to update every installed skill.
    ///   - agents: Pass `--agent` with the agents to update for, joined with commas.
    ///   - project: Pass `--project` with the project root.
    public func skillsUpdate(skill: String? = nil, all: Bool = false, agents: [String] = [], project: String? = nil) -> Self {
        operation(skillsArguments(command: "update", skill: skill, all: all, agents: agents, project: project))
    }

    /// **Mutating**: `android skills remove [options] <skill>` — Remove an installed skill.
    ///
    /// - Parameters:
    ///   - skill: The skill id to remove.
    ///   - agents: Pass `--agent` with the agents to remove it for, joined with commas.
    ///   - project: Pass `--project` with the project root.
    public func skillsRemove(skill: String, agents: [String] = [], project: String? = nil) -> Self {
        operation(skillsArguments(command: "remove", skill: skill, all: false, agents: agents, project: project))
    }

    /// `android skills list [options]` — List available and installed skills.
    ///
    /// - Parameters:
    ///   - long: Pass `--long` for the long output format.
    ///   - agents: Pass `--agent` to list the skills installed for these agents, joined with commas.
    ///     Empty lists the skills available to install.
    ///   - project: Pass `--project` with the project root.
    public func skillsList(long: Bool = false, agents: [String] = [], project: String? = nil) -> Self {
        var args = ArgumentList(["skills", "list"])
        args.flag("--long", long)
        if !agents.isEmpty {
            args.append("--agent=\(agents.joined(separator: ","))")
        }
        args.equalsOption("--project", project)
        return operation(args.arguments)
    }

    /// `android skills find <keyword>` — Search the skill repository by keyword.
    public func skillsFind(_ keyword: String) -> Self {
        operation(["skills", "find", keyword])
    }

    private func skillsArguments(command: String, skill: String?, all: Bool, agents: [String], project: String?) -> [String] {
        var args = ArgumentList(["skills", command])
        args.flag("--all", all)
        if !agents.isEmpty {
            args.append("--agent=\(agents.joined(separator: ","))")
        }
        args.equalsOption("--project", project)
        if let skill {
            args.append(skill)
        }
        return args.arguments
    }
}
