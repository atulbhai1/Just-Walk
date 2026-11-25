//
//  OrahAuth.swift
//  Just Walk
//
//  Holds an Orah session (the three JWT-segment headers) and stores it
//  securely in the iOS Keychain. The token is captured by OrahLoginView
//  after you sign in on Orah's own hosted login page — it is never typed
//  into this app and never written to disk in the clear.
//

import Foundation
import Security

/// One authenticated Orah session. `code`/`session`/`key` are the three
/// dot-separated segments of the JWT Orah issues after login; the app sends
/// them as separate headers instead of a single Authorization header.
struct OrahSession: Codable, Equatable {
    let code: String       // JWT header segment
    let session: String    // JWT payload segment (decodable below)
    let key: String        // JWT signature segment

    // Decoded from the `session` (payload) segment:
    let apiLocation: String
    let userID: Int
    let schoolID: Int
    let expiresAt: Date

    var baseURL: URL {
        URL(string: "https://orah-api-\(apiLocation).orah.com")!
    }

    /// Headers to attach to every student-api request.
    var headers: [String: String] {
        [
            "code": code,
            "session": session,
            "key": key,
            "Origin": "https://app.orah.com",
            "Referer": "https://app.orah.com/",
        ]
    }

    var isExpired: Bool { Date() >= expiresAt }

    /// Build a session from the three captured header values.
    init?(code: String, session: String, key: String) {
        guard let payloadData = OrahSession.base64urlDecode(session),
              let obj = try? JSONSerialization.jsonObject(with: payloadData) as? [String: Any],
              let apiLocation = obj["api_location"] as? String,
              let userID = obj["user_id"] as? Int,
              let schoolID = obj["school_id"] as? Int,
              let exp = obj["exp"] as? Double
        else { return nil }

        self.code = code
        self.session = session
        self.key = key
        self.apiLocation = apiLocation
        self.userID = userID
        self.schoolID = schoolID
        self.expiresAt = Date(timeIntervalSince1970: exp)
    }

    private static func base64urlDecode(_ s: String) -> Data? {
        var b = s.replacingOccurrences(of: "-", with: "+")
                 .replacingOccurrences(of: "_", with: "/")
        while b.count % 4 != 0 { b.append("=") }
        return Data(base64Encoded: b)
    }
}

/// Keychain-backed storage for the current session. One item, this device
/// only, available after first unlock (so the geofence handler can read it
/// while the phone is locked but booted).
enum OrahKeychain {
    private static let service = "com.atulnitin.JustWalk.orah"
    private static let account = "session"

    static func save(_ session: OrahSession) throws {
        let data = try JSONEncoder().encode(session)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)   // replace any existing
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw OrahKeychainError.status(status) }
    }

    static func load() -> OrahSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let session = try? JSONDecoder().decode(OrahSession.self, from: data)
        else { return nil }
        return session
    }

    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum OrahKeychainError: Error { case status(OSStatus) }
