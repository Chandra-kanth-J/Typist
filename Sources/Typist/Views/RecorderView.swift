import SwiftUI

struct RecorderView: View {
    @ObservedObject var controller: TypistController
    @State private var now = Date()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 8) {
            if case .listening = controller.state {
                // Listening Mode (Symmetric waveform centered between Cancel & Checkmark buttons)
                Button {
                    controller.stopRecording()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(.white.opacity(0.18)))
                        .contentShape(Circle())
                }
                .buttonStyle(PointerPlainButtonStyle())

                Spacer()

                EqualizerBars(level: controller.audioLevel)
                    .accessibilityLabel("Listening \(listeningDuration)")

                Spacer()

                Button {
                    controller.stopRecording()
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(.white))
                        .contentShape(Circle())
                }
                .buttonStyle(PointerPlainButtonStyle())
                .keyboardShortcut(.defaultAction)
            } else {
                // Standard Mode (Idle / Transcribing / Error)
                Button {
                    if case .error = controller.state {
                        WindowCoordinator.shared.openAccessibilitySettings()
                    } else {
                        NSApp.keyWindow?.close()
                    }
                } label: {
                    Image(systemName: leadingIconName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(leadingIconBackground))
                        .contentShape(Circle())
                }
                .buttonStyle(PointerPlainButtonStyle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .allowsTightening(true)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(controller.statusMessage)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(width: 130, alignment: .leading)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .frame(width: 182, height: 38, alignment: .leading)
        .background(
            Capsule()
                .fill(Color.black)
                .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1))
        )
        .onReceive(timer) { value in now = value }
    }

    private var title: String {
        switch controller.state {
        case .idle:
            "Ready"
        case .listening:
            "Listening..."
        case .transcribing:
            "Transcribing..."
        case .error:
            "Needs attention"
        }
    }

    private var leadingIconName: String {
        switch controller.state {
        case .listening: "xmark"
        case .transcribing: "waveform"
        case .error: "exclamationmark"
        case .idle: "mic"
        }
    }

    private var leadingIconBackground: Color {
        switch controller.state {
        case .error: .red
        default: .white.opacity(0.18)
        }
    }

    private var listeningDuration: String {
        guard case .listening(let startedAt) = controller.state else { return "" }
        let seconds = max(0, Int(now.timeIntervalSince(startedAt)))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

private struct EqualizerBars: View {
    let level: Double
    private let weights: [CGFloat] = [
        0.15, 0.25, 0.4, 0.6, 0.75, 0.88, 0.95, 1.0, 0.95, 0.88, 0.75, 0.6, 0.4, 0.25, 0.15
    ]

    var body: some View {
        HStack(spacing: 2.2) {
            ForEach(weights.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(.white)
                    .frame(width: 2.2, height: height(for: index))
                    .opacity(index.isMultiple(of: 2) ? 0.98 : 0.80)
                    .animation(
                        .easeOut(duration: 0.08),
                        value: level
                    )
            }
        }
    }

    private func height(for index: Int) -> CGFloat {
        let base: CGFloat = 3
        let reactive = CGFloat(level) * 16 * weights[index]
        return base + reactive
    }
}
