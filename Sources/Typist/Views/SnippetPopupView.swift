import SwiftUI

struct SnippetPopupView: View {
    @ObservedObject var controller: TypistController
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @State private var progress: CGFloat = 1

    var body: some View {
        VStack(spacing: 3) {
            HStack(spacing: 5) {
                Text(previewText)
                    .font(.system(size: 6, weight: .medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .minimumScaleFactor(0.8)
                    .allowsTightening(true)
                    .frame(width: 72, height: 12, alignment: .center)
                    .clipped()

                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 1, height: 14)

                Button {
                    controller.copy(draft)
                } label: {
                    Text("Copy")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Color.black.opacity(0.82))
                        .frame(width: 34, height: 16)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.96), Color.white.opacity(0.82)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                }
                .buttonStyle(.plain)

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.58))
                        .frame(width: 10, height: 16)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 8)
            .frame(width: 148, height: 24)
            .background(
                Capsule()
                    .fill(Color(red: 0.10, green: 0.11, blue: 0.15).opacity(0.84))
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 0.7))
                    .shadow(color: .black.opacity(0.28), radius: 8, y: 4)
            )

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 56, height: 3)
                    .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 0.5))
                Capsule()
                    .fill(Color.white.opacity(0.54))
                    .frame(width: 56 * progress, height: 2)
                    .padding(.leading, 1)
            }
        }
        .frame(width: 150, height: 34)
        .onAppear {
            draft = controller.lastSnippet?.text ?? ""
            withAnimation(.linear(duration: 2.25)) {
                progress = 0
            }
        }
    }

    private var previewText: String {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "No text..." }

        let limit = 8
        if trimmed.count <= limit {
            return trimmed
        }

        return String(trimmed.prefix(limit)).trimmingCharacters(in: .whitespacesAndNewlines) + "..."
    }
}
