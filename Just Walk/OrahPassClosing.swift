//
//  OrahPassClosing.swift
//  Just Walk
//
//  Created by Atul Nitin on 12/3/26.
//
//Ends an active Orah leave, either directly or through an NFC checkpoint tap

import Foundation
import CoreNFC

/// Data read off an Orah NFC checkpoint tag.
/// Tags hold a URL like https://app.boardingware.com/nfc/tag?v=<version>&u=<uid>&c=<counter, hex>
struct OrahTagData: Equatable {
    let uid: String
    let count: Int
    let version: Int

    init?(url: URL) {
        guard let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              let uid = items.first(where: { $0.name == "u" })?.value,
              let countHex = items.first(where: { $0.name == "c" })?.value,
              // The counter is hex on the tag but Orah expects it in decimal
              let count = Int(countHex, radix: 16),
              let versionString = items.first(where: { $0.name == "v" })?.value,
              let version = Int(versionString) else { return nil }
        self.uid = uid
        self.count = count
        self.version = version
    }
}

extension OrahClient {

    /// Signs the student back in from an active leave, the same way the web app's "End Pass" button does.
    /// Orah rejects this for leave types that require an NFC tap to sign in.
    static func endActiveLeave(id: Int) async throws {
        _ = try await send(path: "1/student-api/end-active-leave", method: "POST", json: ["leaveId": id])
    }

    /// Checks in at the tag's location. For leave types with auto_sign_in_on_location_change,
    /// Orah ends the active leave as a side effect of this check-in.
    static func checkIn(with tag: OrahTagData) async throws {
        // Step 1: trade the tag data for a short-lived token identifying this scan
        let scan = try await send(
            path: "1/student-api/scan-nfc-checkpoint-location",
            method: "GET",
            query: [
                URLQueryItem(name: "nfcCheckpointInfo[uid]", value: tag.uid),
                URLQueryItem(name: "nfcCheckpointInfo[count]", value: String(tag.count)),
                URLQueryItem(name: "nfcCheckpointInfo[version]", value: String(tag.version)),
            ]
        )
        guard let token = scan["token"] as? String else { throw OrahError.badResponse }

        // Step 2: record an arrival at that location
        _ = try await send(
            path: "1/student-api/update-location-via-nfc-checkpoint",
            method: "POST",
            json: [
                "nfcCheckpointToken": token,
                "nfcCheckpointAction": "arrival",
                "recordType": "in",
                "action": "checkIn",
            ]
        )
    }

    /// Sends an authenticated student-api request and returns the decoded JSON body,
    /// throwing if the request fails or Orah reports `success: false`.
    private static func send(path: String,
                             method: String,
                             query: [URLQueryItem] = [],
                             json: [String: Any]? = nil) async throws -> [String: Any] {
        guard let session = OrahKeychain.load() else { throw OrahError.notAuthenticated }
        guard !session.isExpired else { throw OrahError.tokenExpired }

        var components = URLComponents(url: session.baseURL.appendingPathComponent(path),
                                       resolvingAgainstBaseURL: false)
        if !query.isEmpty { components?.queryItems = query }
        guard let url = components?.url else { throw OrahError.badResponse }

        var req = URLRequest(url: url)
        req.httpMethod = method
        if let json {
            req.httpBody = try JSONSerialization.data(withJSONObject: json)
            // Sent as text/plain even though the body is JSON — matches the real app.
            req.setValue("text/plain;charset=UTF-8", forHTTPHeaderField: "Content-Type")
        }
        for (header, value) in session.headers {
            req.setValue(value, forHTTPHeaderField: header)
        }

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw OrahError.badResponse }
        if http.statusCode == 401 || http.statusCode == 403 { throw OrahError.unauthorized }
        guard (200..<300).contains(http.statusCode) else { throw OrahError.http(http.statusCode) }

        guard let body = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw OrahError.badResponse
        }
        if (body["success"] as? Bool) == false {
            // Orah puts a human-readable reason in error.message
            let message = (body["error"] as? [String: Any])?["message"] as? String
            throw OrahError.rejected(message ?? String(describing: body))
        }
        return body
    }
}

enum NFCScanError: Error {
    case unavailable   // device has no NFC reader
    case cancelled     // user dismissed the scan sheet
    case notOrahTag    // tag didn't contain an Orah checkpoint URL
    case failed(Error)
}

/// Shows the system "Hold your iPhone near…" sheet and reads the URL off one NFC tag.
@MainActor
final class NFCTagURLReader: NSObject {
    private var session: NFCNDEFReaderSession?
    private var continuation: CheckedContinuation<URL, Error>?

    func scan(prompt: String) async throws -> URL {
        guard NFCNDEFReaderSession.readingAvailable else { throw NFCScanError.unavailable }
        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            // Delegate callbacks arrive on the main queue so they can touch this main-actor object
            let session = NFCNDEFReaderSession(delegate: self, queue: .main, invalidateAfterFirstRead: true)
            session.alertMessage = prompt
            self.session = session
            session.begin()
        }
    }

    private func finish(_ result: Result<URL, Error>) {
        continuation?.resume(with: result)
        continuation = nil
        session = nil
    }
}

extension NFCTagURLReader: NFCNDEFReaderSessionDelegate {
    nonisolated func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        let url = messages.flatMap(\.records).lazy.compactMap { $0.wellKnownTypeURIPayload() }.first
        MainActor.assumeIsolated {
            finish(url.map { .success($0) } ?? .failure(NFCScanError.notOrahTag))
        }
    }

    nonisolated func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        let cancelled = (error as? NFCReaderError)?.code == .readerSessionInvalidationErrorUserCanceled
        MainActor.assumeIsolated {
            // Also called after a successful read; finish() ignores it once the scan has already completed
            finish(.failure(cancelled ? NFCScanError.cancelled : NFCScanError.failed(error)))
        }
    }
}
