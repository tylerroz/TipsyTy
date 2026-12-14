import SwiftUI

/// Not logged · 0 · a gradient bar for 1 drink and up · Blackout.
struct LegendView: View {
    let scale: ColorScale

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            swatch(for: .unlogged)
            swatch(for: .none)
            GradientLegendBar(scale: scale)
            swatch(for: .blackout)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Color legend: green for alcohol-free, then yellow through orange to red as drinks go up. "
                            + "Red starts at \(scale.moderateMax + 1). Black for a blackout.")
    }

    private func swatch(for level: DrinkLevel) -> some View {
        let style = scale.style(for: level == .unlogged ? nil : 0, blackout: level == .blackout)
        return HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 3)
                .fill(style.fill)
                .strokeBorder(style.border ?? (level == .unlogged ? Color.secondary.opacity(0.5) : .clear),
                              lineWidth: level == .blackout ? 1.5 : 1)
                .frame(width: 14, height: 14)
            Text(scale.label(for: level))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// The 1+ drink colors as one continuous bar, with your thresholds marked underneath.
private struct GradientLegendBar: View {
    let scale: ColorScale

    var body: some View {
        let end = scale.gradientEnd
        VStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 3)
                .fill(LinearGradient(stops: gradientStops(end: end), startPoint: .leading, endPoint: .trailing))
                .frame(height: 14)
            GeometryReader { geo in
                ForEach(marks, id: \.self) { mark in
                    Text(mark == scale.moderateMax + 1 ? "\(mark)+" : "\(mark)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .fixedSize()
                        .position(x: geo.size.width * fraction(Double(mark), end: end), y: 6)
                }
            }
            .frame(height: 12)
        }
        .frame(width: 112)
        .padding(.horizontal, 6)
    }

    /// 1, the end of yellow, the end of orange, and where red starts.
    private var marks: [Int] {
        Array(Set([1, scale.lightMax, scale.moderateMax, scale.moderateMax + 1])).sorted()
    }

    private func fraction(_ count: Double, end: Double) -> Double {
        end > 1 ? (count - 1) / (end - 1) : 0
    }

    private func gradientStops(end: Double) -> [Gradient.Stop] {
        stride(from: 1.0, through: end, by: 1.0).map {
            Gradient.Stop(color: scale.gradient(at: $0).color, location: fraction($0, end: end))
        }
    }
}
