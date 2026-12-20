import Foundation
import Testing

@testable import XcodeMCPProtocol

@Suite("XcodeMCPFileTools")
struct XcodeMCPFileToolsTests {
    private static func arguments(_ call: some XcodeMCPToolCall) throws -> MCPJSONValue {
        .object(try call.arguments())
    }

    private static func output<Call: XcodeMCPToolCall>(_ call: Call.Type, _ json: String) throws -> Call.Output {
        let structured = try JSONDecoder().decode(MCPJSONValue.self, from: Data(json.utf8))
        return try Call.decodeOutput(from: MCPCallToolResult(structuredContent: structured))
    }

    @Test("XcodeRead has its wire name and encodes only the fields that are set")
    func xcodeReadArguments() throws {
        #expect(XcodeMCPTools.XcodeRead.name.rawValue == "XcodeRead")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeRead(scope: .tab("windowtab1"), filePath: "example-filePath"))
                == ["tabIdentifier": "windowtab1", "filePath": "example-filePath"])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeRead(scope: .workspace("ws-1"), filePath: "example-filePath", limit: 2, offset: 2))
                == ["workspaceIdentifier": "ws-1", "filePath": "example-filePath", "limit": 2, "offset": 2])
    }

    @Test("XcodeRead decodes a minimal and a full result")
    func xcodeReadOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeRead.self,
            #"{"content":"example","filePath":"example","fileSize":3,"linesRead":3,"startLine":3,"totalLines":3}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeRead.self,
            #"{"content":"example","filePath":"example","fileSize":3,"linesRead":3,"message":"example","startLine":3,"totalLines":3}"#
        )
        #expect(full.message != nil)
    }

    @Test("XcodeWrite has its wire name and encodes only the fields that are set")
    func xcodeWriteArguments() throws {
        #expect(XcodeMCPTools.XcodeWrite.name.rawValue == "XcodeWrite")
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeWrite(scope: .tab("windowtab1"), content: "example-content", filePath: "example-filePath"))
                == ["tabIdentifier": "windowtab1", "content": "example-content", "filePath": "example-filePath"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeWrite(scope: .workspace("ws-1"), content: "example-content", filePath: "example-filePath"))
                == ["workspaceIdentifier": "ws-1", "content": "example-content", "filePath": "example-filePath"])
    }

    @Test("XcodeWrite decodes a minimal and a full result")
    func xcodeWriteOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeWrite.self,
            #"{"bytesWritten":3,"filePath":"example","linesWritten":3,"message":"example","success":true,"wasExistingFile":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeWrite.self,
            #"{"absolutePath":"example","bytesWritten":3,"filePath":"example","linesWritten":3,"message":"example","success":true,"wasExistingFile":true}"#
        )
        #expect(full.absolutePath != nil)
    }

    @Test("XcodeUpdate has its wire name and encodes only the fields that are set")
    func xcodeUpdateArguments() throws {
        #expect(XcodeMCPTools.XcodeUpdate.name.rawValue == "XcodeUpdate")
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeUpdate(
                    scope: .tab("windowtab1"), filePath: "example-filePath", newString: "example-newString", oldString: "example-oldString")
            )
                == [
                    "tabIdentifier": "windowtab1", "filePath": "example-filePath", "newString": "example-newString",
                    "oldString": "example-oldString",
                ])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeUpdate(
                    scope: .workspace("ws-1"), filePath: "example-filePath", newString: "example-newString", oldString: "example-oldString",
                    replaceAll: true))
                == [
                    "workspaceIdentifier": "ws-1", "filePath": "example-filePath", "newString": "example-newString",
                    "oldString": "example-oldString", "replaceAll": true,
                ])
    }

    @Test("XcodeUpdate decodes a minimal and a full result")
    func xcodeUpdateOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeUpdate.self,
            #"{"editsApplied":3,"filePath":"example","modifiedContentLength":3,"originalContentLength":3,"success":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeUpdate.self,
            #"{"editsApplied":3,"filePath":"example","message":"example","modifiedContentLength":3,"originalContentLength":3,"success":true}"#
        )
        #expect(full.message != nil)
    }

    @Test("XcodeRM has its wire name and encodes only the fields that are set")
    func xcodeRMArguments() throws {
        #expect(XcodeMCPTools.XcodeRM.name.rawValue == "XcodeRM")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeRM(scope: .tab("windowtab1"), path: "example-path"))
                == ["tabIdentifier": "windowtab1", "path": "example-path"])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeRM(scope: .workspace("ws-1"), path: "example-path", deleteFiles: true, recursive: true))
                == ["workspaceIdentifier": "ws-1", "path": "example-path", "deleteFiles": true, "recursive": true])
    }

    @Test("XcodeRM decodes a minimal and a full result")
    func xcodeRMOutput() throws {
        _ = try Self.output(XcodeMCPTools.XcodeRM.self, #"{"message":"example","removedPath":"example","success":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeRM.self,
            #"{"message":"example","removedPath":"example","success":true}"#
        )
        _ = full
    }

    @Test("XcodeMV has its wire name and encodes only the fields that are set")
    func xcodeMVArguments() throws {
        #expect(XcodeMCPTools.XcodeMV.name.rawValue == "XcodeMV")
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeMV(
                    scope: .tab("windowtab1"), destinationPath: "example-destinationPath", sourcePath: "example-sourcePath"))
                == ["tabIdentifier": "windowtab1", "destinationPath": "example-destinationPath", "sourcePath": "example-sourcePath"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeMV(
                    scope: .workspace("ws-1"), destinationPath: "example-destinationPath", sourcePath: "example-sourcePath",
                    operation: .move, overwriteExisting: true))
                == [
                    "workspaceIdentifier": "ws-1", "destinationPath": "example-destinationPath", "sourcePath": "example-sourcePath",
                    "operation": "move", "overwriteExisting": true,
                ])
    }

    @Test("XcodeMV decodes a minimal and a full result")
    func xcodeMVOutput() throws {
        _ = try Self.output(XcodeMCPTools.XcodeMV.self, #"{"message":"example","operation":"example","success":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeMV.self,
            #"{"destinationFinalPath":"example","message":"example","operation":"example","sourceOriginalPath":"example","success":true}"#
        )
        #expect(full.destinationFinalPath != nil)
        #expect(full.sourceOriginalPath != nil)
    }

    @Test("XcodeMakeDir has its wire name and encodes only the fields that are set")
    func xcodeMakeDirArguments() throws {
        #expect(XcodeMCPTools.XcodeMakeDir.name.rawValue == "XcodeMakeDir")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeMakeDir(scope: .tab("windowtab1"), directoryPath: "example-directoryPath"))
                == ["tabIdentifier": "windowtab1", "directoryPath": "example-directoryPath"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeMakeDir(
                    scope: .workspace("ws-1"), directoryPath: "example-directoryPath", directoryKind: "example-directoryKind"))
                == ["workspaceIdentifier": "ws-1", "directoryPath": "example-directoryPath", "directoryKind": "example-directoryKind"])
    }

    @Test("XcodeMakeDir decodes a minimal and a full result")
    func xcodeMakeDirOutput() throws {
        _ = try Self.output(XcodeMCPTools.XcodeMakeDir.self, #"{"message":"example","success":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeMakeDir.self,
            #"{"createdPath":"example","message":"example","success":true}"#
        )
        #expect(full.createdPath != nil)
    }

    @Test("XcodeLS has its wire name and encodes only the fields that are set")
    func xcodeLSArguments() throws {
        #expect(XcodeMCPTools.XcodeLS.name.rawValue == "XcodeLS")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeLS(scope: .tab("windowtab1"), path: "example-path"))
                == ["tabIdentifier": "windowtab1", "path": "example-path"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeLS(scope: .workspace("ws-1"), path: "example-path", ignore: ["example-ignoreItem"], recursive: true))
                == ["workspaceIdentifier": "ws-1", "path": "example-path", "ignore": ["example-ignoreItem"], "recursive": true])
    }

    @Test("XcodeLS decodes a minimal and a full result")
    func xcodeLSOutput() throws {
        _ = try Self.output(XcodeMCPTools.XcodeLS.self, #"{"items":["example"],"path":"example"}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeLS.self,
            #"{"items":["example"],"message":"example","packageDependencies":["example"],"path":"example"}"#
        )
        #expect(full.message != nil)
        #expect(full.packageDependencies != nil)
    }

    @Test("XcodeGlob has its wire name and encodes only the fields that are set")
    func xcodeGlobArguments() throws {
        #expect(XcodeMCPTools.XcodeGlob.name.rawValue == "XcodeGlob")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeGlob(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeGlob(scope: .workspace("ws-1"), path: "example-path", pattern: "example-pattern"))
                == ["workspaceIdentifier": "ws-1", "path": "example-path", "pattern": "example-pattern"])
    }

    @Test("XcodeGlob decodes a minimal and a full result")
    func xcodeGlobOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeGlob.self,
            #"{"matches":["example"],"pattern":"example","searchPath":"example","totalFound":3,"truncated":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeGlob.self,
            #"{"matches":["example"],"message":"example","packageDependencies":["example"],"pattern":"example","searchPath":"example","totalFound":3,"truncated":true}"#
        )
        #expect(full.message != nil)
        #expect(full.packageDependencies != nil)
    }

    @Test("XcodeGrep has its wire name and encodes only the fields that are set")
    func xcodeGrepArguments() throws {
        #expect(XcodeMCPTools.XcodeGrep.name.rawValue == "XcodeGrep")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeGrep(scope: .tab("windowtab1"), pattern: "example-pattern"))
                == ["tabIdentifier": "windowtab1", "pattern": "example-pattern"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeGrep(
                    scope: .workspace("ws-1"), pattern: "example-pattern", glob: "example-glob", headLimit: 2, ignoreCase: true,
                    linesAfter: 2, linesBefore: 2, linesContext: 2, multiline: true, outputMode: .content, path: "example-path",
                    showLineNumbers: true, type: "example-type"))
                == [
                    "workspaceIdentifier": "ws-1", "pattern": "example-pattern", "glob": "example-glob", "headLimit": 2, "ignoreCase": true,
                    "linesAfter": 2, "linesBefore": 2, "linesContext": 2, "multiline": true, "outputMode": "content",
                    "path": "example-path", "showLineNumbers": true, "type": "example-type",
                ])
    }

    @Test("XcodeGrep decodes a minimal and a full result")
    func xcodeGrepOutput() throws {
        _ = try Self.output(
            XcodeMCPTools.XcodeGrep.self,
            #"{"matchCount":3,"pattern":"example","results":["example"],"searchPath":"example","truncated":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeGrep.self,
            #"{"matchCount":3,"message":"example","packageDependencies":["example"],"pattern":"example","results":["example"],"searchPath":"example","truncated":true}"#
        )
        #expect(full.message != nil)
        #expect(full.packageDependencies != nil)
    }

    @Test("XcodeGetCurrentFile has its wire name and encodes only the fields that are set")
    func xcodeGetCurrentFileArguments() throws {
        #expect(XcodeMCPTools.XcodeGetCurrentFile.name.rawValue == "XcodeGetCurrentFile")
        #expect(
            try Self.arguments(XcodeMCPTools.XcodeGetCurrentFile(scope: .tab("windowtab1")))
                == ["tabIdentifier": "windowtab1"])
        #expect(
            try Self.arguments(
                XcodeMCPTools.XcodeGetCurrentFile(
                    scope: .workspace("ws-1"), includeContent: true, includeSelection: true, limit: 2, offset: 2))
                == ["workspaceIdentifier": "ws-1", "includeContent": true, "includeSelection": true, "limit": 2, "offset": 2])
    }

    @Test("XcodeGetCurrentFile decodes a minimal and a full result")
    func xcodeGetCurrentFileOutput() throws {
        _ = try Self.output(XcodeMCPTools.XcodeGetCurrentFile.self, #"{"isEditable":true}"#)
        let full = try Self.output(
            XcodeMCPTools.XcodeGetCurrentFile.self,
            #"{"content":"example","filePath":"example","isEditable":true,"linesRead":3,"selection":{"characterRange":{"k":"v"},"lineRange":{"k":"v"},"text":"example"},"startLine":3,"totalLines":3}"#
        )
        #expect(full.content != nil)
        #expect(full.filePath != nil)
        #expect(full.linesRead != nil)
        #expect(full.selection != nil)
        #expect(full.startLine != nil)
        #expect(full.totalLines != nil)
    }
}
