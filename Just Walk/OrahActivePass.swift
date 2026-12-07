//
//  OrahActivePass.swift
//  Just Walk
//
//  Created by Atul Nitin on 12/2/26.
//
//Fetches the student's current active leave from Orah for the home screen

import Foundation

/// A leave as Orah returns it. Every field except `id` is optional so a missing or
/// renamed field doesn't make the whole response fail to decode.
///
/// Field names are confirmed against a real captured `get-active-leave` response for
/// a pass that was actually out (an "Overnight" leave): e.g. `address`, `note`,
/// `departure_time`, `return_time`, `active_start_time`/`active_end_time`,
/// `departure_transport`, and the nested `leave_type` / `location` objects.
struct ActivePass: Decodable, Identifiable, Equatable {
    let id: Int
    let status: String?
    let destination: String?
    let address: String?
    let note: String?
    let departureTime: Date?
    let returnTime: Date?
    // Set by Orah when the student actually leaves / returns
    let activeStartTime: Date?
    let activeEndTime: Date?
    let departureTransport: String?
    let returnTransport: String?
    let leaveType: LeaveType?
    let location: Location?

    struct LeaveType: Decodable, Equatable {
        let name: String?
        let colorHex: String?
        // When true, checking in at a location (e.g. an NFC tap) ends the leave
        let autoSignInOnLocationChange: Bool?

        enum CodingKeys: String, CodingKey {
            case name
            case colorHex = "color_hex"
            case autoSignInOnLocationChange = "auto_sign_in_on_location_change"
        }
    }

    struct Location: Decodable, Equatable {
        let name: String?
    }

    enum CodingKeys: String, CodingKey {
        case id, status, destination, address, note, location
        case departureTime = "departure_time"
        case returnTime = "return_time"
        case activeStartTime = "active_start_time"
        case activeEndTime = "active_end_time"
        case departureTransport = "departure_transport"
        case returnTransport = "return_transport"
        case leaveType = "leave_type"
    }

    /// True once the student has left and hasn't returned yet.
    var hasStarted: Bool { activeStartTime != nil && activeEndTime == nil }
}

#if DEBUG
extension ActivePass {
    /// A pass that's currently out, for previews.
    static let sample = ActivePass(
        id: 1,
        status: "Active",
        destination: "Library",
        address: "Library",
        note: "Studying for finals",
        departureTime: Date().addingTimeInterval(-10 * 60),
        returnTime: Date().addingTimeInterval(50 * 60),
        activeStartTime: Date().addingTimeInterval(-10 * 60),
        activeEndTime: nil,
        departureTransport: "Walk",
        returnTransport: "Walk",
        leaveType: LeaveType(name: "Day/Local", colorHex: "#4EBA6F", autoSignInOnLocationChange: true),
        location: Location(name: "Off Campus")
    )
}
#endif

/// `get-active-leave` comes back in one of two shapes:
///   • a pass is out  → `{ "success": true, "activeLeave": { …one leave… } }`
///   • none is out     → `{ "success": true, "recentLeaves": [ … ] }`  (often empty)
/// So `activeLeave` is a single object (not an array), and the key differs between
/// the two cases. Both are optional here so whichever one Orah sends decodes.
private struct ActiveLeaveResponse: Decodable {
    let success: Bool
    let activeLeave: ActivePass?
    let recentLeaves: [ActivePass]?
}

extension OrahClient {

    /// Orah sends timestamps like "2026-10-20T10:00:01.000Z".
    private static let leaveDecoder: JSONDecoder = {
        let decoder = JSONDecoder()
        let withFraction = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        let withoutFraction = Date.ISO8601FormatStyle()
        decoder.dateDecodingStrategy = .custom { decoder in
            let string = try decoder.singleValueContainer().decode(String.self)
            if let date = (try? withFraction.parse(string)) ?? (try? withoutFraction.parse(string)) {
                return date
            }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "Unrecognized date: \(string)"))
        }
        return decoder
    }()

    /// Fetches the student's current leave, or nil if they don't have one.
    static func fetchActivePass() async throws -> ActivePass? {
        guard let session = OrahKeychain.load() else { throw OrahError.notAuthenticated }
        guard !session.isExpired else { throw OrahError.tokenExpired }

        var req = URLRequest(url: session.baseURL
            .appendingPathComponent("1/student-api/get-active-leave"))
        req.httpMethod = "GET"
        for (header, value) in session.headers {
            req.setValue(value, forHTTPHeaderField: header)
        }

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw OrahError.badResponse }
        if http.statusCode == 401 || http.statusCode == 403 { throw OrahError.unauthorized }
        guard (200..<300).contains(http.statusCode) else { throw OrahError.http(http.statusCode) }

        guard let body = try? leaveDecoder.decode(ActiveLeaveResponse.self, from: data) else {
            throw OrahError.badResponse
        }
        guard body.success else {
            throw OrahError.rejected(String(decoding: data, as: UTF8.self))
        }

        // When a pass is out, Orah sends it directly under "activeLeave" — use it as-is.
        if let active = body.activeLeave {
            return active
        }

        // Otherwise fall back to "recentLeaves", which may include leaves that already
        // ended: prefer one that's started but not finished, then the first not-yet-ended.
        let leaves = body.recentLeaves ?? []
        return leaves.first(where: \.hasStarted) ?? leaves.first(where: { $0.activeEndTime == nil })
    }
}

/// Why ending a pass couldn't even be attempted.
enum PassCloseError: Error {
    /// The leave type can't be signed in from the app at all (no NFC fallback applies).
    case cannotEndFromApp
}

/// Holds the current active pass for the home screen. Call `refresh()` whenever it
/// should be re-fetched (on appear, pull to refresh, after the app becomes active).
@MainActor
@Observable
final class ActivePassStore {
    private(set) var activePass: ActivePass?
    private(set) var isLoading = false
    private(set) var lastError: Error?
    private(set) var lastUpdated: Date?
    private(set) var isClosing = false
    private(set) var closeError: Error?

    /// A short, user-facing explanation of the last failed close attempt, or nil if the
    /// last attempt succeeded, was cancelled, or none has been made. Cleared on retry.
    var closeErrorMessage: String? {
        guard let closeError else { return nil }
        if case PassCloseError.cannotEndFromApp = closeError {
            return "This pass can't be ended from the app. Sign in through Orah directly."
        }
        // Bad tap, a non-Orah tag, or Orah rejected the check-in.
        return "There was a problem with the tap. Please try again."
    }

    // False for previews, so refresh() doesn't replace the sample pass or contact Orah
    private let fetchesFromOrah: Bool

    /// `activePass` and `fetchesFromOrah: false` let previews show a fixed pass.
    init(activePass: ActivePass? = nil, fetchesFromOrah: Bool = true) {
        self.activePass = activePass
        self.fetchesFromOrah = fetchesFromOrah
    }

    func refresh() async {
        // Skip if a fetch is already in flight
        guard fetchesFromOrah, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            activePass = try await OrahClient.fetchActivePass()
            lastError = nil
            lastUpdated = Date()
        } catch {
            // Keep showing the last known pass; the view can surface `lastError`
            lastError = error
        }
    }

    /// Ends the active pass. If Orah won't end it from the app (the leave type requires an NFC sign-in),
    /// asks for a tap on an Orah tag and checks in there instead, which ends the leave.
    func closeActivePass() async {
        guard fetchesFromOrah, let pass = activePass, !isClosing else { return }
        isClosing = true
        defer { isClosing = false }
        closeError = nil

        do {
            do {
                try await OrahClient.endActiveLeave(id: pass.id)
            } catch OrahError.rejected(_), OrahError.http(_) {
                // An NFC check-in only ends the leave if its type signs in on location change
                guard pass.leaveType?.autoSignInOnLocationChange != false else { throw PassCloseError.cannotEndFromApp }
                let url = try await NFCTagURLReader().scan(prompt: "Hold your iPhone near an Orah tag to end your pass.")
                guard let tag = OrahTagData(url: url) else { throw NFCScanError.notOrahTag }
                // If Orah accepts the tap, the check-in succeeds and the leave ends as a
                // side effect; refresh() below confirms it's gone. If Orah rejects it,
                // checkIn throws and we fall to the catch, leaving the pass on screen.
                try await OrahClient.checkIn(with: tag)
            }
            activePass = nil
        } catch NFCScanError.cancelled {
            // User dismissed the scan sheet; nothing to report
        } catch {
            closeError = error
        }
        await refresh()
    }
}
