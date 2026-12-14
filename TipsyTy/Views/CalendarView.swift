import SwiftData
import SwiftUI

struct CalendarView: View {
    @Query private var entries: [DayEntry]
    @State private var month = Calendar.current.dateInterval(of: .month, for: .now)?.start ?? .now
    @State private var editing: EditingDay?

    private let calendar = Calendar.current
    private let scale = ColorScale.standard

    var body: some View {
        let byDay = entries.drinksByDay
        let todayKey = DayKey.loggingKey(for: .now, dayStartHour: AppSettings.dayStartHour)
        let monthSummary = StatsCalculator.summary(byDay, days: StatsCalculator.monthDays(containing: month))

        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    header
                    MonthGrid(month: month, drinksByDay: byDay, todayKey: todayKey, scale: scale) { key in
                        editing = EditingDay(key: key)
                    }
                    .gesture(DragGesture(minimumDistance: 30).onEnded { value in
                        if value.translation.width < -60 { shiftMonth(1) }
                        else if value.translation.width > 60 { shiftMonth(-1) }
                    })

                    HStack(spacing: 12) {
                        StatTile(title: "Drinks", value: "\(monthSummary.drinks)", unit: "this month",
                                 systemImage: "wineglass", tint: .orange)
                        StatTile(title: "Alcohol-free", value: "\(monthSummary.alcoholFreeDays)",
                                 unit: "of \(monthSummary.loggedDays) logged",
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
            Button("Previous month", systemImage: "chevron.left") { shiftMonth(-1) }
            Spacer()
            Text(month, format: .dateTime.month(.wide).year())
                .font(.title2.weight(.semibold))
                .contentTransition(.numericText())
            Spacer()
            Button("Next month", systemImage: "chevron.right") { shiftMonth(1) }
        }
        .labelStyle(.iconOnly)
        .font(.title3)
    }

    private func shiftMonth(_ delta: Int) {
        guard let next = calendar.date(byAdding: .month, value: delta, to: month) else { return }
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
