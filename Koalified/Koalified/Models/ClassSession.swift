//
//  ClassSession.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 24/10/2026.
//
import Foundation
import SwiftData
import SwiftUI

/*
 The kind of class a session is.
 */
enum SessionType: String, Codable, CaseIterable {
    // Original 5 cases
        case LEC   // Lecture
        case TUT   // Tutorial
        case PRA   // Practical
        case STU   // Studio
        case APP   // Applied Class
        
        // The remaining 13 official UQ session types
        case WKS   // Workshop
        case CLN   // Clinical Teaching
        case SEM   // Seminar
        case EXM   // Exam
        case REC   // Recorded
        case PLM   // Placement
        case FLD   // Fieldwork
        case SYM   // Symposium
        case CON   // Consultation
        case EVT   // Event
        case COM   // IT Computing
        case PAS   // Peer Assisted Study Session (PASS)
    
        case unknown

    /// Localized name shown in the UI.
    var label: LocalizedStringKey {
        switch self {
        case .LEC: "Lecture"
        case .TUT: "Tutorial"
        case .PRA: "Practical"
        case .STU: "Studio"
        case .APP: "Applied"
        case .WKS: "Workshop"
        case .CLN: "Clinical"
        case .SEM: "Seminar"
        case .EXM: "Exam"
        case .REC: "Recorded"
        case .PLM: "Placement"
        case .FLD: "Fieldwork"
        case .SYM: "Symposium"
        case .CON: "Consultation"
        case .EVT: "Event"
        case .COM: "Computing"
        case .PAS: "PASS"
        case .unknown: "Class"
        }
    }

    // Localized name as a plain `String`, for places that can't take a `LocalizedStringKey` (e.g. the widget snapshot).
    var localizedName: String {
        switch self {
        case .LEC: String(localized: "Lecture")
        case .TUT: String(localized: "Tutorial")
        case .PRA: String(localized: "Practical")
        case .STU: String(localized: "Studio")
        case .APP: String(localized: "Applied")
        case .WKS: String(localized: "Workshop")
        case .CLN: String(localized: "Clinical")
        case .SEM: String(localized: "Seminar")
        case .EXM: String(localized: "Exam")
        case .REC: String(localized: "Recorded")
        case .PLM: String(localized: "Placement")
        case .FLD: String(localized: "Fieldwork")
        case .SYM: String(localized: "Symposium")
        case .CON: String(localized: "Consultation")
        case .EVT: String(localized: "Event")
        case .COM: String(localized: "Computing")
        case .PAS: String(localized: "PASS")
        case .unknown: String(localized: "Class")
        }
    }
}

/*
 One scheduled class (lecture, tutorial or practical) for a course, with its time and room.  `icsUID` is the event's ID in an imported calendar file, used to recognise it on re-import.
 */
@Model
final class ClassSession {
    var start: Date // Start time of the session (e.g 20260305T140000) coonverted to an actual date extracted from the timetable
    var end: Date // End time of the session
    var type: SessionType // Type of session (e.g lecture, workshop, etc)
    var room: String? // Room which the session is being held (e.g 23-243)
    var building: String? //The building where each session is held (e.g Andrew Liveris Building)
    var icsUID: String? // The unique ID extracted from the timetable to tell each session apart
    var course: Course? // The course of the session being held
    var clashable: Bool? // Represents if a session clashes with another session

    //This is standard swift initialisation of the variables, data won't be stored unless this is written
    init(start: Date, end: Date, type: SessionType, room: String? = nil, building: String? = nil, icsUID: String? = nil, course: Course? = nil, clashable: Bool? = nil) {
        self.start = start
        self.end = end
        self.type = type
        self.room = room
        self.building = building
        self.icsUID = icsUID
        self.course = course
        self.clashable = clashable
    }

    // This returns "Building · Room", skipping whichever part is missing; `nil` when neither is known.
    var locationText: String? {
        let parts = [building, room].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
