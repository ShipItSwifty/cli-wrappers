import SwiftyShell

/// Runs commands with another executor and hides credentials in the errors it throws.
///
/// SwiftyShell puts the full argv in the text of a `ShellError`, and errors end up in logs.
/// ``CommandSpec`` gives every wrapper a context with this executor. The command itself runs
/// unchanged, and so does the output of a run that succeeds.
package struct RedactingExecutor: CommandExecutor {
    fileprivate let base: any CommandExecutor
    private let recorded: [String]

    /// Creates an executor that runs commands with `base`.
    ///
    /// - Parameters:
    ///   - base: The executor that runs the commands.
    ///   - recorded: Sensitive values that ``SensitiveArguments`` cannot recognize by their spelling.
    package init(_ base: any CommandExecutor, recorded: [String] = []) {
        self.base = base
        self.recorded = recorded
    }

    package func execute(_ command: Command, in context: ShellContext) async throws -> ShellOutput {
        do {
            return try await base.execute(command, in: context)
        } catch let error as ShellError {
            throw redact(error, from: command)
        }
    }

    package func execute(_ pipeline: Pipeline, in context: ShellContext) async throws -> ShellOutput {
        do {
            return try await base.execute(pipeline, in: context)
        } catch let error as ShellError {
            throw redact(error)
        }
    }

    package func spawn(
        _ command: Command,
        in context: ShellContext,
        teardown: TeardownStrategy
    ) async throws -> any SpawnedProcess {
        do {
            return try await base.spawn(command, in: context, teardown: teardown)
        } catch let error as ShellError {
            throw redact(error, from: command)
        }
    }

    package func spawnDetached(_ command: Command, in context: ShellContext) async throws -> Int32 {
        do {
            return try await base.spawnDetached(command, in: context)
        } catch let error as ShellError {
            throw redact(error, from: command)
        }
    }

    /// `error` with the credentials in its argv, captured output, and reason masked. The case stays
    /// the same.
    ///
    /// - Parameters:
    ///   - error: The error to mask.
    ///   - command: The command that failed; `nil` for a pipeline, whose error names the stage.
    private func redact(_ error: ShellError, from command: Command? = nil) -> ShellError {
        switch error {
        case .exitFailure(let snapshot, let output):
            let masked = Masked(snapshot, command: command, recorded: recorded)
            return .exitFailure(command: masked.snapshot, output: masked.scrub(output))
        case .timeout(let snapshot, let duration, let output):
            let masked = Masked(snapshot, command: command, recorded: recorded)
            return .timeout(command: masked.snapshot, duration: duration, partialOutput: masked.scrub(output))
        case .decodingError(let snapshot, let stream):
            return .decodingError(command: Masked(snapshot, command: command, recorded: recorded).snapshot, stream: stream)
        case .parsingError(let snapshot, let reason):
            let masked = Masked(snapshot, command: command, recorded: recorded)
            return .parsingError(command: masked.snapshot, reason: masked.arguments.scrub(reason))
        case .outputLimitExceeded(let snapshot, let limit, let output):
            let masked = Masked(snapshot, command: command, recorded: recorded)
            return .outputLimitExceeded(command: masked.snapshot, limit: limit, partialOutput: masked.scrub(output))
        case .canceled(let snapshot, let output):
            let masked = Masked(snapshot, command: command, recorded: recorded)
            return .canceled(command: masked.snapshot, partialOutput: masked.scrub(output))
        case .spawnError(let snapshot, let reason):
            let masked = Masked(snapshot, command: command, recorded: recorded)
            return .spawnError(command: masked.snapshot, reason: masked.arguments.scrub(reason))
        case .invalidConfiguration, .commandNotFound, .workflowConditionFailed:
            return error
        }
    }
}

/// The masked form of the command an error carries.
private struct Masked {
    let snapshot: CommandSnapshot
    let arguments: SensitiveArguments

    init(_ snapshot: CommandSnapshot, command: Command?, recorded: [String]) {
        let executable = snapshot.executableName ?? command?.executableName ?? ""
        arguments = SensitiveArguments(snapshot.arguments ?? command?.arguments ?? [], executable: executable, recorded: recorded)
        guard let original = snapshot.arguments else {
            // A custom executor can supply display text only.
            self.snapshot = CommandSnapshot(displayString: arguments.scrub(snapshot.displayString))
            return
        }
        guard arguments.arguments != original else {
            self.snapshot = snapshot
            return
        }
        var masked = Command(executable, arguments: arguments.arguments)
        if let override = command?.executableOverride {
            masked = masked.executable(override)
        }
        self.snapshot = CommandSnapshot(masked, resolvedExecutable: snapshot.resolvedExecutable)
    }

    func scrub(_ output: ShellOutput) -> ShellOutput {
        ShellOutput(
            stdoutData: arguments.scrub(output.stdoutData),
            stderrData: arguments.scrub(output.stderrData),
            exitCode: output.exitCode
        )
    }
}

extension ToolConfiguration {
    /// This configuration with credentials hidden in the errors its context's executor throws.
    ///
    /// - Parameter recorded: Sensitive values that ``SensitiveArguments`` cannot recognize. They
    ///   replace the ones recorded before.
    package func redactingErrors(recorded: [String]) -> ToolConfiguration {
        let base = (context.executor as? RedactingExecutor)?.base ?? context.executor
        return ToolConfiguration(
            context: ShellContext(
                executor: RedactingExecutor(base, recorded: recorded),
                searchPaths: context.searchPaths,
                environment: context.environment,
                workingDirectory: context.workingDirectory,
                defaultTimeout: context.defaultTimeout,
                defaultOutputLimit: context.defaultOutputLimit
            ),
            executableOverride: executableOverride,
            environmentOverrides: environmentOverrides,
            unsetEnvironmentVariables: unsetEnvironmentVariables,
            workingDirectoryOverride: workingDirectoryOverride,
            timeoutOverride: timeoutOverride,
            outputLimitOverride: outputLimitOverride
        )
    }
}
