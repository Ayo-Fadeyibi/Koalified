//
//  NotificationSettings.swift
//  Koalified
//
//  Created by Ayooluwa Fadeyibi on 15/11/2026.
//

import SwiftUI
import SwiftData
import UserNotifications

struct NotificationSettingsView: View {
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(AppSettings.Key.assessmentReminders) private var isToggleAssessmentReminder = true
    @AppStorage(AppSettings.Key.assessmentReminderDays) private var selectedNumber = 1
    @AppStorage(AppSettings.Key.classReminders) private var isToggleClassReminder = false
    @AppStorage(AppSettings.Key.classReminderMinutes) private var selectedClassMinutes = 15

    /// True once the user has said no to notifications in iOS Settings, so the toggles can't deliver anything.
    @State private var permissionDenied = false

    private let classLeadOptions = [5, 10, 15, 30, 45, 60, 90, 120]

    /// "15 min", "1 hr", "1 hr 30 min".
    private func leadLabel(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
    
    var body: some View {
        
        VStack(alignment: .leading, spacing: 16) {
            
            Text("Notifications")
                .primaryTextStyling()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    
                    PlainCard {
                        Text("A nudge before it's due")
                            .font(.fredoka(.title2, .bold))
                            .foregroundStyle(Color.textPrimary)
                        
                        Text("Choose the reminders you want for classes and assessments.")
                            .secondaryTextStyling()
                    }
                    .appearAnimation(order: 0)
                    
                    if permissionDenied {
                        PlainCard(bgColor: Color.tintAmber) {
                            Text("Notifications are off for Koalified")
                                .font(.fredoka(.headline, .bold))
                                .foregroundStyle(Color.textPrimary)
                            Text("Turn them on in Settings to get reminders.")
                                .secondaryTextStyling()
                            PlainPillButton(title: "Open Settings", horizontalPadding: 14, verticalPadding: 8) {
                                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                            }
                        }
                        .transition(.opacity.combined(with: .offset(y: -6)))
                    }

                    PlainCard {
                        Text("Controls")
                            .font(.fredoka(.title3, .bold))
                            .foregroundStyle(Color.textPrimary)
                        
                        Toggle(isOn: $isToggleAssessmentReminder.animation(.easeInOut(duration: 0.2))) {
                            Text("Assessment reminders")
                                .font(.fredoka(.body, .bold))
                                .foregroundStyle(Color.textPrimary)
                        }.padding()
                            .plainStyling()
                        
                        // Only offer a lead time while the matching reminder is on
                        if isToggleAssessmentReminder {
                            HStack {
                                Text("Remind me (days before)")
                                    .font(.fredoka(.body, .bold))
                                    .foregroundStyle(Color.textPrimary)
                                
                                Spacer()
                                
                                FloatingDropdown(options: Array(1...50), selection: $selectedNumber, optionLabel: { String($0) })
                                    .frame(width: 90)
                            }
                            // The dropdown carries its own padding, so trim the row's to match the toggle rows' height
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                            .plainStyling()
                            // Keeps the open menu floating above anything below this row
                            .zIndex(10)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        
                        Toggle(isOn: $isToggleClassReminder.animation(.easeInOut(duration: 0.2))) {
                            Text("Class reminders")
                                .font(.fredoka(.body, .bold))
                                .foregroundStyle(Color.textPrimary)
                        }.padding()
                            .plainStyling()
                        
                        if isToggleClassReminder {
                            HStack {
                                Text("Before class")
                                    .font(.fredoka(.body, .bold))
                                    .foregroundStyle(Color.textPrimary)
                                
                                Spacer()
                                
                                FloatingDropdown(options: classLeadOptions, selection: $selectedClassMinutes, optionLabel: { leadLabel($0) })
                                    .frame(width: 130)
                            }
                            // The dropdown carries its own padding, so trim the row's to match the toggle rows' height
                            .padding(.horizontal)
                            .padding(.vertical, 8)
                            .plainStyling()
                            // Keeps the open menu floating above anything below this row
                            .zIndex(5)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                    }
                    // Floats the open menus above the footnote below the card
                    .zIndex(1)
                    .appearAnimation(order: 1)
                    
                    Text("Device permissions control whether alerts can appear. Changes apply to future reminders.")
                        .secondaryTextStyling()
                        .appearAnimation(order: 2)
                }
                // Room for the last dropdown's menu to open without being clipped by the scroll view
                .padding(.bottom, 300)
            }
            .scrollIndicators(.hidden)
            
        }.mainContainerStyling()
            .task { await refreshPermission() }
            // Coming back from iOS Settings: the answer may have changed.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await refreshPermission() } }
            }
            // Turning a reminder on asks for permission the first time; any change rebuilds the schedule.
            .onChange(of: isToggleAssessmentReminder) { _, isOn in settingChanged(askingPermission: isOn) }
            .onChange(of: isToggleClassReminder) { _, isOn in settingChanged(askingPermission: isOn) }
            .onChange(of: selectedNumber) { settingChanged() }
            .onChange(of: selectedClassMinutes) { settingChanged() }
            .animation(.easeOut(duration: 0.2), value: permissionDenied)
        
    }
}

extension NotificationSettingsView {
    private func refreshPermission() async {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        permissionDenied = status == .denied
    }

    private func settingChanged(askingPermission: Bool = false) {
        Task {
            if askingPermission { _ = await NotificationScheduler.requestPermissionIfNeeded() }
            await refreshPermission()
            AppSync.dataChanged(in: modelContext)
        }
    }
}

#Preview {
    NotificationSettingsView()
}
