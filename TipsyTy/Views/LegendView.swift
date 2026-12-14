import SwiftUI

struct LegendView: View {
    let scale: ColorScale

    var body: some View {
        HStack(spacing: 14) {
            ForEach(DrinkLevel.allCases, id: \.self) { level in
                HStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(level.color)
                        .strokeBorder(level.border ?? (level == .unlogged ? Color.secondary.opacity(0.5) : .clear), lineWidth: level == .blackout ? 1.5 : 1)
                        .frame(width: 14, height: 14)
                    Text(scale.label(for: level))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Color legend")
    }
}
