import NodeCLIKit
import SwiftyShell
import Testing

@Suite("JestOption argv")
struct JestOptionTests {
    @Test(
        "Each option renders its flag, values as --name=value",
        arguments: [
            (.json, ["--json"]),
            (.outputFile("build/jest results.json"), ["--outputFile=build/jest results.json"]),
            (.testNamePattern("-dash name"), ["--testNamePattern=-dash name"]),
            (.runTestsByPath([]), []),
            (.runTestsByPath(["a.test.js", "b c.test.js"]), ["--runTestsByPath", "a.test.js", "b c.test.js"]),
            (.runTestsByPath(["-dash.test.js", "/work/-dash.test.js"]), ["--runTestsByPath", "./-dash.test.js", "/work/-dash.test.js"]),
            (JestOption("--maxWorkers", "2"), ["--maxWorkers", "2"]),
        ] as [(JestOption, [String])]
    )
    func arguments(option: JestOption, expected: [String]) {
        #expect(option.arguments == expected)
    }
}
