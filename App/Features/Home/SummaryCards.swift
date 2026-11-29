import SwiftUI

/// Board frame 14: last cleanup summary.
struct LastCleanupCard: View {
    let last: UsageStore.LastCleanup

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(Palette.success)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("home.lastCleanup").font(.subheadline.weight(.semibold))
                    if let date = last.date {
                        Text(date, format: .dateTime.day().month(.abbreviated))
                            .font(.subheadline)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
                Text("home.lastCleanupBody \(String(localized: "noun.photos \(last.count)")) \(last.bytes.byteString)")
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: .rect(cornerRadius: Metrics.cardRadius))
    }
}

/// Board frame 14: seven weeks of cleanups, oldest on the left.
struct StreakCard: View {
    let weeksClear: Int
    let recentWeeks: [Bool]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.gold)
                    .accessibilityHidden(true)
                Text("home.streak.title \(weeksClear)")
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 8)
                Text("home.streak.window")
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
            HStack(spacing: 0) {
                ForEach(Array(recentWeeks.enumerated()), id: \.offset) { index, done in
                    VStack(spacing: 5) {
                        Circle()
                            .fill(done ? Palette.gold : Palette.fill)
                            .frame(width: 12, height: 12)
                        Text("home.streak.week \(index + 1)")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Palette.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(done ? "home.streak.done" : "home.streak.none")
                }
            }
            .accessibilityIdentifier("home.streak.weeks")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: .rect(cornerRadius: Metrics.cardRadius))
    }
}
