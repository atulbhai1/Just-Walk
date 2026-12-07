//
//  ScheduledPasses.swift
//  Just Walk
//
//  Created by Atul Nitin on 11/22/26.
//
//Defines Scheduled Pass, conducts continuous check
import SwiftData
import Foundation

enum RepeatFrequency: String, Codable, CaseIterable {
    case daily
    case weekly
    case monthly
}

@Model
final class ScheduledPass{
    var created: Date
    var starts: Date
    var repeatsHowOften: RepeatFrequency
    var active: Bool = true
    var name: String
    // Departure time of the most recent occurrence booked with Orah; nil until the first booking.
    // Occurrences at or before this are never booked again, which prevents duplicate leaves.
    var lastBookedDeparture: Date? = nil
    // Orah leave IDs created from this schedule, kept so upcoming leaves can be cancelled later
    var bookedLeaveIDs: [Int] = []
    // Each scheduled pass owns its template; deleting the schedule deletes the template too
    @Relationship(deleteRule: .cascade) var passTemplate: Pass
    
    init(created: Date, starts: Date, repeatsHowOften: RepeatFrequency, name: String, passTemplate: Pass) {
        self.created = created
        self.starts = starts
        self.repeatsHowOften = repeatsHowOften
        self.name = name
        passTemplate.isTemplate = true
        self.passTemplate = passTemplate
    }
}

extension RepeatFrequency {
    var calendarComponent: Calendar.Component {
        switch self {
        case .daily: .day
        case .weekly: .weekOfYear
        case .monthly: .month
        }
    }
}

extension ScheduledPass {
    /// Departure times that still need booking: occurrences after `now`, up to `windowEnd`,
    /// that come after the last departure already booked.
    func dueDepartures(after now: Date, through windowEnd: Date, calendar: Calendar = .current) -> [Date] {
        let alreadyBookedThrough = lastBookedDeparture ?? .distantPast
        var departures: [Date] = []
        var index = 0
        // Each occurrence is offset from `starts` rather than from the previous occurrence,
        // so a monthly pass on the 31st doesn't drift to the 28th after February
        while let occurrence = calendar.date(byAdding: repeatsHowOften.calendarComponent, value: index, to: starts),
              occurrence <= windowEnd {
            if occurrence > now && occurrence > alreadyBookedThrough {
                departures.append(occurrence)
            }
            index += 1
        }
        return departures
    }
}


//**UN
