//
//  AppLock.swift
//  Koalified
//
//  Face ID (or passcode) lock and the app-switcher cover, following the Privacy & security settings.
//

import SwiftUI
import LocalAuthentication

@MainActor @Observable
final class AppLock {
    /// True while the lock screen is up. Starts locked at launch when the lock is on.
    private(set) var isLocked: Bool
    /// True while the system Face ID prompt is up, which makes the app inactive without leaving it.
    private(set) var isAuthenticating = false
    private var leftAt: Date?

    init() {
        isLocked = UserDefaults.standard.bool(forKey: AppSettings.Key.faceIDLock)
    }

    private var isEnabled: Bool { UserDefaults.standard.bool(forKey: AppSettings.Key.faceIDLock) }

    private var delay: LockDelay {
        LockDelay(rawValue: UserDefaults.standard.string(forKey: AppSettings.Key.lockDelay) ?? "") ?? .oneMinute
    }

    /// Call as the app moves between active and background.
    func scenePhaseChanged(to phase: ScenePhase) {
        switch phase {
        case .background:
            if leftAt == nil { leftAt = .now }
        case .active:
            defer { leftAt = nil }
            guard isEnabled, !isLocked, let leftAt else { return }
            if Date.now.timeIntervalSince(leftAt) >= delay.seconds { isLocked = true }
        default:
            break
        }
    }

    /// Asks for Face ID, or the passcode if Face ID fails. Unlocks on success.
    func unlock() async {
        guard isLocked, !isAuthenticating else { return }
        if await authenticate(reason: String(localized: "Unlock Koalified")) { isLocked = false }
    }

    /// Used by the settings screen before the lock is turned on, so it can't be switched on if it can't be used.
    func authenticate(reason: String) async -> Bool {
        isAuthenticating = true
        defer { isAuthenticating = false }
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else { return false }
        return (try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) ?? false
    }
}

/// Covers the app: while locked, with an Unlock button, or while it's in the app switcher.
struct AppLockOverlay: View {
    let lock: AppLock
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppSettings.Key.blurInAppSwitcher) private var blursInAppSwitcher = true

    private var showsCover: Bool {
        lock.isLocked || (blursInAppSwitcher && scenePhase != .active && !lock.isAuthenticating)
    }

    var body: some View {
        ZStack {
            if showsCover {
                Color.screenBackground.ignoresSafeArea()
                    .transition(.opacity)

                if lock.isLocked {
                    VStack(spacing: 16) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 36, weight: .semibold))
                            .foregroundStyle(Color.textPrimary)
                        Text("Koalified is locked")
                            .font(.fredoka(.title2, .bold))
                            .foregroundStyle(Color.textPrimary)
                        PlainPrimaryButton(title: "Unlock") { Task { await lock.unlock() } }
                            .frame(maxWidth: 240)
                    }
                    .padding()
                }
            }
        }
        .animation(.easeOut(duration: 0.15), value: showsCover)
        .task(id: lock.isLocked) { await lock.unlock() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await lock.unlock() } }
        }
    }
}
