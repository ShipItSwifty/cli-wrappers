import Testing

@testable import LLVMCovKit

struct LLVMCovTests {
    @Test(
        "Builds coverage reports and source displays",
        arguments: [
            (
                { @Sendable in $0.report(binary: "App", instrumentProfile: "coverage.profdata") },
                ["llvm-cov", "report", "-instr-profile=coverage.profdata", "App"]
            ),
            ({ @Sendable in $0.report(binary: "App") }, ["llvm-cov", "report", "App"]),
            (
                { @Sendable in $0.show(binary: "App", instrumentProfile: "coverage.profdata") },
                ["llvm-cov", "show", "-instr-profile=coverage.profdata", "App"]
            ),
            ({ @Sendable in $0.show(binary: "App") }, ["llvm-cov", "show", "App"]),
        ] as [(@Sendable (LLVMCov) -> LLVMCov, [String])]
    )
    func operations(build: @Sendable (LLVMCov) -> LLVMCov, expected: [String]) {
        let command = build(LLVMCov(context: .init(environment: [:]), executablePath: "xcrun")).command()
        #expect(command.executableName == "xcrun")
        #expect(command.arguments == expected)
    }
}
