//
//  UQProgramPreset.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 2/12/2026.
//

import Foundation

/// A UQ program and the units it takes to finish, used to fill in the degree size from a studies report.
struct UQProgramPreset: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let totalUnits: Int
}

extension UQProgramPreset {
    static let all: [UQProgramPreset] = [
        // 3-Year Bachelors (48 units)
        UQProgramPreset(name: "B Computer Science", totalUnits: 48),
        UQProgramPreset(name: "B Information Technology", totalUnits: 48),
        UQProgramPreset(name: "B Science", totalUnits: 48),
        UQProgramPreset(name: "B Commerce", totalUnits: 48),
        UQProgramPreset(name: "B Business Management", totalUnits: 48),
        UQProgramPreset(name: "B Economics", totalUnits: 48),
        UQProgramPreset(name: "B Arts", totalUnits: 48),
        UQProgramPreset(name: "B Biomedical Science", totalUnits: 48),
        UQProgramPreset(name: "B Design", totalUnits: 48),
        UQProgramPreset(name: "B Nursing", totalUnits: 48),

        // 4-Year Bachelors & Honours (64 units)
        UQProgramPreset(name: "B Engineering(Hons)", totalUnits: 64),
        UQProgramPreset(name: "B Advanced Science(Hons)", totalUnits: 64),
        UQProgramPreset(name: "B Laws(Hons)", totalUnits: 64),
        UQProgramPreset(name: "B Pharmacy(Hons)", totalUnits: 64),
        UQProgramPreset(name: "B Physiotherapy(Hons)", totalUnits: 64),

        // Dual Degrees & Integrated Masters (64–88 units)
        UQProgramPreset(name: "B Commerce / B Science", totalUnits: 64),
        UQProgramPreset(name: "B Commerce / B Laws(Hons)", totalUnits: 80),
        UQProgramPreset(name: "B Engineering(Hons) / M Engineering", totalUnits: 80),
        UQProgramPreset(name: "B Engineering(Hons) / B Computer Science", totalUnits: 80),
        UQProgramPreset(name: "B Engineering(Hons) / B Science", totalUnits: 80),
        UQProgramPreset(name: "B Engineering(Hons) / B Commerce", totalUnits: 88),
        UQProgramPreset(name: "B Engineering(Hons) / B Mathematics", totalUnits: 80),

        // Postgraduate & Stand-Alone Honours (16–64 units)
        UQProgramPreset(name: "B Science(Hons)", totalUnits: 16),
        UQProgramPreset(name: "M Information Technology", totalUnits: 32),
        UQProgramPreset(name: "M Data Science", totalUnits: 32),
        UQProgramPreset(name: "M Business Administration", totalUnits: 24),
        UQProgramPreset(name: "D Medicine", totalUnits: 64)
    ]
}

extension UQProgramPreset {
    /// The units needed for the program named in a studies report, or nil if it isn't a known program.
    static func totalUnits(forProgram rawProgram: String) -> Int? {
        let normalized = normalize(rawProgram)
        return all.first { normalize($0.name) == normalized }?.totalUnits
    }

    /// Reduces a program name to one form so the report's spelling and the preset's match, e.g.
    /// "Bachelor of Engineering (Honours)" and "B Engineering(Hons)" both become "b engineering(hons)".
    private static func normalize(_ name: String) -> String {
        var text = name.lowercased()
        let replacements: [(String, String)] = [
            ("bachelor of ", "b "), ("master of ", "m "), ("doctor of ", "d "),
            ("(honours)", "(hons)"),
            (" (", "("), (" / ", "/"), (" /", "/"), ("/ ", "/"), (" & ", " and "),
        ]
        // Collapse runs of spaces first so the replacements see single spaces.
        text = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        for (from, to) in replacements {
            text = text.replacingOccurrences(of: from, with: to)
        }
        return text
    }
}
