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
/// Field names come from the captured `get-future-leaves` response. The captured
/// `get-active-leave` response was empty, so its leave shape is assumed to match.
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

        enum CodingKeys: String, CodingKey {
            case name
            case colorHex = "color_hex"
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

private struct ActiveLeaveResponse: Decodable {
    let success: Bool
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
            if let date = try? withFraction.parse(string) ?? withoutFraction.parse(string) {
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

        // "recentLeaves" may include leaves that already ended, so prefer one that's
        // started but not finished, then fall back to the first one Orah lists
        let leaves = body.recentLeaves ?? []
        return leaves.first(where: \.hasStarted) ?? leaves.first
    }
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

    func refresh() async {
        // Skip if a fetch is already in flight
        guard !isLoading else { return }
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
}
