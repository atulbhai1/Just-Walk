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

    
    init(name: String, timeDelta: TimeInterval, notes: String, location: String, transport: String) throws {
        self.name = name
        self.timeDelta = timeDelta
        self.notes = notes
        self.location = location
        self.transport = transport
    }
}
