import SwiftUI
import UIKit

// Dropdowns as a hand of cards: the lines are dealt out one after the other, the chosen one carries the brand gradient.

@MainActor
enum DropdownLook {
    static let width: CGFloat = 270
    static let inset = EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8)
    static let unfold = Animation.spring(duration: 0.38, bounce: 0.18)
    static var scrim: Color { Palette.deckInk.opacity(0.38) }
    static var close: String { AppLanguage.text("common.close") }
    static func tick() { UISelectionFeedbackGenerator().selectionChanged() }
}

/// What the closed dropdown shows in a row.
struct DropdownPill: View {
    let text: String
    let isOpen: Bool

    var body: some View {
        HStack(spacing: 7) {
            Text(text).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
            Image(systemName: "chevron.down").font(.caption2.weight(.heavy)).rotationEffect(.degrees(isOpen ? 180 : 0))
        }
        .foregroundStyle(Palette.blue)
        .padding(.horizontal, 13).padding(.vertical, 8)
        .background(Palette.accentSoft, in: .capsule)
        .overlay { Capsule().strokeBorder(Brand.hero, lineWidth: isOpen ? 2 : 0) }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        // One word never breaks in two; the open panel shows it at full size.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

struct DropdownFrame: ViewModifier {
    let isIn: Bool
    let opensDown: Bool
    let pointer: CGFloat
    let isStill: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.heroRadius, style: .continuous)
        content
            .background(Palette.card, in: shape)
            .clipShape(shape)
            .overlay { shape.strokeBorder(Palette.line, lineWidth: 1).allowsHitTesting(false) }
            .background {
                // Two more cards under the hand.
                shape.fill(Color(hex: 0x7B3FE4)).rotationEffect(.degrees(isIn && !isStill ? 2.4 : 0)).padding(.horizontal, 5)
                shape.fill(Color(hex: 0x14B8C6)).rotationEffect(.degrees(isIn && !isStill ? -1.8 : 0)).padding(.horizontal, 3)
            }
            .shadow(color: Palette.deckInk.opacity(0.3), radius: 22, y: 12)
            .scaleEffect(isIn || isStill ? 1 : 0.86, anchor: UnitPoint(x: 0.9, y: opensDown ? 0 : 1))
            .opacity(isIn ? 1 : 0)
    }
}

struct DropdownLine: View {
    let item: DropdownItem
    let index: Int
    let isOn: Bool
    let isLast: Bool
    let isIn: Bool
    let isStill: Bool

    var body: some View {
        HStack(spacing: 12) {
            ShotTile(item: item, index: index, isOn: isOn)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title).font(.callout.weight(isOn ? .bold : .medium)).foregroundStyle(ink)
                if let detail = item.detail { Text(detail).font(.footnote).foregroundStyle(isOn ? .white : Palette.secondaryText) }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 4)
            if isOn { Image(systemName: "checkmark.circle.fill").font(.title3).foregroundStyle(.white, .white.opacity(0.28)) }
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background { if isOn { RoundedRectangle(cornerRadius: 17, style: .continuous).fill(Brand.button) } }
        .offset(y: isIn || isStill ? 0 : CGFloat(-14 * (index + 1)))
        .opacity(isIn || isStill ? 1 : 0)
        .animation(isStill ? nil : .spring(duration: 0.36, bounce: 0.2).delay(Double(index) * 0.022), value: isIn)
    }

    private var ink: Color {
        if isOn { return .white }
        return item.isDestructive ? Palette.destructive : .primary
    }
}

/// A small shot lying on another one, with the language's letter as its picture.
private struct ShotTile: View {
    let item: DropdownItem
    let index: Int
    let isOn: Bool

    var body: some View {
        let kinds = DeckKind.allCases
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        ZStack {
            shape.fill(isOn ? .white.opacity(0.35) : Palette.line).rotationEffect(.degrees(-11))
            shape.fill(isOn ? AnyShapeStyle(.white) : AnyShapeStyle(Brand.tile(kinds[index % kinds.count])))
            Group {
                if let badge = item.badge { Text(verbatim: badge).font(.system(size: 15, weight: .heavy, design: .rounded)) } else if let symbol = item.symbol { Image(systemName: symbol).font(.system(size: 14, weight: .bold)) }
            }
            .foregroundStyle(isOn ? Color(hex: 0x2A5FE8) : (kinds[index % kinds.count] == .blurry ? Palette.deckInk : .white))
        }
        .frame(width: 32, height: 32)
        .padding(2)
        .accessibilityHidden(true)
    }
}

struct DropdownLineStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background { if configuration.isPressed { RoundedRectangle(cornerRadius: 17, style: .continuous).fill(Palette.fill) } }
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
