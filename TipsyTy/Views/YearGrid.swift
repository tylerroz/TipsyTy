import SwiftUI

/// Twelve small month grids for one year. Tapping a month opens it in the month view.
struct YearGrid: View {
    /// Any date in the year to show.
    let year: Date
    let drinksByDay: [String: Int]
    var blackoutDays: Set<String> = []
    let todayKey: String
    let scale: ColorScale
    let onSelectMonth: (Date) -> Void

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 18) {
            ForEach(months, id: \.self) { month in
                Button { onSelectMonth(month) } label: {
                    MiniMonth(month: month, drinksByDay: drinksByDay, blackoutDays: blackoutDays, todayKey: todayKey, scale: scale)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var months: [Date] {
        guard let start = calendar.dateInterval(of: .year, for: year)?.start else { return [] }
        return (0..<12).compactMap { calendar.date(byAdding: .month, value: $0, to: start) }
    }
}

private struct MiniMonth: View {
    let month: Date
    let drinksByDay: [String: Int]
    var blackoutDays: Set<String> = []
    let todayKey: String
    let scale: ColorScale

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 7)

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(month, format: .dateTime.month(.abbreviated))
                .font(.caption.weight(.semibold))
                .foregroundStyle(isCurrentMonth ? .primary : .secondary)
            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(Array(CalendarLayout.cells(for: month, calendar: calendar).enumerated()), id: \.offset) { _, date in
                    if let date {
                        cell(for: DayKey.key(for: date))
                    } else {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint("Opens this month")
    }

    private func cell(for key: String) -> some View {
        let style = scale.style(for: drinksByDay[key], blackout: blackoutDays.contains(key))
        let level = style.level
        return RoundedRectangle(cornerRadius: 2)
            .fill(level == .unlogged ? Color(.quaternarySystemFill) : style.fill)
            .overlay {
                if key == todayKey {
                    RoundedRectangle(cornerRadius: 2).strokeBorder(.primary, lineWidth: 1)
                } else if let border = level.border {
                    RoundedRectangle(cornerRadius: 2).strokeBorder(border, lineWidth: 1)
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .opacity(key > todayKey ? 0.4 : 1)
    }

    private var isCurrentMonth: Bool {
        calendar.isDate(month, equalTo: .now, toGranularity: .month)
    }

    private var accessibilitySummary: String {
        let summary = StatsCalculator.summary(drinksByDay, days: StatsCalculator.monthDays(containing: month))
        let name = month.formatted(.dateTime.month(.wide).year())
        guard summary.loggedDays > 0 else { return "\(name), nothing logged" }
        let blackouts = StatsCalculator.blackoutCount(blackoutDays, days: StatsCalculator.monthDays(containing: month))
        return "\(name), \(summary.drinks) drinks, \(summary.alcoholFreeDays) alcohol-free days"
            + (blackouts > 0 ? ", \(blackouts) blackouts" : "")
    }
}
