import Foundation
import Security

// The Anthropic key lives in iCloud Keychain, so it is entered once and every device has it.
enum KeyVault {
    static func query(_ extra: [String: Any] = [:]) -> [String: Any] {
        var q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "com.schabbauer.AMSMiseEnPlace.anthropic",
                                kSecAttrAccount as String: "key", kSecAttrSynchronizable as String: kCFBooleanTrue as Any]
        extra.forEach { q[$0.key] = $0.value }; return q
    }
    static func read() -> String {
        var out: CFTypeRef?
        guard SecItemCopyMatching(query([kSecReturnData as String: true]) as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return "" }
        return String(data: d, encoding: .utf8) ?? ""
    }
    static func write(_ key: String) {
        SecItemDelete(query() as CFDictionary)
        let k = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if !k.isEmpty { SecItemAdd(query([kSecValueData as String: Data(k.utf8)]) as CFDictionary, nil) }
    }
}
