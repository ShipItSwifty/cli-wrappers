# ``LLVMProfdataKit``

Typed argv builders for `llvm-profdata`, which merges and shows LLVM profile data.

## Overview

``LLVMProfdata`` models `merge`, which turns the `.profraw` files of an instrumented run into the
`.profdata` file `llvm-cov` reads, and `show`, which prints a profile. `overlap` and `order` go
through `custom(_:)`.

`LLVMProfdata(context:launcher:)` runs `xcrun llvm-profdata` by default. On Linux, where swift.org
toolchains ship `llvm-profdata`, pass `launcher: .direct(path:)`.

Modifiers are ``LLVMProfdataMergeOption`` and ``LLVMProfdataShowOption`` values. Valued options
render as one `--name=value` argument, as the tool's help prints them, in the order given:

```swift
let merge = LLVMProfdata(context: shell)
    .merge(["default.profraw"], output: "coverage.profdata", options: [.sparse, .numThreads(4)])
// merge.command().arguments == ["llvm-profdata", "merge", "--sparse", "--num-threads=4",
//     "--output=coverage.profdata", "default.profraw"]
```

## Topics

### Command family

- ``LLVMProfdata``

### Options

- ``LLVMProfdataMergeOption``
- ``LLVMProfdataShowOption``
- ``LLVMProfdataFailureMode``
- ``LLVMProfdataShowFormat``
