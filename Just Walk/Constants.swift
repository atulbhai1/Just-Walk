//
//  Constants.swift
//  Just Walk
//
//  Created by Atul Nitin on 11/11/26.
//

import SwiftUI

let lightBlue = Color(red:176/255, green:205/255, blue: 230/255)
let gentlePurple = Color(red: 162/255, green: 144/255, blue: 183/255)
let betterBrown = Color(red: 148/255, green: 109/255, blue: 109/255)
let notQuiteWhite = Color(red: 253/255, green: 244/255, blue: 210/255)

// How many days ahead scheduled passes get booked as upcoming Orah leaves.
// Stored in UserDefaults so a settings screen can bind to it with @AppStorage(bookingWindowDaysKey).
let bookingWindowDaysKey = "bookingWindowDays"
let defaultBookingWindowDays = 3
