import SwiftUI
import SwiftData

/// App entry point. Hosts `RootView` with the shared model container.
@main struct KoalifiedApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @AppStorage("appColorScheme") private var appColorScheme: AppColorScheme = .system
    @State private var showSplash = true
    @State private var appLock = AppLock()

    init() {
        // Use Fredoka in tab bar labels, segmented pickers and navigation titles.
        Fredoka.applyAppearance()
    }
    
    var body: some Scene {
        WindowGroup {
            // The ZStack gives the transitions a container to animate in; without one the swap can just jump.
            ZStack {
                // Solid backdrop so the window colour never shows through mid cross-fade.
                Color.screenBackground.ignoresSafeArea()

                // Every launch opens on the splash. On the first run RootView then shows the
                // onboarding flow (language, import); after that it goes straight to the tabs.
                if !showSplash {
                    RootView()
                        .modelContainer(AppStore.container)
                        .transition(.opacity)
                } else {
                    SplashView { showSplash = false }
                        .transition(.opacity)
                }
            }
            // Re-sync notifications and widget data whenever the app becomes active. On the container
            // so it still catches the launch, when RootView doesn't exist yet behind the splash.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    AppSync.dataChanged(in: AppStore.container.mainContext)
                }
                appLock.scenePhaseChanged(to: phase)
            }
            // Above everything, so the lock and the app-switcher cover hide the splash and onboarding too.
            .overlay { AppLockOverlay(lock: appLock) }
            // On the container, not RootView, so the splash and onboarding follow the chosen theme too.
            .preferredColorScheme(appColorScheme.colorScheme)
            // Animate the swaps here, on the container. A bare withAnimation around an
            // @AppStorage write doesn't reliably carry the animation into a view swap.
            .animation(.easeInOut(duration: 0.7), value: showSplash)
            .animation(.easeInOut(duration: 0.7), value: hasOnboarded)
        }
    }
}
