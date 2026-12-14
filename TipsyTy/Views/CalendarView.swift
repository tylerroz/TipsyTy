import SwiftData
import SwiftUI

struct CalendarView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case month = "Month", year = "Year"
        var id: String { rawValue }
    }

    @Query private var entries: [DayEntry]
    @Environment(\.colorScale) private var scale
    @Environment(\.dayStartHour) private var dayStartHour
    // Debug builds accept `-calendarMode Year` to open on the year view.
    @State private var mode = UserDefaults.standard.string(forKey: "calendarMode").flatMap(Mode.init(rawValue:)) ?? .month
    /// First day of the month on screen. In year mode, its year is the one shown.
    @State private var month = Calendar.current.dateInterval(of: .month, for: .now)?.start ?? .now
    // Debug builds accept `-editDay yyyy-MM-dd` to open that day's editor on launch.
    @State private var editing: EditingDay? = UserDefaults.standard.string(forKey: "editDay").map(EditingDay.init(key:))

    private let calendar = Calendar.current

    var body: some View {
        let byDay = entries.drinksByDay
        let blackouts = entries.blackoutDays
        let todayKey = DayKey.loggingKey(for: .now, dayStartHour: dayStartHour)
        let periodDays = mode == .month
            ? StatsCalculator.monthDays(containing: month)
            : StatsCalculator.yearDays(containing: month)
        let summary = StatsCalculator.summary(byDay, days: periodDays)
        let periodName = mode == .month ? "this month" : "this year"

        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Picker("View", selection: $mode.animation(.snappy)) {
                        ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    header

                    Group {
                        switch mode {
                        case .month:
                            MonthGrid(month: month, drinksByDay: byDay, blackoutDays: blackouts, todayKey: todayKey, scale: scale) { key in
                                editing = EditingDay(key: key)
                            }
                        case .year:
                            YearGrid(year: month, drinksByDay: byDay, blackoutDays: blackouts, todayKey: todayKey, scale: scale) { tapped in
                                withAnimation(.snappy) {
                                    month = tapped
                                    mode = .month
                                }
                            }
                        }
                    }
                    .gesture(DragGesture(minimumDistance: 30).onEnded { value in
                        if value.translation.width < -60 { shift(1) }
                        else if value.translation.width > 60 { shift(-1) }
                    })

                    HStack(spacing: 12) {
                        StatTile(title: "Drinks", value: "\(summary.drinks)", unit: periodName,
                                 systemImage: "wineglass", tint: .orange)
                        StatTile(title: "Alcohol-free", value: "\(summary.alcoholFreeDays)",
                                 unit: "of \(summary.loggedDays) logged",
                                 systemImage: "leaf.fill", tint: .green)
                    }

                    LegendView(scale: scale)
                }
                .padding()
            }
            .navigationTitle("Calendar")
            .toolbar {
                Button("Today") {
                    withAnimation { month = calendar.dateInterval(of: .month, for: .now)?.start ?? .now }
                }
            }
            .sheet(item: $editing) { day in
                DayEditorSheet(dayKey: day.key)
            }
        }
    }

    private var header: some View {
        HStack {
            Button(mode == .month ? "Previous month" : "Previous year", systemImage: "chevron.left") { shift(-1) }
            Spacer()
            Group {
                if mode == .month {
                    Text(month, format: .dateTime.month(.wide).year())
                } else {
                    Text(month, format: .dateTime.year())
                }
            }
            .font(.title2.weight(.semibold))
            .contentTransition(.numericText())
            Spacer()
            Button(mode == .month ? "Next month" : "Next year", systemImage: "chevron.right") { shift(1) }
        }
        .labelStyle(.iconOnly)
        .font(.title3)
    }

    /// Moves one month or one year, depending on the mode.
    private func shift(_ delta: Int) {
        let component: Calendar.Component = mode == .month ? .month : .year
        guard let next = calendar.date(byAdding: component, value: delta, to: month) else { return }
        withAnimation(.snappy) { month = next }
    }
}

private struct EditingDay: Identifiable {
    let key: String
    var id: String { key }
}

#Preview {
    CalendarView().modelContainer(SampleData.previewContainer)
}
