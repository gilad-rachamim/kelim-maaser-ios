import Foundation
import Security

/// מה שהווידג'ט רואה: רק הסיכום, בלי הפנקס עצמו.
/// נשמר ב-Keychain בקבוצה משותפת לאפליקציה ולווידג'ט (לפי ה-entitlements).
struct Snapshot: Codable, Equatable {
    var balance: Int
    var percentFilled: Int
    var hasData: Bool
    var hideAmounts: Bool

    static let empty = Snapshot(balance: 0, percentFilled: 0, hasData: false, hideAmounts: false)

    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.hakelim.maaser.snapshot",
         kSecAttrAccount as String: "summary"]
    }

    @discardableResult
    func save() -> OSStatus {
        guard let data = try? JSONEncoder().encode(self) else { return errSecParam }
        let update: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(Self.query as CFDictionary, update as CFDictionary)
        if status != errSecItemNotFound { return status }
        var add = Self.query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(add as CFDictionary, nil)
    }

    static func load() -> Snapshot {
        var q = query
        q[kSecReturnData as String] = true
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess,
              let data = out as? Data,
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else { return .empty }
        return snap
    }
}
