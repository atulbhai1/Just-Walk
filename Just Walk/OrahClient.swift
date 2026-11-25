//
//  OrahClient.swift
//  Just Walk
//
//  Sends pass ("leave") requests to Orah. createPass is called by other parts
//  of the app: they pass in a Pass the user filled out and a departure time,
//  and this builds and sends the schedule-new-leave request using the session
//  stored in the Keychain. Request shape mirrors a real captured app call.
//

import Foundation

/// What Orah returns after creating a leave.
struct CreatedLeave {
    let id: Int
    let status: String
    let departureTimeUTC: String
    let returnTimeUTC: String
}

enum OrahError: Error {
    case notAuthenticated     // no session in the Keychain
    case tokenExpired         // session.exp has passed
    case unauthorized         // 401/403 — token rejected or revoked server-side
    case http(Int)            // other non-2xx
    case rejected(String)     // 2xx but body.success == false
    case badResponse          // couldn't parse the reply
}

enum OrahClient {

    // MARK: account/school-specific identifiers (from captured traffic)
    // These identify the leave TYPE and destination, not free text:
    //   29892 = "Day/Local" leave type, 15284 = a saved destination,
    // both tied to this account (NCSSM, api_location "virginia").
    // Pass doesn't model these yet, so they live here for now. Move them
    // onto Pass or a settings screen before supporting other leave types,
    // destinations, or students.
    private static let leaveTypeID = 29892
    private static let defaultLocationID = 15284
    private static let leaveTypeMeta: [String: Any] = [
        "auto_sign_out": true,
        "name": "Day/Local",
        "color": "Yellow",
        "color_hex": "#4EBA6F",
        "original": 29892,
    ]

    /// Orah expects UTC like "2026-11-25T06:00:00.000Z".
    private static let utcFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        return f
    }()

    /// Create a pass from what the user entered.
    /// - Parameters:
    ///   - pass: the Pass the user filled in (notes, location, transport, duration).
    ///   - departure: when the leave starts; return time is departure + pass.timeDelta.
    ///   - session: defaults to the Keychain session.
    @discardableResult
    static func createPass(_ pass: Pass,
                           departure: Date = Date(),
                           session: OrahSession? = OrahKeychain.load()) async throws -> CreatedLeave {
        guard let session else { throw OrahError.notAuthenticated }
        guard !session.isExpired else { throw OrahError.tokenExpired }

        // Whole-second timestamps, matching the captured ".000Z" format.
        let start = Date(timeIntervalSince1970: departure.timeIntervalSince1970.rounded(.down))
        let end = start.addingTimeInterval(pass.timeDelta)
        let transportName = pass.transport.isEmpty ? "Walk" : pass.transport

        let payload: [String: Any] = [
            "leaveTypeId": leaveTypeID,
            "leaveInfo": [
                "address": pass.location,
                "departure_time": utcFormatter.string(from: start),
                "return_time": utcFormatter.string(from: end),
                "location": defaultLocationID,
                "other_location_name": pass.location,
                "note": pass.notes,
                "reason_code_id": NSNull(),
                "leave_transports": [[
                    "name": transportName,
                    "order": 0,
                    "transport_type": transportName,
                    "type": "Departure",
                    "sub_values": [],
                ]],
                "leave_type": leaveTypeMeta,
            ],
            "requestInfo": ["adHocApprovers": []],
            "action": "Create Upcoming Leave",
        ]
        let body = try JSONSerialization.data(withJSONObject: payload)

        var req = URLRequest(url: session.baseURL
            .appendingPathComponent("1/student-api/schedule-new-leave"))
        req.httpMethod = "POST"
        req.httpBody = body
        // Sent as text/plain even though the body is JSON — matches the real app.
        req.setValue("text/plain;charset=UTF-8", forHTTPHeaderField: "Content-Type")
        for (header, value) in session.headers {
            req.setValue(value, forHTTPHeaderField: header)
        }

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw OrahError.badResponse }
        if http.statusCode == 401 || http.statusCode == 403 { throw OrahError.unauthorized }
        guard (200..<300).contains(http.statusCode) else { throw OrahError.http(http.statusCode) }

        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw OrahError.badResponse
        }
        if (obj["success"] as? Bool) == false {
            throw OrahError.rejected(String(describing: obj))
        }
        guard let leave = obj["leave"] as? [String: Any],
              let id = leave["id"] as? Int else {
            throw OrahError.badResponse
        }
        return CreatedLeave(
            id: id,
            status: leave["status"] as? String ?? "",
            departureTimeUTC: leave["departure_time"] as? String ?? "",
            returnTimeUTC: leave["return_time"] as? String ?? ""
        )
    }
}
