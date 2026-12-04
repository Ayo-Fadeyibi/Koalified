//
//  TermYearFields.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 25/10/2026.
//

import SwiftUI

/// Side-by-side controls for the semester (term) and the year.
struct TermYearFields: View {
    
    @Binding var term: Term
    @Binding var year: Int
    
    
    var body: some View {
        
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading) {
                
                Text("Semester")
                    .secondaryTextStyling()
                FloatingDropdown(options: Term.allCases, selection: $term, optionLabel: { $0.label })

            }
            
            VStack(alignment: .leading) {
                Text("Year")
                    .secondaryTextStyling()
                YearStepper(year: $year)
            }
            
        }.zIndex(10)
        
    }
}
