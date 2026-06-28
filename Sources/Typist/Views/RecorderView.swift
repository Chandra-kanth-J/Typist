import SwiftUI

struct RecorderView: View {
    @ObservedObject var controller: TypistController
    @State private var now = Date()
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 2) {
            Button {
                if case .listening = controller.state {
                    controller.stopRecording()
                } else {
                    NSApp.keyWindow?.close()
                }
            } label: {
                Image(systemName: leadingIconName)
                    .font(.system(size: 7, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 13, height: 13)
                    .background(Circle().fill(leadingIconBackground))
            }
            .buttonStyle(.plain)

            if case .listening = controller.state {
                EqualizerBars(level: controller.audioLevel)
                    .frame(width: 22, height: 9)
                    .accessibilityLabel("Listening \(listeningDuration)")
            } else {
                Text(title)
                    .font(.system(size: 6, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .allowsTightening(true)
                    .frame(width: 34, height: 12, alignment: .center)
                    .clipped()
            }

            if case .listening = controller.state {
                Button {
                    controller.stopRecording()
                } label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 14, height: 14)
                        .background(Circle().fill(.white))
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 1)
        .frame(width: 54, height: 16)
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
    private let weights: [CGFloat] = [0.42, 0.75, 0.55, 1.0, 0.64, 0.88]

    var body: some View {
        HStack(spacing: 1.2) {
            ForEach(weights.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(.white)
                    .frame(width: 1.5, height: height(for: index))
                    .opacity(index.isMultiple(of: 2) ? 0.95 : 0.78)
                    .animation(
                        .easeOut(duration: 0.08),
                        value: level
                    )
            }
        }
    }

    private func height(for index: Int) -> CGFloat {
        let base: CGFloat = 2
        let reactive = CGFloat(level) * 7 * weights[index]
        return base + reactive
    }
}
