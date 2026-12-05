//
//  PassScheduler.swift
//  Just Walk
//
//  Created by Atul Nitin on 12/2/26.
//
//Books upcoming Orah leaves for active scheduled passes

import Foundation
import SwiftData

@MainActor
enum PassScheduler {
    // Guards against overlapping runs (e.g. the app becoming active twice quickly) booking the same occurrence twice
    private static var isRunning = false

    /// The booking window in days, read from UserDefaults so it can be changed in settings.
    static var bookingWindowDays: Int {
        let days = UserDefaults.standard.object(forKey: bookingWindowDaysKey) as? Int ?? defaultBookingWindowDays
        return max(days, 0)
    }

    /// Creates an upcoming Orah leave for every active schedule occurrence between now and the end of the booking window.
    static func bookUpcoming(in context: ModelContext, now: Date = Date()) async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }

        guard let windowEnd = Calendar.current.date(byAdding: .day, value: bookingWindowDays, to: now) else { return }
        let descriptor = FetchDescriptor<ScheduledPass>(predicate: #Predicate { $0.active })
        guard let schedules = try? context.fetch(descriptor) else { return }

        for schedule in schedules {
            for departure in schedule.dueDepartures(after: now, through: windowEnd) {
                do {
                    let leave = try await OrahClient.createPass(schedule.passTemplate, departure: departure)
                    // Record each booking immediately so a later failure can't cause it to be re-sent
                    schedule.lastBookedDeparture = departure
                    schedule.bookedLeaveIDs.append(leave.id)
                    try? context.save()
                } catch OrahError.notAuthenticated, OrahError.tokenExpired, OrahError.unauthorized {
                    // Every remaining request would fail the same way until the user logs in again
                    return
                } catch {
                    // Leave the rest of this schedule for the next run so bookings stay in order
                    break
                }
            }
        }
    }
}
