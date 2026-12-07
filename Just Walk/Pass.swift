//
//  Pass.swift
//  Just Walk
//
//  Created by Atul Nitin on 11/22/26.
//
//Defines Pass and creation process

import SwiftData
import Foundation

enum Transport: String, Codable, CaseIterable {
    case walking = "WALKING"   // replace with the real values from your captured request
    case car = "CAR"
    case bus = "BUS"
}

@Model
final class Pass{
    var name: String
    var timeDelta: TimeInterval
    var notes: String
    var location: String
    var transport: String
    // True when this pass only exists as a ScheduledPass template, so it can be filtered out of real pass lists
    var isTemplate: Bool = false
    
    init(name: String, timeDelta: TimeInterval, notes: String, location: String, transport: String, isTemplate: Bool = false) {
        self.name = name
        self.timeDelta = timeDelta
        self.notes = notes
        self.location = location
        self.transport = transport
        self.isTemplate = isTemplate
    }
}
