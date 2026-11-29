import AVFoundation
import AVKit
import SwiftUI

/// Video deck card: the poster frame with a play affordance. Playback opens in a sheet with native controls,
/// so scrubbing and audio come from AVKit instead of a hand-rolled bar.
struct VideoCard: View {
    let asset: CleanupAsset

    @State private var player: AVPlayer?
    @State private var isPresented = false
    @State private var isLoading = false

    var body: some View {
        PhotoView(id: asset.id, targetSize: CGSize(width: 1080, height: 1920))
            .overlay { playButton }
            .overlay(alignment: .bottomTrailing) { durationBadge }
            .sheet(isPresented: $isPresented) {
                playerSheet
            }
    }

    private var playButton: some View {
        Button(action: open) {
            ZStack {
                Circle()
                    .fill(.black.opacity(0.42))
                    .frame(width: 72, height: 72)
                    .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1))
                if isLoading {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "play.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(.white)
                        .offset(x: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("deck.playVideo")
        .accessibilityIdentifier("deck.playVideo")
    }

    private var durationBadge: some View {
        Text(durationText)
            .font(.caption.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.black.opacity(0.55), in: .capsule)
            .padding(.trailing, 14)
            .padding(.bottom, 52)
            .accessibilityHidden(true)
    }

    private var playerSheet: some View {
        VideoPlayer(player: player)
            .ignoresSafeArea()
            .presentationDragIndicator(.visible)
            .onDisappear { player?.pause() }
    }

    private var durationText: String {
        let total = Int(asset.duration.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private func open() {
        guard !isLoading else { return }
        if let player {
            isPresented = true
            player.seek(to: .zero)
            player.play()
            return
        }
        isLoading = true
        Task {
            defer { isLoading = false }
            guard let loaded = await PhotoLibrary.videoAsset(id: asset.id) else { return }
            let player = AVPlayer(playerItem: AVPlayerItem(asset: loaded.asset))
            self.player = player
            isPresented = true
            player.play()
        }
    }
}
