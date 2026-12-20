# ``GradleKit``

Typed argv builders for Gradle Wrapper invocations.

## Overview

``Gradle`` renders global flags first, then the JVM-args property and `-P` properties, then the tasks,
each task followed by its own options. Flags, properties, JVM arguments, and the project directory
persist when tasks change; ``Gradle/version()``, ``Gradle/status()``, ``Gradle/stop()``, and
``Gradle/custom(_:)`` replace the tasks.

Resolution of the executable is explicit and testable: any `executablePath` other than the bare
default `gradlew` is used unchanged; otherwise `gradlew` is looked up under the project directory
(through an injected `fileExists`), then `gradle` on `PATH` is used.

```swift
let output = try await Gradle(context: shell)
    .projectDir("./android")
    .flags([.noDaemon, .console(.plain)])
    .task(GradleTask.bundleRelease.qualified(module: "app"))
    .run()
```

`-P` properties are visible in the process list. Pass secrets as `ORG_GRADLE_PROJECT_<name>`
environment variables instead.

Gradle tasks write build outputs and can publish or install, so treat running a task as **Mutating**.

## Topics

### Command family

- ``Gradle``

### Tasks, flags, and properties

- ``GradleTask``
- ``GradleFlag``
- ``GradleWarningMode``
- ``GradleConsole``
- ``GradleProperty``
