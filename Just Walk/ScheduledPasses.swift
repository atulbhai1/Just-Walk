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
    var lastRun: Date = Date()
    var passTemplate: Pass
    
    init(created: Date, starts: Date, repeatsHowOften: RepeatFrequency, name: String, passTemplate: Pass) throws {
        self.created = created
        self.starts = starts
        self.repeatsHowOften = repeatsHowOften
        self.name = name
        self.passTemplate = passTemplate
    }
}

