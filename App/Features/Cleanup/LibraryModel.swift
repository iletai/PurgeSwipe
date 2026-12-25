import Observation
import Photos

/// Photo access, library headline numbers and analysis progress for Home.
@MainActor
@Observable
final class LibraryModel {
    enum Access {
        case notDetermined, denied, limited, granted

        init(_ status: PHAuthorizationStatus) {
            switch status {
            case .authorized: self = .granted
            case .limited: self = .limited
            case .notDetermined: self = .notDetermined
            default: self = .denied
            }
        }

        var canRead: Bool { self == .granted || self == .limited }
    }

    private(set) var access = Access(PhotoLibrary.authorizationStatus)
    private(set) var isLoading = true
    private(set) var itemCount = 0
    private(set) var totalBytes: Int64?
    /// 0...1 per deck; 1 means the deck is ready to open.
    private(set) var progress: [DeckKind: Double] = [:]
    /// `.failed` when the scan finished without a single deck; the inbox offers a retry instead.
    private(set) var scanState = ScanState.idle

    enum ScanState: Equatable {
        case idle, scanning, done, failed
    }

    @ObservationIgnored private let service = AnalysisService()
    @ObservationIgnored private var tasks: [Task<Void, Never>] = []
    @ObservationIgnored private var scanned: (access: Access, count: Int)?

    var isEmptyLibrary: Bool { access.canRead && !isLoading && itemCount == 0 }

    var scanFailed: Bool { scanState == .failed }

    func isReady(_ kind: DeckKind) -> Bool { access.canRead && (progress[kind] ?? 0) >= 1 }

    /// Mean of the four deck fractions, for the scanning ring.
    var scanFraction: Double {
        let total = DeckKind.allCases.reduce(0.0) { $0 + min(progress[$1] ?? 0, 1) }
        return total / Double(DeckKind.allCases.count)
    }

    /// Re-reads authorization and restarts the scan when access or the item count changed.
    func refresh(session: CleanupSession) {
        if DemoLibrary.isOn {
            showDemo(session: session)
            return
        }
        access = Access(PhotoLibrary.authorizationStatus)
        guard access.canRead else {
            cancel()
            session.clearDecks()
            itemCount = 0
            totalBytes = nil
            progress = [:]
            scanState = .idle
            isLoading = false
            return
        }
        let count = PHAsset.fetchAssets(with: nil).count
        defer { isLoading = false }
        if let scanned, scanned.access == access, scanned.count == count, scanState != .failed { return }
        scanned = (access, count)
        itemCount = count
        cancel()
        progress = [:]
        totalBytes = nil
        guard count > 0 else {
            scanState = .done
            return
        }
        scanState = .scanning
        let service = service
        tasks = [
            Task { totalBytes = await PhotoLibrary.totalBytes() },
            Task {
                await service.run { [weak self] event in
                    switch event {
                    case let .progress(kind, fraction): self?.progress[kind] = fraction
                    case let .deck(kind, assets):
                        session.setDeck(kind, assets)
                        self?.progress[kind] = 1
                    case let .similarGroups(groups):
                        session.setSimilarGroups(groups)
                    }
                }
                guard !Task.isCancelled else { return }
                // A scan that finished without a single deck means PhotoKit returned nothing usable.
                scanState = progress.values.contains { $0 >= 1 } ? .done : .failed
            }
        ]
    }

    private func showDemo(session: CleanupSession) {
        guard scanState != .done else { return }
        access = .granted
        itemCount = DemoLibrary.count
        for kind in DeckKind.allCases {
            session.setDeck(kind, DemoLibrary.assets(kind))
            progress[kind] = 1
        }
        session.setSimilarGroups(DemoLibrary.groups)
        scanState = .done
        isLoading = false
    }

    /// Failure recovery: drop the cache and run the scan again.
    func retry(session: CleanupSession) {
        scanned = nil
        scanState = .idle
        refresh(session: session)
    }

    func requestAccess(session: CleanupSession) async {
        _ = await PhotoLibrary.requestAccess()
        refresh(session: session)
    }

    private func cancel() {
        tasks.forEach { $0.cancel() }
        tasks = []
    }
}
