import Testing

@testable import XcodeMCPProtocol

extension XcodeMCPSchemaConformanceTests {
    /// Every group's entries.
    static var allEntries: [Entry] {
        entries + projectAndFileToolsEntries + buildAndTestToolsEntries + localizationAndDeviceToolsEntries
    }

    @Test("Every tool in the saved tools/list is typed, and every typed tool in it is checked for input and output")
    func coverage() throws {
        let captured = try Self.loadTools()
        let typed = Self.allEntries.map(\.name.rawValue)
        #expect(Set(typed).count == typed.count, "A typed tool has two conformance entries")
        let capturedNames = Set(captured.map(\.name))
        #expect(
            capturedNames.subtracting(typed).isEmpty,
            "Tools in the saved tools/list with no typed call: \(capturedNames.subtracting(typed).sorted())")
        let withOutputSchema = Set(captured.filter { $0.outputSchema != nil }.map(\.name))
        let checked = Set(typed).intersection(withOutputSchema)
        #expect(
            withOutputSchema.subtracting(checked).isEmpty,
            "Tools with an outputSchema whose output decoding is not checked: \(withOutputSchema.subtracting(checked).sorted())")
        let skipped = Set(typed).subtracting(capturedNames).sorted()
        print(
            "XcodeMCPSchemaConformance: \(Set(typed).intersection(capturedNames).count) typed tools verified, "
                + "\(checked.count) output schemas decoded, \(skipped.count) skipped (not in the saved tools/list): "
                + skipped.joined(separator: ", "))
    }
}
