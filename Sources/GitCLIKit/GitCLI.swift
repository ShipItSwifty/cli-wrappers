import Foundation
import SwiftyShell
internal import WrapperSupport

/// A typed wrapper for the `git` command line.
///
/// The repository set with ``repository(_:)`` stays configured when another operation is selected,
/// in either call order.
///
/// ```swift
/// let status = try await GitCLI(context: shell).repository("app").status(porcelain: true).run()
/// ```
public struct GitCLI: RunnableCommandFamily {
    private var spec: CommandSpec
    private var repositoryPath: String?

    /// The shell context used when running this command family.
    public var context: ShellContext { spec.config.context }

    /// Creates a `git` command family bound to a shell context.
    ///
    /// - Parameters:
    ///   - context: The shell context that runs the command.
    ///   - executablePath: The executable to run, resolved through `PATH` when it has no slash.
    public init(context: ShellContext = ShellContext(), executablePath: String = "git") {
        self.spec = CommandSpec(executable: executablePath, context: context)
    }

    /// Returns a new value with updated shared tool configuration.
    public func updatingConfiguration(_ update: (ToolConfiguration) -> ToolConfiguration) -> Self {
        modified(self) { $0.spec.config = update($0.spec.config) }
    }

    /// Redirects stdout for the built `git` command.
    public func settingStdoutDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stdout = destination }
    }

    /// Redirects stderr for the built `git` command.
    public func settingStderrDestination(_ destination: OutputDestination) -> Self {
        modified(self) { $0.spec.stderr = destination }
    }

    // MARK: - Options

    /// `-C <path>`, before the subcommand: run as if `git` started in `path`; `nil` removes it.
    public func repository(_ path: String?) -> Self {
        modified(self) { $0.repositoryPath = path }
    }

    // MARK: - Operations

    /// `git --version`.
    public func version() -> Self {
        operation(["--version"])
    }

    /// `git init <path>`. **Mutating.**
    ///
    /// A path that starts with a dash is rendered after `--`.
    ///
    /// - Parameter path: The directory to create the repository in.
    public func initialize(path: String) -> Self {
        operation(["init"], operands: [path])
    }

    /// `git clone [--depth <depth>] <url> <path>`. **Mutating.**
    ///
    /// Both operands are rendered after `--` when either starts with a dash. A URL that carries
    /// credentials is visible in `ps`; prefer a credential helper or SSH.
    ///
    /// - Parameters:
    ///   - url: The repository to clone.
    ///   - path: The directory to clone into.
    ///   - depth: Truncate history to this many commits (`--depth`).
    public func clone(url: String, path: String, depth: Int? = nil) -> Self {
        var args = ArgumentList(["clone"])
        args.option("--depth", depth)
        return operation(args.arguments, operands: [url, path])
    }

    /// `git status [--porcelain]`.
    ///
    /// - Parameter porcelain: Print the stable, script-readable format (`--porcelain`).
    public func status(porcelain: Bool = false) -> Self {
        var args = ArgumentList(["status"])
        args.flag("--porcelain", porcelain)
        return operation(args.arguments)
    }

    /// `git add [-A]`. **Mutating.**
    ///
    /// - Parameter all: Stage every change in the work tree, including removals (`-A`). Without it,
    ///   `git add` has no paths and stages nothing.
    public func add(all: Bool = false) -> Self {
        var args = ArgumentList(["add"])
        args.flag("-A", all)
        return operation(args.arguments)
    }

    /// `git commit -m <message>`. **Mutating.**
    ///
    /// - Parameter message: The commit message.
    public func commit(message: String) -> Self {
        operation(["commit", "-m", message])
    }

    /// `git tag [-a] <name> -m <message>`: creates a tag with a message. **Mutating.**
    ///
    /// A name that starts with a dash is rendered last, after `--`.
    ///
    /// - Parameters:
    ///   - name: The tag name.
    ///   - message: The tag message.
    ///   - annotate: Make an annotated tag (`-a`). `git` already does so when given a message.
    public func tag(name: String, message: String, annotate: Bool = false) -> Self {
        var args = ArgumentList(["tag"])
        args.flag("-a", annotate)
        let options = ["-m", message]
        guard name.hasPrefix("-") else {
            args.append(name)
            args.append(contentsOf: options)
            return operation(args.arguments)
        }
        args.append(contentsOf: options)
        return operation(args.arguments, operands: [name])
    }

    /// `git push [-u] <remote> [<branch>] [--tags]`. **Mutating.**
    ///
    /// When the remote or branch starts with a dash, the flags come first and both are rendered
    /// after `--`.
    ///
    /// - Parameters:
    ///   - remote: The remote to push to.
    ///   - branch: The branch or refspec to push; `nil` leaves the choice to `git`.
    ///   - setUpstream: Record the remote branch as the upstream (`-u`).
    ///   - tags: Push every tag (`--tags`). Without `branch`, only the tags are pushed.
    public func push(remote: String, branch: String? = nil, setUpstream: Bool = false, tags: Bool = false) -> Self {
        var args = ArgumentList(["push"])
        args.flag("-u", setUpstream)
        let operands = [remote] + (branch.map { [$0] } ?? [])
        if operands.contains(where: { $0.hasPrefix("-") }) {
            args.flag("--tags", tags)
            return operation(args.arguments, operands: operands)
        }
        args.append(contentsOf: operands)
        args.flag("--tags", tags)
        return operation(args.arguments)
    }

    /// `git log [--oneline] [-<maxCount>]`.
    ///
    /// - Parameters:
    ///   - oneline: Print one line per commit (`--oneline`).
    ///   - maxCount: Show at most this many commits (`-<maxCount>`).
    public func log(oneline: Bool = false, maxCount: Int? = nil) -> Self {
        var args = ArgumentList(["log"])
        args.flag("--oneline", oneline)
        if let maxCount {
            args.append("-\(maxCount)")
        }
        return operation(args.arguments)
    }

    /// `git rev-parse <revision>`: prints the object name `revision` resolves to.
    ///
    /// - Parameter revision: The revision to resolve, such as `HEAD`. `git` reads a value that
    ///   starts with a dash as an option.
    public func revParse(_ revision: String) -> Self {
        operation(["rev-parse", revision])
    }

    /// `git rev-list [--count] <revision>`.
    ///
    /// A revision that starts with a dash is rendered after `--end-of-options`.
    ///
    /// - Parameters:
    ///   - revision: The revision to walk from.
    ///   - count: Print the number of commits instead of listing them (`--count`).
    public func revList(_ revision: String, count: Bool = false) -> Self {
        var args = ArgumentList(["rev-list"])
        args.flag("--count", count)
        args.flag("--end-of-options", revision.hasPrefix("-"))
        args.append(revision)
        return operation(args.arguments)
    }

    /// Selects an operation this wrapper does not model. `arguments` replace the current operation;
    /// configured options are kept.
    public func custom(_ arguments: [String]) -> Self {
        operation(arguments)
    }

    /// Sets raw arguments placed after the selected operation's own, replacing earlier ones, for a
    /// flag this wrapper does not model. Selecting another operation drops them.
    public func trailingArguments(_ arguments: [String]) -> Self {
        modified(self) { $0.spec.trailingArguments = arguments }
    }

    /// Builds the raw `git` command. Pure: launches nothing.
    public func command() -> Command {
        modified(spec) { $0.globalArguments = option("-C", repositoryPath) }.command()
    }

    private func operation(_ values: [String], operands: [String] = []) -> Self {
        modified(self) {
            guard operands.contains(where: { $0.hasPrefix("-") }) else {
                $0.spec.select(values + operands)
                return
            }
            $0.spec.select(values)
            $0.spec.passthroughArguments = operands
        }
    }
}
