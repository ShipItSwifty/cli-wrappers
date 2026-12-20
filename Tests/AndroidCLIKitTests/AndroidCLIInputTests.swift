import SwiftyShell
import Testing

@testable import AndroidCLIKit

@Suite("AndroidCLI input, devices, and environment")
struct AndroidCLIInputTests {
    private static func cli() -> AndroidCLI {
        AndroidCLI(context: ShellContext(environment: [:]), executablePath: "android")
    }

    @Test(
        "Every input, device, auth, and completion operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.inputTap(target: "text=Submit") }, ["input", "tap", "text=Submit"]),
            (
                { @Sendable in $0.inputTap(target: "id=submit,clickable=true", device: "emulator-5554", match: .first, wait: 2000) },
                ["input", "--device=emulator-5554", "tap", "--match=first", "--wait=2000", "id=submit,clickable=true"]
            ),
            ({ @Sendable in $0.inputText("user@example.com", selector: "id=email") }, ["input", "text", "user@example.com", "id=email"]),
            (
                { @Sendable in
                    $0.inputText("-5 items", selector: "id=count", device: "emulator-5554", submit: true, match: .single, wait: 500)
                },
                ["input", "--device=emulator-5554", "text", "--submit", "--match=single", "--wait=500", "-5 items", "id=count"]
            ),
            ({ @Sendable in $0.inputScroll(target: "id=list") }, ["input", "scroll", "id=list"]),
            (
                { @Sendable in
                    $0.inputScroll(
                        target: "id=list", device: "emulator-5554", direction: .down, until: "text=Settings", amount: 0.5, speed: 1200,
                        match: .first, wait: 1000)
                },
                [
                    "input", "--device=emulator-5554", "scroll", "--dir=down", "--until=text=Settings", "--amount=0.5", "--speed=1200",
                    "--match=first", "--wait=1000", "id=list",
                ]
            ),
            ({ @Sendable in $0.inputSwipe(target: "id=card") }, ["input", "swipe", "id=card"]),
            (
                { @Sendable in
                    $0.inputSwipe(
                        target: "id=card", device: "emulator-5554", direction: .left, distance: 0.75, speed: 800, match: .first, wait: 100)
                },
                [
                    "input", "--device=emulator-5554", "swipe", "--dir=left", "--distance=0.75", "--speed=800", "--match=first",
                    "--wait=100", "id=card",
                ]
            ),
            ({ @Sendable in $0.inputKey(.back) }, ["input", "key", "back"]),
            (
                { @Sendable in $0.inputKey(.volumeDown, device: "emulator-5554", alt: true, ctrl: true, shift: true) },
                ["input", "--device=emulator-5554", "key", "--alt", "--ctrl", "--shift", "volume-down"]
            ),
            ({ @Sendable in $0.inputKey(AndroidCLIInputKey(code: 3)) }, ["input", "key", "3"]),
            ({ @Sendable in $0.deviceHub() }, ["device", "hub"]),
            (
                { @Sendable in $0.deviceHub(device: "medium_phone", codec: .vp9) },
                ["device", "hub", "--codec=vp9", "--device=medium_phone"]
            ),
            ({ @Sendable in $0.deviceRemoteProjects() }, ["device", "remote", "projects"]),
            ({ @Sendable in $0.deviceRemoteProjects(all: true) }, ["device", "remote", "projects", "--all"]),
            ({ @Sendable in $0.deviceRemoteModels() }, ["device", "remote", "models"]),
            (
                { @Sendable in $0.deviceRemoteModels(project: "example-project") },
                ["device", "remote", "--project=example-project", "models"]
            ),
            ({ @Sendable in $0.deviceRemoteCreate() }, ["device", "remote", "create"]),
            (
                { @Sendable in $0.deviceRemoteCreate(model: "tokay/34", connect: false, project: "example-project") },
                ["device", "remote", "--project=example-project", "create", "--connect=false", "tokay/34"]
            ),
            (
                { @Sendable in $0.deviceRemoteCreate(model: "tokay/34", connect: true) },
                ["device", "remote", "create", "--connect", "tokay/34"]
            ),
            ({ @Sendable in $0.deviceRemoteList() }, ["device", "remote", "list"]),
            (
                { @Sendable in $0.deviceRemoteList(reservationID: "abc123", all: true, short: true, project: "example-project") },
                ["device", "remote", "--project=example-project", "list", "--all", "--short", "abc123"]
            ),
            ({ @Sendable in $0.deviceRemoteConnect(reservationID: "abc123") }, ["device", "remote", "connect", "abc123"]),
            (
                { @Sendable in $0.deviceRemoteDisconnect(reservationID: "abc123", project: "example-project") },
                ["device", "remote", "--project=example-project", "disconnect", "abc123"]
            ),
            (
                { @Sendable in $0.deviceRemoteExtend(reservationID: "abc123", duration: 30) },
                ["device", "remote", "extend", "--duration=30", "abc123"]
            ),
            ({ @Sendable in $0.deviceRemoteRemove(reservationID: "abc123") }, ["device", "remote", "remove", "abc123"]),
            ({ @Sendable in $0.authStatus() }, ["auth", "status"]),
            ({ @Sendable in $0.authLogout() }, ["auth", "logout"]),
            ({ @Sendable in $0.completion() }, ["completion"]),
            ({ @Sendable in $0.completion(shell: .zsh) }, ["completion", "zsh"]),
        ] as [(@Sendable (AndroidCLI) -> AndroidCLI, [String])]
    )
    func operations(build: @Sendable (AndroidCLI) -> AndroidCLI, expected: [String]) {
        let command = build(Self.cli()).command()
        #expect(command.executableName == "android")
        #expect(command.arguments == expected)
    }

    @Test("An operation's device stays with that operation; global options persist")
    func deviceScope() {
        #expect(
            Self.cli().sdk("/sdk").inputTap(target: "text=Go", device: "emulator-5554").layout().command().arguments == [
                "--sdk=/sdk", "layout",
            ])
        #expect(
            Self.cli().deviceRemoteList(project: "example-project").trailingArguments(["--extra"]).deviceRemoteModels()
                .command().arguments == ["device", "remote", "models"])
    }

    @Test("Value sets carry the tool's values")
    func values() {
        #expect(AndroidCLIInputMatch.allCases.map(\.rawValue) == ["single", "first"])
        #expect(AndroidCLIInputDirection.allCases.map(\.rawValue) == ["up", "down", "left", "right"])
        #expect(AndroidCLIVideoCodec.allCases.map(\.rawValue) == ["avc", "hevc", "vp8", "vp9", "av01"])
        #expect(
            [
                AndroidCLIInputKey.back, .home, .recents, .power, .volumeUp, .volumeDown, .enter, .tab, .escape,
            ].map(\.rawValue) == ["back", "home", "recents", "power", "volume-up", "volume-down", "enter", "tab", "esc"])
        #expect(AndroidCLIInputKey("KEYCODE_MENU").rawValue == "KEYCODE_MENU")
    }
}
