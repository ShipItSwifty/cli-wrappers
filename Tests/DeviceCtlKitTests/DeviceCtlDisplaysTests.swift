import Foundation
import SwiftyShell
import Testing

@testable import DeviceCtlKit

/// Builds one display object. Pass `nil` to omit a key entirely, as devicectl does.
private func display(
    id: String, name: String = "LCD", primary: Bool? = nil, active: Bool? = nil, backlight: String? = "activeOn",
    type: String = #"{"integrated": {}}"#, size: String = "[1320, 2868]"
) -> String {
    var members = [
        #""uniqueId": "\#(id)""#, #""name": "\#(name)""#, #""type": \#(type)"#, #""nativeSize": \#(size)"#, #""pointScale": 3"#,
        #""currentOrientation": "rot0""#, #""displayId": 1"#,
    ]
    if let primary { members.append(#""primary": \#(primary)"#) }
    if let active { members.append(#""active": \#(active)"#) }
    if let backlight { members.append(#""backlightState": "\#(backlight)""#) }
    return "{" + members.joined(separator: ",") + "}"
}

private func document(_ displays: [String], backlight: String = "activeOn") -> Data {
    let body = """
        {"info": {"commandType": "devicectl.device.info.displays", "jsonVersion": 5, "outcome": "success", "version": "1.0"},
         "result": {"backlightState": "\(backlight)", "displays": [\(displays.joined(separator: ","))],
                    "orientation": {"currentDeviceOrientation": "unknown"}}}
        """
    return Data(body.utf8)
}

@Suite("DeviceCtl displays result")
struct DeviceCtlDisplaysTests {
    @Test("Two displays, one active")
    func twoDisplaysOneActive() throws {
        let result = try DeviceCtlDisplays(
            jsonOutput: document([
                display(id: "A", primary: true, active: true),
                display(id: "B", name: "Cover", primary: false, active: false, backlight: "inactive", size: "[720, 1280]"),
            ]))
        #expect(result.displays.count == 2)
        #expect(result.displays.map(\.active) == [true, false])
        #expect(result.activeDisplays.map(\.uniqueID) == ["A"])
        #expect(result.displays[0].primary == true)
        #expect(result.displays[1].backlightState == "inactive")
        #expect(result.displays[1].nativeSize == DeviceCtlDisplaySize(width: 720, height: 1280))
        #expect(result.displays[0].type == .integrated)
        #expect(result.backlightState == "activeOn")
    }

    @Test("Both displays active")
    func bothActive() throws {
        let result = try DeviceCtlDisplays(
            jsonOutput: document([display(id: "A", primary: true, active: true), display(id: "B", primary: false, active: true)]))
        #expect(result.activeDisplays.map(\.uniqueID) == ["A", "B"])
    }

    @Test("Neither display active")
    func neitherActive() throws {
        let result = try DeviceCtlDisplays(
            jsonOutput: document([display(id: "A", primary: true, active: false), display(id: "B", primary: false, active: false)]))
        #expect(result.displays.map(\.active) == [false, false])
        #expect(result.activeDisplays.isEmpty)
    }

    @Test("A missing active key is nil, never false")
    func activeKeyMissing() throws {
        let result = try DeviceCtlDisplays(jsonOutput: document([display(id: "A", primary: true)]))
        #expect(result.displays[0].active == nil)
        #expect(result.activeDisplays.isEmpty)
    }

    @Test("Missing primary and backlight keys are nil")
    func otherKeysMissing() throws {
        let result = try DeviceCtlDisplays(jsonOutput: document([display(id: "A", backlight: nil)]))
        #expect(result.displays[0].primary == nil)
        #expect(result.displays[0].backlightState == nil)
    }

    @Test("A third resizable display of another kind decodes next to the others")
    func thirdResizableDisplay() throws {
        let result = try DeviceCtlDisplays(
            jsonOutput: document([
                display(id: "A", primary: true, active: true),
                display(id: "B", primary: false, active: false, type: #"{"external": {}}"#),
                display(id: "C", name: "Resizable", primary: false, active: true, type: #"{"resizable": {}}"#, size: "[1024.5, 768]"),
            ]))
        #expect(result.displays.map(\.type) == [.integrated, .external, .other("resizable")])
        #expect(result.displays[2].name == "Resizable")
        #expect(result.displays[2].nativeSize == DeviceCtlDisplaySize(width: 1024.5, height: 768))
        #expect(result.activeDisplays.map(\.uniqueID) == ["A", "C"])
    }

    @Test("No displays decodes to an empty list")
    func noDisplays() throws {
        let data = Data(#"{"info": {}, "result": {"backlightState": "off"}}"#.utf8)
        let result = try DeviceCtlDisplays(jsonOutput: data)
        #expect(result.displays.isEmpty)
        #expect(result.backlightState == "off")
    }

    @Test(
        "Malformed JSON throws a decoding error",
        arguments: [
            "not json", "", "[]", #"{"info": {}}"#, #"{"result": {"displays": "x"}}"#,
            #"{"error": {"code": 1}, "info": {"outcome": "failed"}}"#, #"{"result": {"displays": [{"nativeSize": [1]}]}}"#,
            #"{"result": {"displays": [{"nativeSize": [1, 2, 3]}]}}"#, #"{"result": {"displays": [{"type": {}}]}}"#,
            #"{"result": {"displays": [{"active": "yes"}]}}"#,
        ])
    func malformed(text: String) {
        #expect(throws: DecodingError.self) { try DeviceCtlDisplays(jsonOutput: Data(text.utf8)) }
    }

    @Test("--stream stays plain argv and is documented as text output")
    func streamFlag() {
        let arguments = DeviceCtl(context: ShellContext(environment: [:])).displays(device: "D", stream: true).command().arguments
        #expect(arguments == ["devicectl", "device", "info", "displays", "--device", "D", "--stream"])
    }
}
