# Contributing

1. Branch from `main` with a short descriptive name (`feature/simctl-boot-timeout`, `feature/bazel-coverage`).
2. Keep a pull request to one concern. Read [`AGENTS.md`](AGENTS.md) for the layout and rules.
3. Before pushing:

   ```bash
   swift build
   swift test
   swift format lint --recursive --strict --configuration .swift-format Sources Tests Package.swift
   ```

   When you add or change an operation, also run the tests that drive the installed tools (see
   [`agent-skills/tool-wrapper`](agent-skills/tool-wrapper/SKILL.md#real-tool-tests)):

   ```bash
   CLI_GRAMMAR_TESTS=1 swift test --filter RealToolGrammarTests
   ```

CI builds and tests on macOS and on Linux with the oldest supported Swift (6.2) and the latest,
and builds the DocC site on every pull request.

Releases are bare SemVer tags (`0.1.0`, no `v`). Pushing a tag publishes a GitHub Release with
generated notes; there is no `CHANGELOG.md`.

Report security issues privately as described in [`SECURITY.md`](.github/SECURITY.md).
