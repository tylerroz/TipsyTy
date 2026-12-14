import SwiftUI

struct MonthGrid: View {
    let month: Date
    let drinksByDay: [String: Int]
    let todayKey: String
    let scale: ColorScale
    let onSelect: (String) -> Void

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(cells.enumerated()), id: \.offset) { _, date in
                    if let date {
                        let key = DayKey.key(for: date)
                        let drinks = drinksByDay[key]
                        let isFuture = key > todayKey
                        Button { onSelect(key) } label: {
                            DayCell(day: calendar.component(.day, from: date),
                                    drinks: drinks,
                                    level: scale.level(for: drinks),
                                    isToday: key == todayKey,
                                    isFuture: isFuture)
                        }
                        .buttonStyle(.plain)
                        .disabled(isFuture)
                        .accessibilityLabel(accessibilityLabel(date: date, drinks: drinks))
                    } else {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
    }

    /// Days of the month, padded with `nil` so the 1st lands under the right weekday.
    private var cells: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: month),
              let dayCount = calendar.range(of: .day, in: .month, for: month)?.count else { return [] }
        let leading = (calendar.component(.weekday, from: interval.start) - calendar.firstWeekday + 7) % 7
        let days: [Date?] = (0..<dayCount).map { calendar.date(byAdding: .day, value: $0, to: interval.start) }
        return Array(repeating: nil, count: leading) + days
    }

    /// Weekday initials, starting from the locale's first weekday.
    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let start = calendar.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start])
    }

    private func accessibilityLabel(date: Date, drinks: Int?) -> String {
        let day = date.formatted(.dateTime.weekday(.wide).month(.wide).day())
        switch drinks {
        case nil: return "\(day), not logged"
        case 0: return "\(day), alcohol-free"
        case 1: return "\(day), 1 drink"
        case let n?: return "\(day), \(n) drinks"
        }
    }
}

struct DayCell: View {
    let day: Int
    let drinks: Int?
    let level: DrinkLevel
    let isToday: Bool
    let isFuture: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(level.color)
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(borderColor, lineWidth: isToday ? 2.5 : 1)

            Text("\(day)")
                .font(.callout.weight(.semibold))
                .foregroundStyle(level.foreground)

            // The count is shown as text too, so the grid doesn't rely on color alone.
            if let drinks {
                Text("\(drinks)")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(level.foreground.opacity(0.85))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(4)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .opacity(isFuture ? 0.35 : 1)
        .contentShape(.rect)
    }

    private var borderColor: Color {
        if isToday { return .primary }
        return level == .unlogged ? Color.secondary.opacity(0.35) : .clear
    }
}
