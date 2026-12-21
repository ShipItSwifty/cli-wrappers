import SwiftyShell
import Testing

@testable import CodesignKit

typealias CodesignBuilder = @Sendable (Codesign) -> Codesign

@Suite("Codesign")
struct CodesignTests {
    private static func codesign() -> Codesign {
        Codesign(context: ShellContext(environment: [:]), executablePath: "codesign")
    }

    @Test(
        "Every operation emits its full argv",
        arguments: [
            ({ @Sendable in $0.sign("A.app", identity: "-") }, ["--sign", "-", "--", "A.app"]),
            (
                { @Sendable in $0.sign("A.app", identity: "-", force: true, timestamp: .disabled) },
                ["--force", "--sign", "-", "--timestamp=none", "--", "A.app"]
            ),
            (
                {
                    @Sendable in
                    $0.sign(
                        "A.app", identity: "Apple Distribution", force: true, entitlements: "e.plist", options: [.runtime, .library],
                        timestamp: .defaultServer, keychain: "ci.keychain", deep: true, preserveMetadata: [.identifier, .launchConstraints])
                },
                [
                    "--force", "--sign", "Apple Distribution", "--entitlements", "e.plist", "--options", "runtime,library", "--timestamp",
                    "--keychain", "ci.keychain", "--deep", "--preserve-metadata=identifier,launch-constraints", "--", "A.app",
                ]
            ),
            ({ @Sendable in $0.verify("A.app") }, ["--verify", "--", "A.app"]),
            (
                { @Sendable in $0.verify("A.app", deep: true, strict: [.all], verbose: 2) },
                ["--verify", "--verbose=2", "--deep", "--strict=all", "--", "A.app"]
            ),
            ({ @Sendable in $0.display("A.app") }, ["--display", "--", "A.app"]),
            ({ @Sendable in $0.display("A.app", verbose: 4) }, ["--display", "--verbose=4", "--", "A.app"]),
            ({ @Sendable in $0.display("A.app", entitlements: .standardOutput()) }, ["--display", "--entitlements", "-", "--", "A.app"]),
            (
                { @Sendable in $0.display("A.app", entitlements: .standardOutput(format: .xml)) },
                ["--display", "--entitlements", "-", "--xml", "--", "A.app"]
            ),
            (
                { @Sendable in $0.display("A.app", entitlements: .standardOutput(format: .xml), verbose: 4) },
                ["--display", "--verbose=4", "--entitlements", "-", "--xml", "--", "A.app"]
            ),
            (
                { @Sendable in $0.display("A.app", entitlements: .file("/tmp/e.der", format: .der)) },
                ["--display", "--entitlements", "/tmp/e.der", "--der", "--", "A.app"]
            ),
            ({ @Sendable in $0.removeSignature("A.app") }, ["--remove-signature", "--", "A.app"]),
        ] as [(CodesignBuilder, [String])]
    )
    func operations(build: CodesignBuilder, expected: [String]) {
        #expect(build(Self.codesign()).command().arguments == expected)
    }

    @Test(
        "Every signing option renders in order after the identity",
        arguments: [
            (
                {
                    @Sendable in
                    $0.sign(
                        "A.app", identity: "Apple Development", force: true, identifier: "com.example.app", prefix: "com.example.",
                        requirements: .source("designated => anchor apple generic"), entitlements: "e.plist", options: [.runtime],
                        runtimeVersion: "15.0", timestamp: .server("https://timestamp.example.test"), keychain: "ci.keychain", deep: true,
                        preserveMetadata: [.entitlements], detached: "A.sig", pageSize: 4096, bundleVersion: "A", fileList: .standardOutput,
                        generateEntitlementDER: true, forceLibraryEntitlements: true, launchConstraintSelf: "self.plist",
                        launchConstraintParent: "parent.plist", launchConstraintResponsible: "responsible.plist",
                        libraryConstraint: "library.plist", enforceConstraintValidity: true, outputDetachedCertificates: "certs.bin",
                        keepRootDetachedCertificates: true, stripDisallowedXattrs: true, singleThreadedSigning: true, dryRun: true,
                        verbose: 3)
                },
                [
                    "--force", "--sign", "Apple Development", "--identifier", "com.example.app", "--prefix", "com.example.",
                    "--requirements",
                    "=designated => anchor apple generic", "--entitlements", "e.plist", "--options", "runtime", "--runtime-version", "15.0",
                    "--timestamp=https://timestamp.example.test", "--keychain", "ci.keychain", "--deep", "--preserve-metadata=entitlements",
                    "--detached", "A.sig", "--pagesize", "4096", "--bundle-version", "A", "--file-list", "-", "--generate-entitlement-der",
                    "--force-library-entitlements", "--launch-constraint-self", "self.plist", "--launch-constraint-parent", "parent.plist",
                    "--launch-constraint-responsible", "responsible.plist", "--library-constraint", "library.plist",
                    "--enforce-constraint-validity", "--output-detached-certificates", "certs.bin", "--keep-root-detached-certificates",
                    "--strip-disallowed-xattrs", "--single-threaded-signing", "--dryrun", "--verbose=3", "--", "A.app",
                ]
            ),
            (
                { @Sendable in $0.sign("A", identity: "-", requirements: .file("reqs.txt")) },
                ["--sign", "-", "--requirements", "reqs.txt", "--", "A"]
            ),
            (
                { @Sendable in $0.sign("A", identity: "-", requirements: .standardInput) },
                ["--sign", "-", "--requirements", "-", "--", "A"]
            ),
            ({ @Sendable in $0.sign("A", identity: "-", pageSize: 0) }, ["--sign", "-", "--pagesize", "0", "--", "A"]),
            (
                { @Sendable in $0.sign("A", identity: "-", fileList: .file("-changed.txt")) },
                ["--sign", "-", "--file-list", "-changed.txt", "--", "A"]
            ),
        ] as [(CodesignBuilder, [String])]
    )
    func signingOptions(build: CodesignBuilder, expected: [String]) {
        #expect(build(Self.codesign()).command().arguments == expected)
    }

    @Test(
        "Verify, display, and the other operations emit their full argv",
        arguments: [
            (
                {
                    @Sendable in
                    $0.verify(
                        "A.app", deep: true, strict: [.symlinks, .sideband], architecture: .named("arm64"), bundleVersion: "A",
                        testRequirement: .source("anchor apple"), detached: "A.sig", inputDetachedCertificates: ["c1.bin", "c2.bin"],
                        ignoreResources: true, checkNotarization: true, useSoftwareSigningCert: true, signatureSlot: 2, verbose: 1)
                },
                [
                    "--verify", "--verbose=1", "--deep", "--strict=symlinks,sideband", "--architecture", "arm64", "--bundle-version", "A",
                    "--test-requirement", "=anchor apple", "--detached", "A.sig", "--input-detached-certificates", "c1.bin",
                    "--input-detached-certificates", "c2.bin", "--ignore-resources", "--check-notarization", "--use-software-signing-cert",
                    "--signature-slot", "2", "--", "A.app",
                ]
            ),
            ({ @Sendable in $0.verify("A.app", architecture: .all) }, ["--verify", "--all-architectures", "--", "A.app"]),
            (
                { @Sendable in $0.verify("+666", testRequirement: .file("r.req")) },
                ["--verify", "--test-requirement", "r.req", "--", "+666"]
            ),
            (
                {
                    @Sendable in
                    $0.display(
                        "A.app", architecture: "x86_64", bundleVersion: "A", deep: true, requirements: .standardOutput,
                        entitlements: .file("e.plist"), extractCertificates: "/tmp/cert", fileList: .file("files.txt"), signatureSlot: 1,
                        verbose: 4)
                },
                [
                    "--display", "--verbose=4", "--architecture", "x86_64", "--bundle-version", "A", "--deep", "--requirements", "-",
                    "--entitlements", "e.plist", "--extract-certificates=/tmp/cert", "--file-list", "files.txt", "--signature-slot", "1",
                    "--", "A.app",
                ]
            ),
            (
                { @Sendable in $0.display("A.app", requirements: .file("-reqs.txt"), fileList: .standardOutput) },
                ["--display", "--requirements", "-reqs.txt", "--file-list", "-", "--", "A.app"]
            ),
            ({ @Sendable in $0.hosting([666, 1337]) }, ["--hosting", "--", "666", "1337"]),
            ({ @Sendable in $0.hosting([1], verbose: 1) }, ["--hosting", "--verbose=1", "--", "1"]),
            ({ @Sendable in $0.hosting([]) }, ["--hosting", "--"]),
            (
                { @Sendable in $0.validateConstraint(["self.plist", "library.plist"]) },
                ["--validate-constraint", "--", "self.plist", "library.plist"]
            ),
            (
                {
                    @Sendable in
                    $0.mergeDetachedCertificates(
                        inputDetachedCertificates: ["c1.bin", "c2.bin"], outputDetachedCertificates: "merged.bin",
                        keepRootDetachedCertificates: true)
                },
                [
                    "--merge-detached-certificates", "--input-detached-certificates", "c1.bin", "--input-detached-certificates", "c2.bin",
                    "--output-detached-certificates", "merged.bin", "--keep-root-detached-certificates",
                ]
            ),
            (
                { @Sendable in $0.mergeDetachedCertificates(inputDetachedCertificates: [], outputDetachedCertificates: "m.bin") },
                ["--merge-detached-certificates", "--output-detached-certificates", "m.bin"]
            ),
        ] as [(CodesignBuilder, [String])]
    )
    func otherOperations(build: CodesignBuilder, expected: [String]) {
        #expect(build(Self.codesign()).command().arguments == expected)
    }

    @Test("Typed values render the forms man codesign documents")
    func typedValues() {
        #expect(CodesignTimestamp.defaultServer.arguments == ["--timestamp"])
        #expect(CodesignTimestamp.server("http://ts.example.test").arguments == ["--timestamp=http://ts.example.test"])
        #expect(CodesignTimestamp.disabled.arguments == ["--timestamp=none"])
        #expect(CodesignRequirement.file("r.req").rawValue == "r.req")
        #expect(CodesignRequirement.standardInput.rawValue == "-")
        #expect(CodesignRequirement.source("anchor apple").rawValue == "=anchor apple")
        #expect(CodesignArchitecture.all.arguments == ["--all-architectures"])
        #expect(CodesignArchitecture.named("arm64").arguments == ["--architecture", "arm64"])
        #expect(Set([CodesignTimestamp.disabled, .disabled, .defaultServer]).count == 2)
        #expect(Set([CodesignRequirement.standardInput, .standardInput, .file("-")]).count == 2)
        #expect(Set([CodesignEntitlementsOutput.standardOutput(), .standardOutput(format: nil), .file("-")]).count == 2)
        #expect(CodesignEntitlementsOutput.file("-e.plist", format: .xml).arguments == ["--entitlements", "-e.plist", "--xml"])
    }

    @Test("Closed value sets match the names man codesign lists")
    func rawValues() {
        #expect(CodesignOptionFlag.allCases.map(\.rawValue) == ["kill", "hard", "host", "expires", "library", "runtime", "linker-signed"])
        #expect(
            CodesignPreservedMetadata.allCases.map(\.rawValue) == [
                "identifier", "entitlements", "requirements", "flags", "runtime", "launch-constraints", "library-constraints",
            ])
        #expect(CodesignEntitlementsFormat.allCases.map(\.rawValue) == ["xml", "der"])
        #expect(CodesignStrictCheck.allCases.map(\.rawValue) == ["symlinks", "sideband", "all"])
    }

    @Test("Signing replaces an existing signature only when asked")
    func forceIsOptIn() {
        #expect(Self.codesign().sign("A.app", identity: "-").command().arguments == ["--sign", "-", "--", "A.app"])
        #expect(Self.codesign().sign("A.app", identity: "-", force: true).command().arguments == ["--force", "--sign", "-", "--", "A.app"])
    }

    @Test("The executable path is honoured")
    func executablePath() {
        let command = Codesign(context: ShellContext(environment: [:]), executablePath: "/usr/bin/codesign").display("A.app").command()
        #expect(command.executableName == "/usr/bin/codesign")
        #expect(Self.codesign().display("A.app").command().executableName == "codesign")
        #expect(Self.codesign().command().arguments.isEmpty)
    }

    @Test("Selecting another operation drops the previous paths and trailing arguments")
    func operationReplacement() {
        #expect(Self.codesign().sign("A.app", identity: "-").verify("B.app").command().arguments == ["--verify", "--", "B.app"])
        #expect(
            Self.codesign().display("A.app").trailingArguments(["-r-"]).removeSignature("B.app").command().arguments == [
                "--remove-signature", "--", "B.app",
            ])
    }

    @Test("Custom passes its arguments as given, with no separator")
    func custom() {
        #expect(Self.codesign().custom(["--validate-constraint", "c.plist"]).command().arguments == ["--validate-constraint", "c.plist"])
        #expect(Self.codesign().verify("A.app").custom(["-h", "+1"]).command().arguments == ["-h", "+1"])
        #expect(Self.codesign().custom([]).command().arguments.isEmpty)
        #expect(Self.codesign().custom(["--display"]).trailingArguments(["A.app"]).command().arguments == ["--display", "A.app"])
    }

    @Test("Trailing arguments go before the separator and a second call replaces the first")
    func trailingArguments() {
        #expect(
            Self.codesign().sign("A.app", identity: "-").trailingArguments(["--identifier", "x"]).trailingArguments(["--dryrun"])
                .command().arguments == ["--sign", "-", "--dryrun", "--", "A.app"])
        #expect(Self.codesign().verify("A.app").trailingArguments([]).command().arguments == ["--verify", "--", "A.app"])
    }

    @Test("Paths with spaces or a leading dash stay paths, and empty lists add nothing")
    func awkwardValues() {
        #expect(Self.codesign().verify("-odd.app").command().arguments == ["--verify", "--", "-odd.app"])
        #expect(
            Self.codesign().sign("My App.app", identity: "Developer ID Application: Example", options: [], preserveMetadata: [])
                .command().arguments == ["--sign", "Developer ID Application: Example", "--", "My App.app"])
        #expect(
            Self.codesign().verify("A.app", strict: [], inputDetachedCertificates: []).command().arguments == ["--verify", "--", "A.app"])
        #expect(
            Self.codesign().validateConstraint(["-c.plist", "My C.plist"]).command().arguments == [
                "--validate-constraint", "--", "-c.plist", "My C.plist",
            ])
        #expect(
            Self.codesign().sign("A", identity: "-", identifier: "-odd id").command().arguments == [
                "--sign", "-", "--identifier", "-odd id", "--", "A",
            ])
    }

    @Test("Operations without paths add no separator and new operations drop earlier state")
    func pathlessOperations() {
        #expect(
            Self.codesign().verify("A.app").trailingArguments(["--continue"]).mergeDetachedCertificates(
                inputDetachedCertificates: ["a"], outputDetachedCertificates: "b"
            ).command().arguments == [
                "--merge-detached-certificates", "--input-detached-certificates", "a", "--output-detached-certificates", "b",
            ])
        #expect(
            Self.codesign().mergeDetachedCertificates(inputDetachedCertificates: ["a"], outputDetachedCertificates: "b")
                .trailingArguments(["--verbose=1"]).command().arguments == [
                    "--merge-detached-certificates", "--input-detached-certificates", "a", "--output-detached-certificates", "b",
                    "--verbose=1",
                ])
        #expect(
            Self.codesign().hosting([1]).validateConstraint(["c.plist"]).command().arguments == ["--validate-constraint", "--", "c.plist"])
    }
}
