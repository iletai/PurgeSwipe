import BaseNavigationStack
import SwiftUI

/// One router per navigation stack; screens read it with `@Environment(AppRouter.self)`.
/// Three tabs (Inbox / Pinned / Settings) each own a stack, so a pushed deck never leaks into another tab.
struct RootView: View {
    @State private var tabs = AppTabs()
    @State private var inboxRouter = AppRouter()
    @State private var pinnedRouter = AppRouter()
    @State private var settingsRouter = AppRouter()
    @State private var library = LibraryModel()
    @State private var session = CleanupSession()
    @State private var usage = DemoLibrary.usage()
    @State private var pins = PinStore()
    @AppStorage(OnboardingView.completedKey) private var hasCompletedOnboarding = false
    @AppStorage(AppAppearance.storageKey) private var appearance = AppAppearance.system.rawValue

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                TabView(selection: $tabs.selection) {
                    BaseNavigationContainer(
                        router: inboxRouter,
                        content: { HomeView() },
                        destination: { AppRouteView(route: $0) },
                        sheet: { AppSheetView(sheet: $0) },
                        cover: { _ in EmptyView() }
                    )
                    .tabItem { Label(AppTab.inbox.titleKey, systemImage: AppTab.inbox.symbol) }
                    .tag(AppTab.inbox)

                    BaseNavigationContainer(
                        router: pinnedRouter,
                        content: { PinnedView() },
                        destination: { AppRouteView(route: $0) },
                        sheet: { AppSheetView(sheet: $0) },
                        cover: { _ in EmptyView() }
                    )
                    .tabItem { Label(AppTab.pinned.titleKey, systemImage: AppTab.pinned.symbol) }
                    .tag(AppTab.pinned)

                    BaseNavigationContainer(
                        router: settingsRouter,
                        content: { SettingsView() },
                        destination: { AppRouteView(route: $0) },
                        sheet: { AppSheetView(sheet: $0) },
                        cover: { _ in EmptyView() }
                    )
                    .tabItem { Label(AppTab.settings.titleKey, systemImage: AppTab.settings.symbol) }
                    .tag(AppTab.settings)
                }
            } else {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
            }
        }
        .environment(library)
        .environment(session)
        .environment(usage)
        .environment(pins)
        .environment(tabs)
        // ATT and the ad SDK wait until the first-run tour is done.
        .task(id: hasCompletedOnboarding) {
            if DemoLibrary.isOn {
                library.refresh(session: session)
                DemoLibrary.open(session: session, router: inboxRouter)
            } else if hasCompletedOnboarding {
                await Ads.start()
            }
        }
        .preferredColorScheme(AppAppearance(rawValue: appearance)?.colorScheme)
    }
}
