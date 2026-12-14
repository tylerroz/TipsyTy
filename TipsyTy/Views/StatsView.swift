import Charts
import SwiftData
import SwiftUI

struct StatsView: View {
    @Query private var entries: [DayEntry]
    @Environment(\.dayStartHour) private var dayStartHour
    @AppStorage(SettingsKey.weeklyLimit, store: AppSettings.defaults) private var weeklyLimit = 0
    @AppStorage(SettingsKey.pricePerDrink, store: AppSettings.defaults) private var pricePerDrink = 0.0

    var body: some View {
        NavigationStack {
            Group {
                if entries.isEmpty {
                    ContentUnavailableView("No data yet", systemImage: "chart.bar.xaxis",
                                           description: Text("Log a few days and your stats will show up here."))
                } else {
                    ScrollView { content.padding() }
                }
            }
            .navigationTitle("Stats")
        }
    }

    private var content: some View {
        let byDay = entries.drinksByDay
        let todayKey = DayKey.loggingKey(for: .now, dayStartHour: dayStartHour)
        let today = DayKey.date(from: todayKey) ?? .now
        let month = StatsCalculator.summary(byDay, days: StatsCalculator.monthDays(containing: today))
        let year = StatsCalculator.summary(byDay, days: StatsCalculator.yearDays(containing: today))
        let blackoutDays = entries.blackoutDays
        let monthBlackouts = StatsCalculator.blackoutCount(blackoutDays, days: StatsCalculator.monthDays(containing: today))
        let yearBlackouts = StatsCalculator.blackoutCount(blackoutDays, days: StatsCalculator.yearDays(containing: today))
        let weeks = StatsCalculator.weeklyTotals(byDay, endingWith: todayKey, count: 12)
        // The current week is still in progress, so leave it out of the average.
        let weeklyAverage = StatsCalculator.averagePerWeek(Array(weeks.dropLast()))
        let perDrinkingDay = StatsCalculator.averagePerDrinkingDay(byDay)

        return VStack(alignment: .leading, spacing: 24) {
            section("Streaks") {
                HStack(spacing: 12) {
                    let current = StatsCalculator.currentAlcoholFreeStreak(byDay, today: todayKey)
                    let longest = StatsCalculator.longestAlcoholFreeStreak(byDay)
                    StatTile(title: "Current", value: "\(current)", unit: days(current),
                             systemImage: "leaf.fill", tint: .green)
                    StatTile(title: "Longest", value: "\(longest)", unit: days(longest),
                             systemImage: "trophy.fill", tint: .yellow)
                }
            }

            section("Last 12 weeks") {
                VStack(alignment: .leading, spacing: 12) {
                    WeeklyChart(weeks: weeks, limit: weeklyLimit)
                        .frame(height: 200)
                    if let weeklyAverage {
                        Text("Average \(weeklyAverage, format: .number.precision(.fractionLength(1))) drinks per week")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(.background.secondary, in: .rect(cornerRadius: 16))
            }

            section("Alcohol-free days") {
                HStack(spacing: 12) {
                    StatTile(title: "This month", value: "\(month.alcoholFreeDays)",
                             unit: "of \(month.loggedDays)", systemImage: "calendar", tint: .green,
                             detail: percent(month.alcoholFreeShare))
                    StatTile(title: "This year", value: "\(year.alcoholFreeDays)",
                             unit: "of \(year.loggedDays)", systemImage: "calendar", tint: .green,
                             detail: percent(year.alcoholFreeShare))
                }
            }

            section("Drinks") {
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        StatTile(title: "This month", value: "\(month.drinks)", unit: drinks(month.drinks),
                                 systemImage: "wineglass", tint: .orange)
                        StatTile(title: "This year", value: "\(year.drinks)", unit: drinks(year.drinks),
                                 systemImage: "wineglass", tint: .orange)
                    }
                    HStack(spacing: 12) {
                        StatTile(title: "On drinking days",
                                 value: perDrinkingDay.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "–",
                                 unit: "avg", systemImage: "divide", tint: .orange)
                        spendingTile(yearDrinks: year.drinks)
                    }
                }
            }

            section("Blackouts") {
                HStack(spacing: 12) {
                    StatTile(title: "This month", value: "\(monthBlackouts)", unit: monthBlackouts == 1 ? "night" : "nights",
                             systemImage: "eye.slash.fill", tint: .red)
                    StatTile(title: "This year", value: "\(yearBlackouts)", unit: yearBlackouts == 1 ? "night" : "nights",
                             systemImage: "eye.slash.fill", tint: .red)
                }
            }
        }
    }

    @ViewBuilder
    private func spendingTile(yearDrinks: Int) -> some View {
        if pricePerDrink > 0 {
            StatTile(title: "Spent this year",
                     value: (Double(yearDrinks) * pricePerDrink).formatted(.currency(code: currencyCode).precision(.fractionLength(0))),
                     unit: "", systemImage: "dollarsign.circle", tint: .orange,
                     detail: "at \(pricePerDrink.formatted(.currency(code: currencyCode))) a drink")
        } else {
            StatTile(title: "Spent this year", value: "–", unit: "", systemImage: "dollarsign.circle",
                     tint: .secondary, detail: "Set a price in Settings")
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.title3.weight(.semibold))
            content()
        }
    }

    private var currencyCode: String { Locale.current.currency?.identifier ?? "USD" }
    private func days(_ n: Int) -> String { n == 1 ? "day" : "days" }
    private func drinks(_ n: Int) -> String { n == 1 ? "drink" : "drinks" }
    private func percent(_ share: Double?) -> String? {
        share.map { $0.formatted(.percent.precision(.fractionLength(0))) + " of logged days" }
    }
}

/// Weekly drink totals as bars, with an optional dashed line at the weekly limit.
private struct WeeklyChart: View {
    let weeks: [WeekTotal]
    let limit: Int

    var body: some View {
        Chart {
            ForEach(weeks) { week in
                BarMark(x: .value("Week", week.start, unit: .weekOfYear),
                        y: .value("Drinks", week.drinks))
                    .foregroundStyle(limit > 0 && week.drinks > limit ? Color.red : Color.orange)
                    .cornerRadius(4)
                    .opacity(week.loggedDays == 0 ? 0.3 : 1)
            }
            if limit > 0 {
                RuleMark(y: .value("Limit", limit))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .foregroundStyle(.secondary)
                    .annotation(position: .top, alignment: .leading) {
                        Text("Limit \(limit)").font(.caption2).foregroundStyle(.secondary)
                    }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .weekOfYear, count: 2)) {
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
            }
        }
        .accessibilityLabel("Drinks per week for the last 12 weeks")
    }
}

#Preview {
    StatsView().modelContainer(SampleData.previewContainer)
}
