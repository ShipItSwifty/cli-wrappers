# ``NodeCLIKit``

Typed argv builders for `node`, `npx`, the npm, Yarn, pnpm, and Bun package managers, and Jest's options.

## Overview

``NodeCLI`` and ``NpxCLI`` each run their own executable from `PATH` unless `executablePath` names
another.

```swift
let node = try await NodeCLI(context: shell).version().run()
let npx = try await NpxCLI(context: shell).version().run()
```

``PackageManagerCLI`` installs a project's dependencies and runs its `package.json` scripts with the
manager the project uses. It hides two differences: a frozen install is `npm ci` for npm and
`install --frozen-lockfile` for the others, and only npm needs `--` before a script's own arguments.
Installing is **Mutating**.

```swift
let npm = PackageManagerCLI(context: shell, manager: .npm).workingDirectory("/work/app")
let changed: [JestOption] = [.json, .runTestsByPath(["src/login.test.ts"])]
let rerun = npm.runScript("test", arguments: changed.flatMap(\.arguments))
// rerun.command().arguments == ["run", "test", "--", "--json", "--runTestsByPath", "src/login.test.ts"]
```

The `npm`, `yarn`, `pnpm`, and Jest arguments were checked against npm 11.21, Yarn 1.22, pnpm 10.33, and
Jest 30.5. Those of Yarn 2 and later follow its source, and those of Bun its documentation.

## Topics

### Command families

- ``NodeCLI``
- ``NpxCLI``
- ``PackageManagerCLI``

### Values

- ``NodePackageManager``
- ``JestOption``
