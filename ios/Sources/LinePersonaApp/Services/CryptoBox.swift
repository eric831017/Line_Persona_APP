import Foundation
import CryptoKit

/// AES-GCM envelope used to encrypt persona / message content at rest.
/// The symmetric key lives in the Keychain (`KeychainStore`); only ciphertext
/// is written into SwiftData. Used by `PersonaStore` lazily — feel free to
/// disable by short-circuiting `seal`/`open` to identity if launching without
/// at-rest encryption.
struct CryptoBox {
    private let key: SymmetricKey

    init(key: SymmetricKey) {
        self.key = key
    }

    init(rawKey: Data) {
        self.key = SymmetricKey(data: rawKey)
    }

    func seal(_ plaintext: String) throws -> Data {
        let data = Data(plaintext.utf8)
        let sealed = try AES.GCM.seal(data, using: key)
        guard let combined = sealed.combined else {
            throw CocoaError(.coderInvalidValue)
        }
        return combined
    }

    func open(_ ciphertext: Data) throws -> String {
        let box = try AES.GCM.SealedBox(combined: ciphertext)
        let data = try AES.GCM.open(box, using: key)
        return String(decoding: data, as: UTF8.self)
    }

    static func generateKey() -> SymmetricKey {
        SymmetricKey(size: .bits256)
    }
}
