import SwiftUI

/// Board frame 09: ring around the mark, then one scan row per deck.
struct ScanningCard: View {
    @Environment(LibraryModel.self) private var library

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(Palette.fill, lineWidth: 12)
                Circle()
                    .trim(from: 0, to: max(0.02, library.scanFraction))
                    .stroke(
                        AngularGradient(
                            colors: [Color(hex: 0x14B8C6), Color(hex: 0x2F6BFF), Color(hex: 0x7B3FE4)],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.smooth, value: library.scanFraction)
                VStack(spacing: 2) {
                    Text("\(Int(library.scanFraction * 100))%")
                        .font(.display(34))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("scan.analyzing")
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .frame(width: 148, height: 148)
            .padding(.top, 6)

            VStack(spacing: 6) {
                Text("scan.title")
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                Text("scan.subtitle")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 0) {
                ForEach(Array(DeckKind.allCases.enumerated()), id: \.element) { index, kind in
                    if index > 0 { Divider().overlay(Palette.line) }
                    ScanDeckRow(kind: kind)
                }
            }
            .background(Palette.card, in: .rect(cornerRadius: Metrics.cardRadius))

            Text("scan.footer")
                .font(.caption)
                .foregroundStyle(Palette.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}

/// One row of the scanning card: name, live subtitle, and a Done / percent / Queued badge.
private struct ScanDeckRow: View {
    let kind: DeckKind

    @Environment(LibraryModel.self) private var library
    @Environment(CleanupSession.self) private var session

    private var progress: Double { library.progress[kind] ?? 0 }
    private var done: Bool { progress >= 1 }
    private var assets: [CleanupAsset] { session.assets(kind) }

    var body: some View {
        HStack(spacing: 12) {
            DeckTile(kind: kind, size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(kind.titleKey).font(.subheadline.weight(.semibold))
                subtitle
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .monospacedDigit()
            }
            Spacer(minLength: 8)
            badge
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    private var subtitle: Text {
        if done {
            return Text("scan.found \(assets.count) \(assets.totalBytes.byteString)")
        }
        if progress > 0 {
            return Text("scan.scanning \(Int(progress * 100))")
        }
        return Text("scan.queued")
    }

    @ViewBuilder
    private var badge: some View {
        if done {
            Label("scan.done", systemImage: "checkmark")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.teal)
                .labelStyle(.titleAndIcon)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Palette.teal.opacity(0.12), in: .capsule)
        } else if progress > 0 {
            Text("\(Int(progress * 100))%")
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(Palette.blue)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Palette.accentSoft, in: .capsule)
        } else {
            Text("scan.queued")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.secondaryText)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Palette.fill, in: .capsule)
        }
    }
}
