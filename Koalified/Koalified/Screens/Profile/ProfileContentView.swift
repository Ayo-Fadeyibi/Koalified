//
//  ProfileContentView.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 15/11/2026.
//

import SwiftUI
import SwiftData

struct ProfileContentView: View {
    
    @State private var showImport = false
    @AppStorage(RootView.tourPendingKey) private var tourPending = false

    private var destination1 = [ProfileDestination.notifications, .language, .privacySecurity]
    private var destination2 = [ProfileDestination.removeLink, ProfileDestination.deleteData]
    private var destination3 = [ProfileDestination.addWidget, .about, .comic, .helpFeedback]
    
    @Query private var userDetail: [UserDetails]
    
    private var content: UserDetails? { userDetail.first }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                
                SampleDataBanner()
                
                NavigationLink(value: ProfileDestination.userDetails) {
                    HStack {
                        VStack(alignment: .leading) {
                                
                            Text(content?.userName ?? "Your name")
                                    .font(.fredoka(.body, .semibold))
                                    .foregroundStyle(Color.textPrimary)
                                
                            Text(content?.userUniversity ?? "University of your choice")
                                    .secondaryTextStyling()
                                
                        }
                        
                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Color.textSecondary)
                    }
                    .padding()
                    .plainStyling()
              
                }
                .buttonStyle(.plain)
                
              
                PlainCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Your timetable")
                            .font(.fredoka(.body, .bold))
                        
                        Text("UQ timetable link · Imported today")
                            .secondaryTextStyling()
                        
                        PlainPrimaryButton(title: "Import again"){showImport = true}
                    }
                    
                }.padding(.bottom, 20)
                
                Text("Make it yours")
                    .font(.fredoka(.title2, .bold))
                    .foregroundStyle(Color.textPrimary)
                
                PlainCard {
                    ForEach(destination1, id: \.self) { destination in
                        ProfileRow(destination: destination)
                        if destination != destination1.last {
                            Divider().padding(.horizontal, 14).overlay(Color.textSecondary)
                        }
                    }
                }.padding(.bottom, 20)
                
                Text("Semester Data")
                    .font(.fredoka(.title2, .bold))
                    .foregroundStyle(Color.textPrimary)
                

          
                PlainCard {
                    ForEach(destination2, id: \.self) { destination in
                        ProfileRow(destination: destination)
                        if destination != destination2.last {
                            Divider().padding(.horizontal, 14).overlay(Color.textSecondary)
                        }
                    }
                }.padding(.bottom, 20)
                
                Text("More")
                    .font(.fredoka(.title2, .bold))
                    .foregroundStyle(Color.textPrimary)

                PlainCard {
                    ForEach(destination3, id: \.self) { destination in
                        ProfileRow(destination: destination)
                        Divider().padding(.horizontal, 14).overlay(Color.textSecondary)
                    }
                    // RootView closes Settings and starts the tour on Today.
                    ProfileActionRow(title: "Take the tour") { tourPending = true }
                }.padding(.bottom, 20)
                
            }
        }.scrollIndicators(.hidden)
            .background(Color.screenBackground.ignoresSafeArea())
            .sheet(isPresented: $showImport) { ImportLinkSheet().sheetBorder() }

    }
}


#Preview {
    ProfileContentView()
}
