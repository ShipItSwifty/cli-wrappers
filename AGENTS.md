# cli-wrappers — agent guidance

Typed Swift wrappers over the command-line tools mobile automation drives: Xcode and its `xcrun`
tools, physical-device tools, the Android SDK, Gradle, Flutter, React Native/Expo, SwiftPM, Bazel,
Tuist, CocoaPods, and signing tools. Built on [SwiftyShell](https://github.com/maniramezan/SwiftyShell).

Consumers: [`ShipItSwifty/mobile-kits`](https://github.com/ShipItSwifty/mobile-kits) (build, devices,
test execution) and [`ShipItSwifty/shipitswifty`](https://github.com/ShipItSwifty/shipitswifty).

## Layout

- One library product per tool: `Sources/<Tool>Kit/`, tests in `Tests/<Tool>KitTests/`.
  Products are generated from the `wrappers` list in `Package.swift`. All tests build into a single
  `CLIWrappersTests` target (`path: "Tests"`), so a new `Tests/<Tool>KitTests/` folder needs no
  `Package.swift` change; test type names must be unique across the whole target. Filter by suite
  or test name: `swift test --filter AdbTests`.
- `Sources/WrapperSupport/` (internal, not a product): `CommandSpec`, argv helpers, Android SDK
  binary lookup, and the masking of credentials in the errors a wrapper throws.
- Every wrapper has a DocC catalog, `Sources/<Tool>Kit/<Tool>Kit.docc/<Tool>Kit.md`, and a README row.
  Every Swift sample in the README, a catalog, or a doc comment is copied into
  `Tests/DocumentationSnippetTests/`, which the test build compiles; `DocumentationSnippetTests`
  fails when a sample is missing there or a wrapper lacks its catalog or README row.
- Wrappers build argv and may include typed decoders for the tool's own structured output. They do not
  run processes beyond building the command, and they add no retries, workflow defaults, error
  mapping, or logging.

## Commands

```bash
swift build
swift test
swift format lint --recursive --strict --configuration .swift-format Sources Tests Package.swift
swift format --in-place --recursive --configuration .swift-format Sources Tests Package.swift
```

Tests are hermetic by default. Three environment variables add the ones that drive installed tools:
`CLI_GRAMMAR_TESTS=1`, `XCODE_CLI_SMOKE_TESTS=1`, and `DEVICECTL_GRAMMAR_TESTS=1`
([what each runs](agent-skills/tool-wrapper/SKILL.md#real-tool-tests)).

The DocC site builds like the `docs.yml` job, which fails on any DocC warning:

```bash
CLI_WRAPPERS_DOCS=1 swift package --allow-writing-to-directory ./docs-output generate-documentation \
  --enable-experimental-combined-documentation --target AdbKit --target XcrunKit \
  --disable-indexing --output-path ./docs-output --warnings-as-errors
```

Pass one `--target` per wrapper (the job derives them from `swift package dump-package`). Run the
format lint after the final edit. Linux CI builds and tests everything (Swift 6.2 and
latest); no `#if os(macOS)` around argv construction.

## Conventions

- Swift tools 6.2, Swift 6 language mode, `Sendable` public types, Swift Testing.
- Every public declaration has a doc comment (swift-format's `AllPublicDeclarationsHaveDocumentation`),
  and a `- Parameters:` list names every parameter once it names one.
- Bare SemVer tags (`0.1.0`), no `v` prefix. Pre-1.0, minor releases may change APIs.
  Use a next-minor version requirement in consumer examples.
- No `CHANGELOG.md`; release notes go in GitHub Releases.
- Check a new or changed operation against the installed tool, not only against its documentation.
- Adding or changing a wrapper: follow [`agent-skills/tool-wrapper`](agent-skills/tool-wrapper/SKILL.md).
