import CryptoKit
import Foundation

enum PasswordHasher {
    static func makeSalt() -> String {
        UUID().uuidString.replacingOccurrences(of: "-", with: "")
    }

    static func hash(password: String, salt: String) -> String {
        let input = Data((salt + ":" + password).utf8)
        let digest = SHA256.hash(data: input)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
