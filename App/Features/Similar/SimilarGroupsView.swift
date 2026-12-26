import BaseNavigationStack
import SwiftUI

/// Board frame 21: "Pick the best" walks the near-duplicate sets one at a time. The keeper is starred
/// in gold; the rest join the same review batch, so nothing deletes from here.
struct SimilarGroupsView: View {
    @Environment(CleanupSession.self) private var session
    @Environment(UsageStore.self) private var usage
    @Environment(AppRouter.self) private var router
    @Environment(\.isPro) private var isPro

    private var groups: [SimilarGroup] { session.similarGroups }
    private var group: SimilarGroup? { session.currentGroup }

    private var progress: Double {
        groups.isEmpty ? 0 : Double(min(session.groupPosition, groups.count)) / Double(groups.count)
    }

    var body: some View {
        ZStack {
            Brand.deck
            if let group {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("groups.subtitle \(group.assets.count) \(group.totalBytes.byteString) \(groups.count)")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.62))
                            .fixedSize(horizontal: false, vertical: true)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                            ForEach(group.orderedAssets) { asset in
                                SimilarCard(asset: asset, isBest: asset.id == group.bestID)
                            }
                        }
                        whyCard(group)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 112)
                    .padding(.bottom, 200)
                }
                .scrollIndicators(.hidden)
            } else {
                doneState
            }
        }
        .ignoresSafeArea()
        .overlay(alignment: .top) { topBar }
        .overlay(alignment: .bottom) {
            if let group { footer(group) }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .preferredColorScheme(.dark)
        .environment(\.colorScheme, .dark)
    }

    // MARK: Chrome

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button { router.pop() } label: {
                    Image(systemName: "chevron.left")
                        .font(.title3.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.12), in: .circle)
                        .overlay(Circle().strokeBorder(.white.opacity(0.14), lineWidth: 1))
                }
                .accessibilityLabel("common.back")
                .accessibilityIdentifier("groups.back")

                Text("groups.title")
                    .font(.subheadline.weight(.semibold))

                Spacer(minLength: 8)

                Text("groups.counter \(min(session.groupPosition + 1, groups.count)) \(groups.count)")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .padding(.horizontal, 12)
                    .frame(minHeight: 36)
                    .background(.white.opacity(0.10), in: .capsule)
                    .overlay(Capsule().strokeBorder(.white.opacity(0.12), lineWidth: 1))
                    .accessibilityIdentifier("groups.counter")
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    private func footer(_ group: SimilarGroup) -> some View {
        VStack(spacing: 10) {
            BrandProgressBar(fraction: progress, height: 3)
            Button { keepBest(group) } label: {
                Label("groups.keepBest \(group.rejects.count)", systemImage: "checkmark")
            }
            .buttonStyle(BrandButtonStyle(gradient: Brand.gold, foreground: Palette.deckInk))
            .accessibilityIdentifier("groups.keepBest")

            if !isAllowed(group) {
                Text("groups.freeLimit")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
            }

            Button("groups.skip") { session.skipGroup() }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.78))
                .frame(minHeight: 44)
                .accessibilityIdentifier("groups.skip")
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
        .padding(.bottom, 12)
        .background {
            // Solid under the controls, with a short fade so the grid can scroll behind it.
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, Palette.deckInk.opacity(0.96)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 28)
                Palette.deckInk.opacity(0.96)
            }
            .ignoresSafeArea()
        }
    }

    private var doneState: some View {
        VStack(spacing: 14) {
            Image(systemName: groups.isEmpty ? "photo.on.rectangle.angled" : "checkmark.circle.fill")
                .font(.system(size: 46, weight: .semibold))
                .foregroundStyle(groups.isEmpty ? Palette.secondaryText : Palette.teal)
            Text(groups.isEmpty ? "groups.empty" : "groups.done.title")
                .font(.title2.bold())
            Text(groups.isEmpty ? "groups.emptyBody" : "groups.done.body")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.72))
                .multilineTextAlignment(.center)
            Button("common.back") { router.pop() }
                .buttonStyle(.brand)
                .padding(.horizontal, 32)
        }
        .foregroundStyle(.white)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Brand.deck)
    }

    // MARK: Copy

    private func whyCard(_ group: SimilarGroup) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(Palette.gold)
                    .accessibilityHidden(true)
                Text("groups.why.title")
                    .font(.footnote.weight(.bold))
                Spacer(minLength: 8)
                Text("groups.why.reason")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.55))
            }
            Text("groups.why.body \(group.rejects.count)")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(.white)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.06), in: .rect(cornerRadius: Metrics.cardRadius))
        .overlay(RoundedRectangle(cornerRadius: Metrics.cardRadius).strokeBorder(.white.opacity(0.12), lineWidth: 1))
    }

    // MARK: Actions

    private func groupKey(_ group: SimilarGroup) -> String { "similar#\(group.id)" }

    private func isAllowed(_ group: SimilarGroup) -> Bool {
        usage.canOpen(groupKey: groupKey(group), isPro: isPro)
    }

    private func keepBest(_ group: SimilarGroup) {
        guard isAllowed(group) else {
            router.present(sheet: .paywall)
            return
        }
        if !isPro { usage.markOpened(groupKey: groupKey(group)) }
        session.keepBest(in: group)
    }
}

/// One shot of a similar set: gold border, star and "Best" tag for the keeper, a Delete chip for the rest.
private struct SimilarCard: View {
    let asset: CleanupAsset
    let isBest: Bool

    var body: some View {
        VStack(spacing: 6) {
            PhotoView(id: asset.id, targetSize: CGSize(width: 600, height: 800))
                .aspectRatio(0.78, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(isBest ? Palette.gold : Color.white.opacity(0.12), lineWidth: isBest ? 2 : 1)
                }
                .overlay(alignment: .bottomLeading) { ageTag }
                .overlay(alignment: .topTrailing) {
                    if isBest {
                        Image(systemName: "star.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Palette.deckInk)
                            .frame(width: 26, height: 26)
                            .background(Brand.gold, in: .circle)
                            .padding(6)
                            .accessibilityHidden(true)
                    }
                }
            Text(isBest ? "groups.best" : "groups.delete")
                .font(.caption2.weight(.bold))
                .foregroundStyle(isBest ? Palette.deckInk : Palette.deckDelete)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .background(isBest ? AnyShapeStyle(Brand.gold) : AnyShapeStyle(Color.white.opacity(0.10)), in: .capsule)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isBest ? "groups.best" : "groups.delete")
    }

    @ViewBuilder
    private var ageTag: some View {
        if let days = asset.ageDays {
            Text("deck.ageDays \(days)")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Palette.deckInk)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.white.opacity(0.86), in: .capsule)
                .padding(6)
                .accessibilityHidden(true)
        }
    }
}
