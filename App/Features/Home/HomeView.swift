import BaseNavigationStack
import SwiftUI

/// Home "Inbox": the weekly screenshot pile, by deck, plus the older queue and the last cleanup.
struct HomeView: View {
    @Environment(LibraryModel.self) private var library
    @Environment(CleanupSession.self) private var session
    @Environment(UsageStore.self) private var usage
    @Environment(PinStore.self) private var pins
    @Environment(AppTabs.self) private var tabs
    @Environment(AppRouter.self) private var router
    @Environment(\.isPro) private var isPro
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if library.isLoading {
                    skeleton
                } else if !library.access.canRead {
                    accessNotice
                } else if library.isEmptyLibrary {
                    emptyLibrary
                } else {
                    if library.access == .limited { limitedBanner }
                    if library.scanFailed {
                        scanFailedCard
                    } else if screenshotsReady {
                        hero
                        if let last = usage.lastCleanup {
                            LastCleanupCard(last: last)
                            if usage.weeksClear > 0 {
                                StreakCard(weeksClear: usage.weeksClear, recentWeeks: usage.recentWeeks)
                            }
                        }
                        byDeck
                        olderQueue
                        pinnedRow
                    } else {
                        ScanningCard()
                    }
                }
                if !isPro { BannerAdView() }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(Palette.background)
        .navigationTitle("home.title")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    tabs.selection = .settings
                } label: {
                    Label("settings.title", systemImage: "gearshape")
                }
                .accessibilityIdentifier("home.settings")
            }
        }
        .task {
            session.excludedIDs = pins.ids
            library.refresh(session: session)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                session.excludedIDs = pins.ids
                library.refresh(session: session)
            }
        }
        .onChange(of: pins.ids) { _, ids in
            session.excludedIDs = ids
        }
    }

    // MARK: Inbox data

    private var screenshots: [CleanupAsset] { session.assets(.screenshots) }
    private var screenshotsReady: Bool { library.isReady(.screenshots) }

    /// Shots taken since the last confirmed cleanup (all of them on the first run).
    private var newShots: [CleanupAsset] {
        let cutoff = usage.lastCleanupDate ?? .distantPast
        return screenshots.filter { ($0.creationDate ?? .distantPast) > cutoff }
    }

    private var olderShots: [CleanupAsset] {
        let cutoff = Date.now.addingTimeInterval(-30 * 86400)
        return screenshots.filter { asset in
            guard let date = asset.creationDate else { return false }
            return date < cutoff
        }
    }

    private var largestDeckBytes: Int64 {
        max(1, DeckKind.allCases.map { session.assets($0).totalBytes }.max() ?? 1)
    }

    // MARK: Hero

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if usage.weeksClear > 0 {
                    Label("home.hero.weeksClear \(usage.weeksClear)", systemImage: "flame.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Palette.deckInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Brand.gold, in: .capsule)
                        .accessibilityIdentifier("home.streak")
                } else {
                    Label("home.hero.badge", systemImage: "sparkles")
                        .font(.caption.weight(.bold))
                        .textCase(.uppercase)
                        .foregroundStyle(Palette.deckInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Brand.gold, in: .capsule)
                }
                Spacer(minLength: 8)
                if usage.weeksClear > 0 {
                    Text("home.hero.week \(usage.weeksClear)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.82))
                } else if usage.lastCleanupDate == nil {
                    Text("home.hero.firstRun")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.82))
                }
            }

            if screenshotsReady {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(newShots.count.formatted(.number.locale(AppLanguage.locale)))
                        .font(.display(58))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                    Text("home.hero.newShots")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.9))
                }
                Text(usage.lastCleanupDate == nil
                    ? "home.hero.total \(newShots.totalBytes.byteString)"
                    : "home.hero.since \(newShots.totalBytes.byteString)")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                Button {
                    router.push(.deck(.screenshots))
                } label: {
                    Text("home.hero.start")
                        .font(.headline)
                        .foregroundStyle(Palette.deckInk)
                        .padding(.horizontal, 22)
                        .frame(minHeight: 46)
                        .background(.white, in: .capsule)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("home.start")
                .padding(.top, 4)
            } else {
                ProgressView()
                    .tint(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 88)
                Text("home.analyzing \(Int((library.progress[.screenshots] ?? 0) * 100))")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Brand.hero, in: .rect(cornerRadius: Metrics.heroRadius))
        .shadow(color: Palette.blue.opacity(0.28), radius: 24, y: 12)
        .accessibilityElement(children: .contain)
    }

    // MARK: Sections

    private var byDeck: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("home.byDeck", detail: screenshotsReady ? Text("home.itemCount \(library.itemCount)") : nil)
            VStack(spacing: 8) {
                ForEach(DeckKind.allCases) { kind in
                    InboxDeckRow(kind: kind, largestDeckBytes: largestDeckBytes) {
                        if kind == .videos, !isPro {
                            router.present(sheet: .paywall)
                        } else {
                            router.push(.deck(kind))
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var olderQueue: some View {
        if screenshotsReady, !olderShots.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                sectionHeader("home.older", detail: nil, pro: !isPro)
                Button {
                    if !isPro { router.present(sheet: .paywall) }
                } label: {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: Metrics.tileRadius, style: .continuous)
                            .fill(Palette.gold.opacity(0.16))
                            .frame(width: 40, height: 40)
                            .overlay {
                                Image(systemName: "clock.arrow.circlepath")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(Palette.gold)
                            }
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("home.older.count \(olderShots.count)")
                                .font(.headline)
                            Text("home.older.body \(olderShots.totalBytes.byteString)")
                                .font(.footnote)
                                .foregroundStyle(Palette.secondaryText)
                        }
                        Spacer(minLength: 8)
                        if !isPro {
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Palette.secondaryText)
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(12)
                    .background(Palette.card, in: .rect(cornerRadius: Metrics.cardRadius))
                    .contentShape(.rect(cornerRadius: Metrics.cardRadius))
                }
                .buttonStyle(.plain)
                .disabled(isPro)
                .accessibilityIdentifier("home.older")
            }
        }
    }

    /// Board frame 12: the vault row. Hidden until something is actually pinned.
    @ViewBuilder
    private var pinnedRow: some View {
        let pinned = pinnedCount
        if pinned > 0 {
            Button {
                tabs.selection = .pinned
            } label: {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: Metrics.tileRadius, style: .continuous)
                        .fill(Palette.accentSoft)
                        .frame(width: 40, height: 40)
                        .overlay {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Palette.blue)
                        }
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("home.pinned.count \(pinned)")
                            .font(.headline)
                        Text("home.pinned.body")
                            .font(.footnote)
                            .foregroundStyle(Palette.secondaryText)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.secondaryText)
                        .accessibilityHidden(true)
                }
                .padding(12)
                .background(Palette.card, in: .rect(cornerRadius: Metrics.cardRadius))
                .contentShape(.rect(cornerRadius: Metrics.cardRadius))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home.pinned")
        }
    }

    /// Pinned ids that still exist in a deck.
    private var pinnedCount: Int {
        var seen = Set<String>()
        return DeckKind.allCases
            .flatMap { session.assets($0) }
            .filter { pins.isPinned($0.id) && seen.insert($0.id).inserted }
            .count
    }

    private func sectionHeader(_ title: LocalizedStringKey, detail: Text?, pro: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.title3.bold())
            if pro {
                Text("home.pro")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Palette.gold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Palette.gold.opacity(0.14), in: .capsule)
            }
            Spacer()
            if let detail {
                detail
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .monospacedDigit()
            }
        }
    }

    // MARK: States

    @ViewBuilder
    private var accessNotice: some View {
        switch library.access {
        case .notDetermined:
            notice(
                symbol: "photo.on.rectangle.angled",
                title: "home.needAccess",
                body: "home.needAccessBody",
                action: "onboarding.choose"
            ) {
                Task { await library.requestAccess(session: session) }
            }
        case .denied:
            notice(
                symbol: "lock.slash",
                title: "home.denied.title",
                body: "home.denied.body",
                action: "home.openSettings"
            ) {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        case .limited:
            // The inbox carries a gold banner instead; nothing blocks the screen.
            EmptyView()
        case .granted:
            EmptyView()
        }
    }

    /// Board frame 08: compact gold banner above the partial inbox.
    private var limitedBanner: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("home.limited.title")
                    .font(.subheadline.weight(.bold))
                Text("home.limited.body \(library.itemCount)")
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
            Spacer(minLength: 8)
            Button("home.manageAccess") { PhotoLibrary.presentLimitedPicker() }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.deckInk)
                .padding(.horizontal, 12)
                .frame(minHeight: 32)
                .background(Brand.gold, in: .capsule)
                .buttonStyle(.plain)
                .accessibilityIdentifier("home.manageAccess")
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.gold.opacity(0.14), in: .rect(cornerRadius: Metrics.cardRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.cardRadius)
                .strokeBorder(Palette.gold.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: Scanning

    /// Board frame 11: what happened, Retry first, last summary preserved.
    private var scanFailedCard: some View {
        VStack(spacing: 14) {
            RoundedRectangle(cornerRadius: Metrics.tileRadius, style: .continuous)
                .fill(Palette.coral.opacity(0.12))
                .frame(width: 56, height: 56)
                .overlay {
                    Image(systemName: "bolt.horizontal.circle")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(Palette.coral)
                }
                .accessibilityHidden(true)
            Text("scan.failed.title")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
            Text("scan.failed.body")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
                .multilineTextAlignment(.center)
            Button {
                library.retry(session: session)
            } label: {
                WideLabel("scan.retry")
            }
            .buttonStyle(.brand)
            .accessibilityIdentifier("home.retry")
            if let last = usage.lastCleanup {
                Text("home.lastCleanupBody \(AppLanguage.text("noun.photos \(last.count)")) \(last.bytes.byteString)")
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .cardBackground()
    }

    private func notice(
        symbol: String, title: LocalizedStringKey, body: LocalizedStringKey, action: LocalizedStringKey,
        perform: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            RoundedRectangle(cornerRadius: Metrics.tileRadius, style: .continuous)
                .fill(Palette.accentSoft)
                .frame(width: 52, height: 52)
                .overlay {
                    Image(systemName: symbol)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Palette.blue)
                }
                .accessibilityHidden(true)
            Text(title).font(.title3.bold())
            Text(body).foregroundStyle(Palette.secondaryText)
            Button(action: perform) { WideLabel(action) }
                .buttonStyle(.brand)
        }
        .cardBackground()
    }

    private var emptyLibrary: some View {
        ContentUnavailableView {
            Label("home.empty.title", systemImage: "photo.on.rectangle.angled")
        } description: {
            Text("home.empty.body")
        } actions: {
            if library.access == .limited {
                Button("home.manageAccess") { PhotoLibrary.presentLimitedPicker() }
                    .buttonStyle(.bordered)
            }
        }
        .cardBackground()
    }

    /// Inbox-shaped shimmer, not grey boxes.
    private var skeleton: some View {
        VStack(spacing: 20) {
            RoundedRectangle(cornerRadius: Metrics.heroRadius)
                .fill(Brand.hero)
                .frame(height: 190)
                .overlay(alignment: .bottomLeading) {
                    VStack(alignment: .leading, spacing: 10) {
                        Capsule().fill(.white.opacity(0.5)).frame(width: 120, height: 14)
                        Capsule().fill(.white.opacity(0.7)).frame(width: 90, height: 46)
                        Capsule().fill(.white.opacity(0.4)).frame(width: 180, height: 12)
                    }
                    .padding(20)
                }
            VStack(spacing: 8) {
                ForEach(DeckKind.allCases) { kind in
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: Metrics.tileRadius)
                            .fill(Brand.tile(kind))
                            .frame(width: 40, height: 40)
                        VStack(alignment: .leading, spacing: 6) {
                            Capsule().fill(Palette.fill).frame(width: 110, height: 12)
                            Capsule().fill(Palette.fill).frame(width: 150, height: 9)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .background(Palette.card, in: .rect(cornerRadius: Metrics.cardRadius))
                }
            }
        }
        .redacted(reason: .placeholder)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("home.loading")
    }
}
