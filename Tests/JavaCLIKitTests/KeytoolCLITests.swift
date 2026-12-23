import JavaCLIKit
import SwiftyShell
import Testing

@Suite("KeytoolCLI argv")
struct KeytoolCLITests {
    private let keytool = KeytoolCLI(context: ShellContext(environment: [:]), executablePath: "keytool")

    private func arguments(_ keytool: KeytoolCLI) -> [String] {
        keytool.command().arguments
    }

    @Test("list renders its whole argv for each password source")
    func list() {
        #expect(
            arguments(keytool.list(keystorePath: "my keys.jks", storePassword: .plain("secret")))
                == ["-list", "-keystore", "my keys.jks", "-storepass", "secret"])
        #expect(
            arguments(keytool.list(keystorePath: "k.jks", storePassword: .plain("secret"), verbose: true))
                == ["-list", "-v", "-keystore", "k.jks", "-storepass", "secret"])
        #expect(
            arguments(keytool.list(keystorePath: "k.jks", storePassword: .environmentVariable("STORE")))
                == ["-list", "-keystore", "k.jks", "-storepass:env", "STORE"])
        #expect(
            arguments(keytool.list(keystorePath: "k.jks", storePassword: .file("pw")))
                == ["-list", "-keystore", "k.jks", "-storepass:file", "pw"])
    }

    @Test("genkeypair renders its whole argv and leaves unset options to keytool")
    func generateKeyPair() {
        #expect(
            arguments(keytool.generateKeyPair(keystorePath: "k.jks", alias: "release"))
                == ["-genkeypair", "-keystore", "k.jks", "-alias", "release"])
        #expect(
            arguments(
                keytool.generateKeyPair(
                    keystorePath: "k.jks",
                    alias: "release",
                    keyAlgorithm: "RSA",
                    keySize: 2048,
                    validityDays: 10_000,
                    storePassword: .plain("store"),
                    keyPassword: .plain("key"),
                    distinguishedName: "CN=Example, O=Example",
                    verbose: true
                ))
                == [
                    "-genkeypair", "-v", "-keystore", "k.jks", "-alias", "release", "-keyalg", "RSA", "-keysize", "2048",
                    "-validity", "10000", "-storepass", "store", "-keypass", "key", "-dname", "CN=Example, O=Example",
                ])
    }

    @Test("The escape hatches replace and extend the operation")
    func escapeHatches() {
        let listing = keytool.list(keystorePath: "k.jks", storePassword: .plain("secret"))
        #expect(arguments(listing.custom(["-help"])) == ["-help"])
        #expect(
            arguments(listing.trailingArguments(["-rfc"]))
                == ["-list", "-keystore", "k.jks", "-storepass", "secret", "-rfc"])
    }
}
