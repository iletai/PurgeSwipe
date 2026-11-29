import SwiftUI

/// One deck as an inbox row: gradient tile, count and size, share-of-inbox bar.
struct InboxDeckRow: View {
    let kind: DeckKind
    let largestDeckBytes: Int64
    let action: () -> Void

    @Environment(LibraryModel.self) private var library
    @Environment(CleanupSession.self) private var session
    @Environment(\.isPro) private var isPro

    private var progress: Double { library.progress[kind] ?? 0 }
    private var ready: Bool { library.isReady(kind) }
    private var assets: [CleanupAsset] { session.assets(kind) }

    private var fraction: Double {
        ready ? Double(assets.totalBytes) / Double(largestDeckBytes) : progress
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                DeckTile(kind: kind)
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(kind.titleKey).font(.headline)
                        Spacer(minLength: 8)
                        if ready {
                            Text(assets.totalBytes.byteString)
                                .font(.subheadline)
                                .foregroundStyle(Palette.secondaryText)
                                .monospacedDigit()
                        } else if kind == .videos, !isPro {
                            Label("home.pro", systemImage: "lock.fill")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Palette.gold)
                        }
                    }
                    HStack {
                        subtitle
                        Spacer(minLength: 0)
                    }
                    BrandProgressBar(fraction: fraction)
                        .padding(.top, 2)
                }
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
        .disabled(!ready)
        .opacity(ready ? 1 : 0.75)
        .accessibilityIdentifier("home.deck.\(kind.rawValue)")
    }

    @ViewBuilder
    private var subtitle: some View {
        Group {
            if !library.access.canRead {
                Text("home.needAccess")
            } else if !ready {
                Text("home.analyzing \(Int(progress * 100))")
            } else {
                Text(verbatim: assets.countLabel)
            }
        }
        .font(.footnote)
        .foregroundStyle(Palette.secondaryText)
    }
}
