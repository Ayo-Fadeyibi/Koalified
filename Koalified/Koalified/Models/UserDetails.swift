//
//  UserDetails.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 22/11/2026.
//

import Foundation
import SwiftData

/**
 This represent the student card that will be displayed in the profile screen
 */
@Model
final class UserDetails{
    var userName: String?
    var studentNumber: String?
    var graduationDate: Date?
    var userUniversity: String?
    var program: String?  // Degree program, e.g. "Bachelor of Computer Science".

    init(userName: String? = nil, studentNumber: String? = nil, graduationDate: Date? = nil, userUniversity: String? = nil, program: String? = nil) {
        self.userName = userName
        self.studentNumber = studentNumber
        self.graduationDate = graduationDate
        self.userUniversity = userUniversity
        self.program = program
    }

}
