import SwiftyShell

/// Runs commands with another executor and hides credentials in the argv its errors carry.
///
/// SwiftyShell puts the full argv in the text of a `ShellError`, and errors end up in logs.
/// ``CommandSpec`` gives every wrapper a context with this executor. The command itself runs
/// unchanged, and captured output is not touched.
package struct RedactingExecutor: CommandExecutor {
    private let base: any CommandExecutor

    package init(_ base: any CommandExecutor) {
        self.base = base
    }

    package func execute(_ command: Command, in context: ShellContext) async throws -> ShellOutput {
        do {
            return try await base.execute(command, in: context)
        } catch let error as ShellError {
            throw Self.redact(error)
        }
    }

    package func execute(_ pipeline: Pipeline, in context: ShellContext) async throws -> ShellOutput {
        do {
            return try await base.execute(pipeline, in: context)
        } catch let error as ShellError {
            throw Self.redact(error)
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
            throw Self.redact(error)
        }
    }

    package func spawnDetached(_ command: Command, in context: ShellContext) async throws -> Int32 {
        do {
            return try await base.spawnDetached(command, in: context)
        } catch let error as ShellError {
            throw Self.redact(error)
        }
    }

    /// `error` with the argv it carries masked. The case and any captured output stay the same.
    private static func redact(_ error: ShellError) -> ShellError {
        switch error {
        case .exitFailure(let command, let output):
            .exitFailure(command: redact(command), output: output)
        case .timeout(let command, let duration, let output):
            .timeout(command: redact(command), duration: duration, partialOutput: output)
        case .decodingError(let command, let stream):
            .decodingError(command: redact(command), stream: stream)
        case .parsingError(let command, let reason):
            .parsingError(command: redact(command), reason: reason)
        case .outputLimitExceeded(let command, let limit, let output):
            .outputLimitExceeded(command: redact(command), limit: limit, partialOutput: output)
        case .canceled(let command, let output):
            .canceled(command: redact(command), partialOutput: output)
        case .spawnError(let command, let reason):
            .spawnError(command: redact(command), reason: reason)
        case .invalidConfiguration, .commandNotFound, .workflowConditionFailed:
            error
        }
    }

    /// A display-only snapshot, which a custom executor can supply, has no argv to mask and is kept.
    private static func redact(_ snapshot: CommandSnapshot) -> CommandSnapshot {
        guard let executable = snapshot.executableName, let arguments = snapshot.arguments else { return snapshot }
        let masked = SensitiveArguments.redact(arguments, executable: executable)
        guard masked != arguments else { return snapshot }
        return CommandSnapshot(Command(executable, arguments: masked), resolvedExecutable: snapshot.resolvedExecutable)
    }
}

extension ShellContext {
    /// This context with credentials hidden in the errors its executor throws.
    package var redactingErrors: ShellContext {
        guard !(executor is RedactingExecutor) else { return self }
        return ShellContext(
            executor: RedactingExecutor(executor),
            searchPaths: searchPaths,
            environment: environment,
            workingDirectory: workingDirectory,
            defaultTimeout: defaultTimeout,
            defaultOutputLimit: defaultOutputLimit
        )
    }
}
