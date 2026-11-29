import BaseNavigationStack
import Observation
import SwiftUI

/// Pushed screens. Recipes (tabs, deep links): skill `iletai-libs` references/navigation.md.
enum AppRoute: Hashable, Sendable {
    case settings
    case deck(DeckKind)
    /// "Pick the best" over the near-duplicate sets (board frame 21).
    case similarGroups
    case review
}

/// Bottom tabs, one navigation stack each. Board v3 shows Inbox / Pinned / Settings.
enum AppTab: String, Hashable, CaseIterable, Identifiable {
    case inbox, pinned, settings

    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .inbox: "tab.inbox"
        case .pinned: "tab.pinned"
        case .settings: "tab.settings"
        }
    }

    var symbol: String {
        switch self {
        case .inbox: "tray.full"
        case .pinned: "pin"
        case .settings: "gearshape"
        }
    }
}

/// Shared tab selection, so the inbox gear can jump to the Settings tab.
@MainActor
@Observable
final class AppTabs {
    var selection: AppTab

    /// Screenshot runs can open a tab directly (`-tab pinned`); real launches start on the inbox.
    init() {
        let raw = UserDefaults.standard.string(forKey: "tab") ?? ""
        selection = AppTab(rawValue: raw) ?? .inbox
    }
}

/// Sheets. Hash by `id` if a payload is not Hashable.
enum AppSheet: Identifiable, Hashable, Sendable {
    case paywall
    var id: String {
        switch self {
        case .paywall: "paywall"
        }
    }
}

/// Full-screen covers; keep the placeholder until the app needs one.
enum AppCover: Identifiable, Hashable, Sendable {
    case unused
    var id: String { "unused" }
}

typealias AppRouter = NavigationRouter<AppRoute, AppSheet, AppCover>

struct AppRouteView: View {
    let route: AppRoute
    var body: some View {
        switch route {
        case .settings: SettingsView()
        case .deck(let kind): DeckView(kind: kind)
        case .similarGroups: SimilarGroupsView()
        case .review: ReviewView()
        }
    }
}

struct AppSheetView: View {
    let sheet: AppSheet
    var body: some View {
        switch sheet {
        case .paywall: PaywallHostView()
        }
    }
}
