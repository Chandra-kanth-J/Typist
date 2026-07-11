import SwiftUI

struct SnippetPopupView: View {
    @ObservedObject var controller: TypistController
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @State private var progress: CGFloat = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Top Header Row
            HStack(spacing: 0) {
                // Symmetrical Equalizer Waveform Icon (5 bars)
                HStack(spacing: 2) {
                    ForEach([10, 14, 18, 14, 10], id: \.self) { h in
                        RoundedRectangle(cornerRadius: 1)
                            .fill(.white)
                            .frame(width: 1.8, height: CGFloat(h))
                    }
                }
                .frame(width: 24, alignment: .leading)
                
                Spacer()
                
                Text("Select a textbox first, then dictate")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.42))
                
                Spacer()
                
                // Circular Progress Close Button (drains in 5s)
                Button {
                    dismiss()
                } label: {
                    ZStack {
                        Circle()
                            .fill(.white.opacity(0.06))
                            .frame(width: 20, height: 20)
                        
                        Circle()
                            .stroke(.white.opacity(0.12), lineWidth: 0.8)
                            .frame(width: 22, height: 22)
                        
                        Circle()
                            .trim(from: 0.0, to: progress)
                            .stroke(.white, style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
                            .frame(width: 22, height: 22)
                            .rotationEffect(.degrees(-90))
                        
                        Image(systemName: "xmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .contentShape(Circle())
                }
                .buttonStyle(PointerPlainButtonStyle())
            }
            
            // Transcription Text (up to 3 wrapping lines)
            Text(draft)
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(.white.opacity(0.92))
                .lineSpacing(3)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            Spacer()
            
            // Bottom Row (Copy Button)
            HStack {
                Spacer()
                
                Button {
                    controller.copy(draft)
                    dismiss()
                } label: {
                    Text("Copy")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 58, height: 25)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color(white: 0.28))
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(PointerPlainButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .frame(width: 360, height: 140)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(white: 0.05).opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.white.opacity(0.18), lineWidth: 0.8)
                )
        )
        .onAppear {
            draft = controller.lastSnippet?.text ?? ""
            withAnimation(.linear(duration: 8.0)) {
                progress = 0
            }
        }
    }
}
