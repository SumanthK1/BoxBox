import SwiftUI

struct RadioHighlightsView: View {
    let clips: [RadioClip]
    @ObservedObject var audioPlayerManager: AudioPlayerManager

    var body: some View {
        VStack(spacing: BoxBoxTheme.Spacing.section) {
            BoxBoxCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Team Radio")
                                .font(BoxBoxTheme.Typography.sectionTitle)
                                .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                            Text("Listen to the latest clips without leaving the Live tab.")
                                .font(BoxBoxTheme.Typography.subheadline)
                                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                        }

                        Spacer()

                        Text("\(clips.count) clips")
                            .font(BoxBoxTheme.Typography.captionStrong)
                            .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(BoxBoxTheme.Colors.secondaryAccent.opacity(0.14), in: Capsule())
                    }

                    if let activeClipTitle = audioPlayerManager.activeClipTitle {
                        HStack {
                            Label(
                                audioPlayerManager.isPlaying ? "Now Playing" : "Paused",
                                systemImage: audioPlayerManager.isPlaying ? "waveform" : "pause.circle"
                            )
                            .font(BoxBoxTheme.Typography.captionStrong)
                            .foregroundStyle(audioPlayerManager.isPlaying ? BoxBoxTheme.Colors.success : BoxBoxTheme.Colors.textSecondary)

                            Text(activeClipTitle)
                                .font(BoxBoxTheme.Typography.caption)
                                .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                                .lineLimit(1)

                            Spacer()

                            Button("Stop") {
                                audioPlayerManager.stop()
                            }
                            .font(BoxBoxTheme.Typography.captionStrong)
                            .buttonStyle(.plain)
                            .foregroundStyle(BoxBoxTheme.Colors.accent)
                        }
                    }
                }
            }

            ForEach(clips) { clip in
                let isActive = audioPlayerManager.activeClipID == clip.id && audioPlayerManager.isPlaying
                let isSelected = audioPlayerManager.activeClipID == clip.id

                BoxBoxCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(clipMetaText(for: clip))
                                    .font(BoxBoxTheme.Typography.captionStrong)
                                    .foregroundStyle(BoxBoxTheme.Colors.secondaryAccent)
                                Text(clip.title)
                                    .font(BoxBoxTheme.Typography.cardTitle)
                                    .foregroundStyle(BoxBoxTheme.Colors.textPrimary)
                                Text(clip.timestampText)
                                    .font(BoxBoxTheme.Typography.caption)
                                    .foregroundStyle(BoxBoxTheme.Colors.textSecondary)
                            }
                            Spacer()
                            Button {
                                audioPlayerManager.togglePlayback(for: clip)
                            } label: {
                                Image(systemName: clip.hasPlayableAudio ? (isActive ? "pause.fill" : "play.fill") : "waveform.slash")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .frame(width: 46, height: 46)
                                    .background(buttonColor(isActive: isActive, isEnabled: clip.hasPlayableAudio), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(!clip.hasPlayableAudio)
                        }

                        waveformPlaceholder(isActive: isActive)

                        Text(clip.transcript)
                            .font(BoxBoxTheme.Typography.subheadline)
                            .foregroundStyle(BoxBoxTheme.Colors.textSecondary)

                        if !clip.hasPlayableAudio {
                            Text("Audio unavailable from the data provider for this clip.")
                                .font(BoxBoxTheme.Typography.caption)
                                .foregroundStyle(BoxBoxTheme.Colors.warning)
                        }
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: BoxBoxTheme.Radius.card, style: .continuous)
                        .stroke(
                            isSelected ? BoxBoxTheme.Colors.accent.opacity(0.45) : .clear,
                            lineWidth: 1.5
                        )
                )
            }
        }
    }

    private func waveformPlaceholder(isActive: Bool) -> some View {
        HStack(alignment: .center, spacing: 5) {
            ForEach(0..<16, id: \.self) { index in
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill((isActive ? BoxBoxTheme.Colors.accent : BoxBoxTheme.Colors.secondaryAccent).opacity(index.isMultiple(of: 2) ? 0.95 : 0.45))
                    .frame(width: 8, height: CGFloat((index % 5) + 2) * 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
    }

    private func clipMetaText(for clip: RadioClip) -> String {
        if let lapLabel = clip.lapLabel {
            return "\(clip.driverCode) • \(lapLabel)"
        }

        return clip.driverCode
    }

    private func buttonColor(isActive: Bool, isEnabled: Bool) -> Color {
        guard isEnabled else { return BoxBoxTheme.Colors.textSecondary }
        return isActive ? BoxBoxTheme.Colors.secondaryAccent : BoxBoxTheme.Colors.accent
    }
}
