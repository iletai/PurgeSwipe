import SwiftUI

/// Store captures only: `-demoLibrary <folder on the Mac>` fills the app with the drawn sample pictures of
/// `scripts/demo/library` instead of the photo library. Compiled out of every build except Debug on the simulator.
@MainActor
enum DemoLibrary {
    #if DEBUG && targetEnvironment(simulator)
        private struct Item: Decodable {
            let file: String
            let deck: String
            let kb: Int64
            let days: Int
            var group: Int?
            var best: Bool?
            var seconds: Double?

            var asset: CleanupAsset {
                CleanupAsset(
                    id: DemoLibrary.prefix + file, byteCount: kb * 1000, isVideo: deck == DeckKind.videos.rawValue,
                    duration: seconds ?? 0, group: group ?? 0,
                    creationDate: Date.now.addingTimeInterval(-86400 * Double(days))
                )
            }
        }

        private nonisolated static let prefix = "demo/"
        private static let folder = UserDefaults.standard.string(forKey: "demoLibrary").map { URL(fileURLWithPath: $0) }
        private static let items: [Item] = {
            guard let folder, let data = try? Data(contentsOf: folder.appending(path: "manifest.json")) else { return [] }
            return (try? JSONDecoder().decode([Item].self, from: data)) ?? []
        }()

        static var isOn: Bool { !items.isEmpty }
        static var count: Int { items.count }
        /// `-demoScreen home|deck|videos|groups|review|paywall`
        static let screen = UserDefaults.standard.string(forKey: "demoScreen") ?? ""
        /// The deck picture shows a card on its way out.
        static var drag: CGFloat { isOn && screen == "deck" ? -118 : 0 }

        static func assets(_ kind: DeckKind) -> [CleanupAsset] {
            items.filter { $0.deck == kind.rawValue && !($0.best ?? false) }.map(\.asset)
        }

        static var groups: [SimilarGroup] {
            Dictionary(grouping: items.filter { $0.deck == DeckKind.similar.rawValue }) { $0.group ?? 0 }
                .sorted { $0.key < $1.key }
                .map { key, set in
                    let best = set.first { $0.best ?? false } ?? set[0]
                    return SimilarGroup(id: key, assets: set.map(\.asset), bestID: best.asset.id)
                }
        }

        static func image(_ id: String) -> UIImage? {
            guard let folder, id.hasPrefix(prefix) else { return nil }
            return UIImage(contentsOfFile: folder.appending(path: String(id.dropFirst(prefix.count))).path)
        }

        /// Five weeks of cleanups, so the inbox shows a streak.
        static func usage() -> UsageStore {
            guard isOn, let defaults = UserDefaults(suiteName: "demo") else { return UsageStore() }
            defaults.removePersistentDomain(forName: "demo")
            let store = UsageStore(defaults: defaults)
            for week in (1 ... 5).reversed() {
                store.recordDeletion(
                    count: 41 + week, bytes: 486_000_000, isPro: true,
                    date: .now.addingTimeInterval(-86400 * 7 * Double(week))
                )
            }
            return store
        }

        static func open(session: CleanupSession, router: AppRouter) {
            guard isOn else { return }
            switch screen {
            case "deck":
                session.decide(.delete, in: .screenshots)
                session.decide(.keep, in: .screenshots)
                session.decide(.delete, in: .screenshots)
                router.push(.deck(.screenshots))
            case "videos":
                router.push(.deck(.videos))
            case "groups":
                router.push(.similarGroups)
            case "review":
                for index in 0 ..< 9 {
                    session.decide(index == 3 ? .keep : .delete, in: .screenshots)
                }
                for _ in 0 ..< 4 {
                    session.decide(.delete, in: .similar)
                }
                router.push(.review)
            case "paywall":
                router.present(sheet: .paywall)
            default:
                break
            }
        }
    #else
        static var isOn: Bool { false }
        static var count: Int { 0 }
        static var drag: CGFloat { 0 }
        static var groups: [SimilarGroup] { [] }
        static func assets(_: DeckKind) -> [CleanupAsset] { [] }
        static func image(_: String) -> UIImage? { nil }
        static func usage() -> UsageStore { UsageStore() }
        static func open(session _: CleanupSession, router _: AppRouter) {}
    #endif
}
