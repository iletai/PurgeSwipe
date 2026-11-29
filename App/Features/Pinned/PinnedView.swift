import SwiftUI

/// The vault: every pinned shot that still exists in the library. Pinned ids are skipped by every scan,
/// so this grid is the one place they appear. Tap a shot to unpin it.
struct PinnedView: View {
    @Environment(PinStore.self) private var pins
    @Environment(CleanupSession.self) private var session

    @State private var pendingUnpin: CleanupAsset?

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 10)]

    /// Deck order, pinned only, each id once.
    private var pinnedAssets: [CleanupAsset] {
        var seen = Set<String>()
        return DeckKind.allCases
            .flatMap { session.assets($0) }
            .filter { pins.isPinned($0.id) && seen.insert($0.id).inserted }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if pinnedAssets.isEmpty {
                    emptyState
                } else {
                    Text("pinned.count \(pinnedAssets.count)")
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(pinnedAssets) { asset in
                            Button { pendingUnpin = asset } label: {
                                cell(asset)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("pinned.\(asset.id)")
                            .accessibilityLabel(Text("pinned.unpinHint"))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(Palette.background)
        .navigationTitle("pinned.title")
        .navigationBarTitleDisplayMode(.large)
        .accessibilityIdentifier("pinned.root")
        .confirmationDialog(
            "pinned.unpin.title",
            isPresented: Binding(get: { pendingUnpin != nil }, set: { if !$0 { pendingUnpin = nil } }),
            titleVisibility: .visible,
            presenting: pendingUnpin
        ) { asset in
            Button("pinned.unpin") {
                pins.toggle(asset.id)
                pendingUnpin = nil
            }
            .accessibilityIdentifier("pinned.unpin.confirm")
            Button("common.cancel", role: .cancel) { pendingUnpin = nil }
        } message: { _ in
            Text("pinned.unpin.body")
        }
    }

    private func cell(_ asset: CleanupAsset) -> some View {
        PhotoView(id: asset.id, targetSize: CGSize(width: 360, height: 360))
            .aspectRatio(1, contentMode: .fill)
            .clipShape(.rect(cornerRadius: Metrics.tileRadius))
            .overlay(alignment: .bottomLeading) {
                HStack(spacing: 4) {
                    Image(systemName: "pin.fill")
                        .font(.caption2.weight(.bold))
                    if let days = asset.ageDays {
                        Text("deck.ageDays \(days)")
                    }
                }
                .font(.caption2.weight(.bold))
                .foregroundStyle(Palette.deckInk)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Brand.gold, in: .capsule)
                .padding(6)
            }
            .overlay(alignment: .bottomTrailing) {
                Text(asset.byteCount.byteString)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(.black.opacity(0.45), in: .capsule)
                    .padding(6)
            }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("pinned.empty.title", systemImage: "pin")
        } description: {
            Text("pinned.empty.body")
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 48)
    }
}

#Preview {
    NavigationStack {
        PinnedView()
            .environment(PinStore())
            .environment(CleanupSession())
    }
}
