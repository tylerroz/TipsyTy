import SwiftUI

struct MonthGrid: View {
    let month: Date
    let drinksByDay: [String: Int]
    var blackoutDays: Set<String> = []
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
                        let blackout = blackoutDays.contains(key)
                        Button { onSelect(key) } label: {
                            DayCell(day: calendar.component(.day, from: date),
                                    drinks: drinks,
                                    style: scale.style(for: drinks, blackout: blackout),
                                    isToday: key == todayKey,
                                    isFuture: isFuture)
                        }
                        .buttonStyle(.plain)
                        .disabled(isFuture)
                        .accessibilityLabel(accessibilityLabel(date: date, drinks: drinks) + (blackout ? ", blackout" : ""))
                    } else {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
    }

    private var cells: [Date?] { CalendarLayout.cells(for: month, calendar: calendar) }
    private var weekdaySymbols: [String] { CalendarLayout.weekdaySymbols(calendar: calendar) }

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
    let style: DayStyle
    private var level: DrinkLevel { style.level }
    let isToday: Bool
    let isFuture: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(style.fill)
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(borderColor, lineWidth: isToday || level == .blackout ? 2.5 : 1)

            Text("\(day)")
                .font(.callout.weight(.semibold))
                .foregroundStyle(style.foreground)

            // The count is shown as text too, so the grid doesn't rely on color alone.
            if let drinks {
                Text("\(drinks)")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(style.foreground.opacity(0.85))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(4)
            }

            if level == .blackout {
                Image(systemName: "eye.slash.fill")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(4)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .opacity(isFuture ? 0.35 : 1)
        .contentShape(.rect)
    }

    private var borderColor: Color {
        if isToday { return .primary }
        if let border = style.border { return border }
        return level == .unlogged ? Color.secondary.opacity(0.35) : .clear
    }
}
