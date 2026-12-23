import GitCLIKit
import SwiftyShell
import Testing

@Suite("GitCLI argv")
struct GitCLITests {
    private let git = GitCLI(context: ShellContext(environment: [:]), executablePath: "git")

    private func arguments(_ git: GitCLI) -> [String] {
        git.command().arguments
    }

    @Test("Each operation renders its whole argv")
    func operations() {
        #expect(arguments(git.version()) == ["--version"])
        #expect(arguments(git.initialize(path: "my repo")) == ["init", "my repo"])
        #expect(
            arguments(git.clone(url: "https://example.test/app.git", path: "app"))
                == ["clone", "https://example.test/app.git", "app"])
        #expect(
            arguments(git.clone(url: "https://example.test/app.git", path: "app", depth: 1))
                == ["clone", "--depth", "1", "https://example.test/app.git", "app"])
        #expect(arguments(git.status()) == ["status"])
        #expect(arguments(git.status(porcelain: true)) == ["status", "--porcelain"])
        #expect(arguments(git.add()) == ["add"])
        #expect(arguments(git.add(all: true)) == ["add", "-A"])
        #expect(arguments(git.commit(message: "-fix the build")) == ["commit", "-m", "-fix the build"])
        #expect(arguments(git.tag(name: "1.0.0", message: "Release")) == ["tag", "1.0.0", "-m", "Release"])
        #expect(
            arguments(git.tag(name: "1.0.0", message: "Release 1.0.0", annotate: true))
                == ["tag", "-a", "1.0.0", "-m", "Release 1.0.0"])
        #expect(arguments(git.push(remote: "origin")) == ["push", "origin"])
        #expect(arguments(git.push(remote: "origin", tags: true)) == ["push", "origin", "--tags"])
        #expect(
            arguments(git.push(remote: "origin", branch: "main", setUpstream: true))
                == ["push", "-u", "origin", "main"])
        #expect(arguments(git.log()) == ["log"])
        #expect(arguments(git.log(oneline: true, maxCount: 20)) == ["log", "--oneline", "-20"])
        #expect(arguments(git.revParse("HEAD")) == ["rev-parse", "HEAD"])
        #expect(arguments(git.revList("HEAD")) == ["rev-list", "HEAD"])
        #expect(arguments(git.revList("HEAD", count: true)) == ["rev-list", "--count", "HEAD"])
    }

    @Test("Operands that start with a dash stay operands")
    func leadingDash() {
        #expect(arguments(git.initialize(path: "-repo")) == ["init", "--", "-repo"])
        #expect(
            arguments(git.clone(url: "file:///tmp/app", path: "-app", depth: 1))
                == ["clone", "--depth", "1", "--", "file:///tmp/app", "-app"])
        #expect(
            arguments(git.tag(name: "-1", message: "Release", annotate: true))
                == ["tag", "-a", "-m", "Release", "--", "-1"])
        #expect(
            arguments(git.push(remote: "-up", branch: "main", setUpstream: true, tags: true))
                == ["push", "-u", "--tags", "--", "-up", "main"])
        #expect(arguments(git.revList("-x", count: true)) == ["rev-list", "--count", "--end-of-options", "-x"])
    }

    @Test("The repository persists across operations, in either call order, and renders once")
    func repository() {
        let expected = ["-C", "my app", "status"]
        #expect(arguments(git.repository("my app").status()) == expected)
        #expect(arguments(git.status().repository("my app")) == expected)
        #expect(arguments(git.repository("a").repository("my app").status()) == expected)
        #expect(arguments(git.repository("a").repository(nil).status()) == ["status"])
        #expect(arguments(git.repository("a").add().commit(message: "m")) == ["-C", "a", "commit", "-m", "m"])
    }

    @Test("A new operation drops the previous operands and trailing arguments")
    func replacement() {
        let previous = git.initialize(path: "-repo").trailingArguments(["--quiet"])
        #expect(arguments(previous) == ["init", "--quiet", "--", "-repo"])
        #expect(arguments(previous.version()) == ["--version"])
    }

    @Test("The escape hatches replace and extend the operation")
    func escapeHatches() {
        #expect(arguments(git.repository("a").custom(["fetch"])) == ["-C", "a", "fetch"])
        #expect(arguments(git.status().trailingArguments(["-b"]).trailingArguments(["-s"])) == ["status", "-s"])
        #expect(arguments(git.custom([])) == [])
    }
}
