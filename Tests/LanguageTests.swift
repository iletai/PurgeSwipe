import CoreGraphics
import Foundation
import Testing
@testable import PurgeSwipe

@MainActor
struct LanguageTests {
    @Test func thePhonesFirstKnownLanguageWins() {
        #expect(AppLanguage.best(for: ["pt-PT", "en-US"]) == .pt)
        #expect(AppLanguage.best(for: ["ko-KR", "ja-JP", "en-US"]) == .ja)
        #expect(AppLanguage.best(for: ["ko-KR"]) == .en)
    }

    @Test func aChoiceAppliesAtOnceAndCanBeTakenBack() {
        defer { AppLanguage.choose(.system) }
        for (language, photos) in [(AppLanguage.ja, "写真"), (.de, "Fotos"), (.pt, "fotos"), (.vi, "ảnh")] {
            AppLanguage.choose(language)
            #expect(AppLanguage.chosen == language)
            #expect(AppLanguage.inUse == language)
            #expect(AppLanguage.text("noun.photos \(12)").contains(photos), "\(language)")
        }
        AppLanguage.choose(.de)
        #expect(AppLanguage.text("noun.photos \(1)").contains("Foto"))
        #expect(!AppLanguage.text("noun.photos \(1)").contains("Fotos"))
        AppLanguage.choose(.system)
        #expect(AppLanguage.chosen == .system)
    }

    @Test func dropdownStaysOnThePage() {
        let page = CGSize(width: 390, height: 760)
        let under = DropdownPlace(anchor: CGRect(x: 280, y: 200, width: 90, height: 44), page: page, ideal: CGSize(width: 270, height: 420))
        #expect(under.opensDown && under.frame.minY == 252 && under.frame.maxX == 370)
        let over = DropdownPlace(anchor: CGRect(x: 280, y: 600, width: 90, height: 44), page: page, ideal: CGSize(width: 270, height: 420))
        #expect(!over.opensDown && over.frame.maxY == 592 && over.frame.minY >= DropdownPlace.margin)
        let large = DropdownPlace(anchor: CGRect(x: 20, y: 300, width: 90, height: 44), page: page, ideal: CGSize(width: 600, height: 2000))
        #expect(large.frame.minX == DropdownPlace.margin && large.frame.maxY <= page.height - DropdownPlace.margin)
    }
}
