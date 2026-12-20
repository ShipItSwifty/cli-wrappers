import SwiftyShell
import Testing

@testable import ZipalignKit

@Suite("Zipalign")
struct ZipalignTests {
    private static func zipalign() -> Zipalign {
        Zipalign(context: ShellContext(environment: [:]), executablePath: "zipalign")
    }

    // MARK: - Executable

    @Test("A build-tools version resolves build-tools/<version>/zipalign under the SDK root, else PATH")
    func executableResolution() {
        let exists: (String) -> Bool = { $0 == "/sdk/build-tools/37.0.0/zipalign" }
        #expect(
            Zipalign.resolveExecutable(buildToolsVersion: "37.0.0", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists)
                == "/sdk/build-tools/37.0.0/zipalign")
        #expect(
            Zipalign.resolveExecutable(buildToolsVersion: "37.0.0", environment: ["ANDROID_SDK_ROOT": "/sdk"], fileExists: exists)
                == "/sdk/build-tools/37.0.0/zipalign")
        #expect(
            Zipalign.resolveExecutable(buildToolsVersion: "36.1.0", environment: ["ANDROID_HOME": "/sdk"], fileExists: exists) == "zipalign"
        )
        #expect(
            Zipalign.resolveExecutable(buildToolsVersion: nil, environment: ["ANDROID_HOME": "/sdk"], fileExists: { _ in true })
                == "zipalign")
    }

    @Test("An explicit executable path is used unchanged")
    func explicitExecutable() {
        #expect(
            Zipalign.resolveExecutable(
                "/opt/zipalign", buildToolsVersion: "37.0.0", environment: ["ANDROID_HOME": "/sdk"], fileExists: { _ in true })
                == "/opt/zipalign")
        let context = ShellContext(environment: ["ANDROID_HOME": "/sdk"])
        #expect(
            Zipalign(context: context, executablePath: "/opt/zipalign", buildToolsVersion: "37.0.0").check("a.apk", alignment: 4).command()
                .executableName == "/opt/zipalign")
        #expect(Self.zipalign().check("a.apk", alignment: 4).command().executableName == "zipalign")
    }

    // MARK: - Operations

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.align("in.apk", output: "out.apk", alignment: 4) }, ["4", "in.apk", "out.apk"]),
            (
                { @Sendable in
                    $0.align("in.apk", output: "out.apk", alignment: 4, pageAlignment: .sharedLibraries4KB, overwrite: true, zopfli: true)
                },
                ["-f", "-p", "-z", "4", "in.apk", "out.apk"]
            ),
            (
                { @Sendable in $0.align("in.apk", output: "out.apk", alignment: 4, pageAlignment: .sharedLibraries(.kb16)) },
                ["-P", "16", "4", "in.apk", "out.apk"]
            ),
            ({ @Sendable in $0.check("app.apk", alignment: 4) }, ["-c", "4", "app.apk"]),
            ({ @Sendable in $0.check("app.apk", alignment: 4, pageAlignment: .sharedLibraries4KB) }, ["-c", "-p", "4", "app.apk"]),
            (
                { @Sendable in $0.check("app.apk", alignment: 4, pageAlignment: .sharedLibraries(.kb64)) },
                ["-c", "-P", "64", "4", "app.apk"]
            ),
        ] as [(@Sendable (Zipalign) -> Zipalign, [String])]
    )
    func operations(build: @Sendable (Zipalign) -> Zipalign, expected: [String]) {
        let command = build(Self.zipalign()).command()
        #expect(command.executableName == "zipalign")
        #expect(command.arguments == expected)
    }

    @Test("Page alignments render -p or -P with a size the tool accepts")
    func pageAlignments() {
        #expect(ZipalignPageAlignment.sharedLibraries4KB.arguments == ["-p"])
        #expect(
            ZipalignPageSize.allCases.map { ZipalignPageAlignment.sharedLibraries($0).arguments } == [
                ["-P", "4"], ["-P", "16"], ["-P", "64"],
            ])
    }

    @Test("A path with spaces stays one argument and leading-dash paths put -- before the alignment")
    func pathValues() {
        #expect(
            Self.zipalign().align("/tmp/Example App/in.apk", output: "/tmp/Example App/out.apk", alignment: 4).command().arguments == [
                "4", "/tmp/Example App/in.apk", "/tmp/Example App/out.apk",
            ])
        #expect(Self.zipalign().check("-app.apk", alignment: 4).command().arguments == ["-c", "--", "4", "-app.apk"])
        #expect(
            Self.zipalign().verbose().align("in.apk", output: "-out.apk", alignment: 4, overwrite: true).trailingArguments(["-x"])
                .command().arguments == ["-f", "-v", "-x", "--", "4", "in.apk", "-out.apk"])
    }

    @Test("Selecting another operation drops the previous one, its operands, and its trailing arguments")
    func operationsReplace() {
        #expect(
            Self.zipalign().align("in.apk", output: "out.apk", alignment: 4, overwrite: true).check("out.apk", alignment: 4).command()
                .arguments == ["-c", "4", "out.apk"])
        #expect(
            Self.zipalign().check("a.apk", alignment: 4).trailingArguments(["-x"]).align("a.apk", output: "b.apk", alignment: 4).command()
                .arguments == ["4", "a.apk", "b.apk"])
    }

    // MARK: - Options

    @Test("verbose renders after the operation's flags and persists in either call order")
    func verbose() {
        #expect(Self.zipalign().verbose().check("app.apk", alignment: 4).command().arguments == ["-c", "-v", "4", "app.apk"])
        #expect(
            Self.zipalign().align("in.apk", output: "out.apk", alignment: 4, overwrite: true, zopfli: true).verbose().command().arguments
                == [
                    "-f", "-z", "-v", "4", "in.apk", "out.apk",
                ])
        #expect(
            Self.zipalign().verbose().check("a.apk", alignment: 4).align("a.apk", output: "b.apk", alignment: 4).command().arguments == [
                "-v", "4", "a.apk", "b.apk",
            ])
    }

    @Test("verbose is idempotent and can be turned off")
    func verboseTwice() {
        #expect(Self.zipalign().verbose().verbose().check("a.apk", alignment: 4).command().arguments == ["-c", "-v", "4", "a.apk"])
        #expect(Self.zipalign().verbose().verbose(false).check("a.apk", alignment: 4).command().arguments == ["-c", "4", "a.apk"])
    }

    // MARK: - Escape hatches

    @Test("custom selects an unmodelled invocation after -v")
    func custom() {
        #expect(Self.zipalign().custom(["-c", "-P", "16", "4", "a.apk"]).command().arguments == ["-c", "-P", "16", "4", "a.apk"])
        #expect(Self.zipalign().verbose().custom(["-c", "4", "a.apk"]).command().arguments == ["-v", "-c", "4", "a.apk"])
        #expect(Self.zipalign().check("a.apk", alignment: 4).custom([]).command().arguments.isEmpty)
    }

    @Test("trailingArguments go before the operands and replace earlier ones")
    func trailingArguments() {
        #expect(
            Self.zipalign().check("app.apk", alignment: 4).trailingArguments(["-x"]).command().arguments == ["-c", "-x", "4", "app.apk"])
        #expect(
            Self.zipalign().check("app.apk", alignment: 4).trailingArguments(["-a"]).trailingArguments(["-b"]).command().arguments == [
                "-c", "-b", "4", "app.apk",
            ])
        #expect(Self.zipalign().check("app.apk", alignment: 4).trailingArguments([]).command().arguments == ["-c", "4", "app.apk"])
        #expect(Self.zipalign().custom(["-c"]).trailingArguments(["4", "a.apk"]).command().arguments == ["-c", "4", "a.apk"])
    }
}
