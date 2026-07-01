import ClaudeCodeStatusCore
import SwiftUI

struct FloatingDashboardView: View {
    @ObservedObject var viewModel: DashboardViewModel

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(viewModel.snapshot.status.tint)
            collapsedContent
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.3), radius: 0, x: 0, y: 0.5)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 18, x: 0, y: 10)
        .frame(width: 90, height: 56)
    }

    private var collapsedContent: some View {
        VStack(spacing: 2) {
            Text(viewModel.statusText)
                .font(.system(size: 12, weight: .bold))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .center)

            Text(viewModel.durationText)
                .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 10)
    }
}

extension ClaudeSessionStatus {
    var tint: Color {
        switch self {
        case .offline:
            Color(red: 0.53, green: 0.58, blue: 0.62)
        case .active, .done:
            Color(red: 0.03, green: 0.73, blue: 0.38)   // Jade #08B962
        case .running:
            Color(red: 0.19, green: 0.53, blue: 1.00)    // Dodger Blue #3186FF
        case .waiting:
            Color(red: 0.98, green: 0.74, blue: 0.07)    // Mikado Yellow #FABC12
        case .stale:
            Color(red: 0.98, green: 0.27, blue: 0.26)    // Coral Red #F94543
        case .unknown:
            Color(red: 0.69, green: 0.69, blue: 0.71)
        case .thinking:
            Color(red: 0.68, green: 0.54, blue: 0.92)    // #AD89EB
        case .processing:
            Color(red: 0.03, green: 0.56, blue: 0.98)    // #078EFA
        }
    }
}
