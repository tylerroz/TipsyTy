import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var entries: [DayEntry]
    @State private var now = Date()
    @State private var editingNote = false
    @Environment(\.colorScale) private var scale
    @Environment(\.dayStartHour) private var dayStartHour
    @AppStorage(SettingsKey.weeklyLimit, store: AppSettings.defaults) private var weeklyLimit = 0

    private var todayKey: String {
        DayKey.loggingKey(for: now, dayStartHour: dayStartHour)
    }

    var body: some View {
        let byDay = entries.drinksByDay
        let drinks = byDay[todayKey]
        let week = StatsCalculator.summary(byDay, days: StatsCalculator.weekDays(containing: todayKey))
        let streak = StatsCalculator.currentAlcoholFreeStreak(byDay, today: todayKey)
        let overLimit = weeklyLimit > 0 && week.drinks > weeklyLimit

        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    counter(drinks: drinks)
                    HStack(spacing: 12) {
                        StatTile(title: "Alcohol-free streak",
                                 value: "\(streak)",
                                 unit: streak == 1 ? "day" : "days",
                                 systemImage: "leaf.fill", tint: .green)
                        StatTile(title: "This week",
                                 value: "\(week.drinks)",
                                 unit: week.drinks == 1 ? "drink" : "drinks",
                                 systemImage: "calendar", tint: overLimit ? .red : .orange,
                                 detail: weekDetail(week, overLimit: overLimit))
                    }
                }
                .padding()
            }
            .navigationTitle("Today")
            .toolbar {
                Button("Edit today", systemImage: "square.and.pencil") { editingNote = true }
            }
            .sheet(isPresented: $editingNote) {
                DayEditorSheet(dayKey: todayKey)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { now = Date() }
        }
    }

    private func counter(drinks: Int?) -> some View {
        let level = scale.level(for: drinks)
        return VStack(spacing: 16) {
            if let date = DayKey.date(from: todayKey) {
                Text(date, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }

            ZStack {
                Circle()
                    .fill(level == .unlogged ? Color(.secondarySystemFill) : level.color)
                VStack(spacing: 0) {
                    Text(drinks.map(String.init) ?? "–")
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Text(drinks == nil ? "not logged" : (drinks == 1 ? "drink" : "drinks"))
                        .font(.subheadline.weight(.medium))
                }
                .foregroundStyle(level == .unlogged ? .secondary : level.foreground)
            }
            .frame(width: 200, height: 200)
            .animation(.snappy, value: drinks)
            .accessibilityElement(children: .combine)

            HStack(spacing: 40) {
                RoundButton(systemImage: "minus") { change(drinks, by: -1) }
                    .disabled((drinks ?? 0) == 0)
                    .accessibilityLabel("Remove a drink")
                RoundButton(systemImage: "plus") { change(drinks, by: 1) }
                    .accessibilityLabel("Add a drink")
            }

            if drinks == nil {
                Button {
                    EntryStore.setDrinks(0, for: todayKey, in: context)
                } label: {
                    Label("Log alcohol-free day", systemImage: "checkmark.circle.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
            }
        }
        .sensoryFeedback(.increase, trigger: drinks)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(.background.secondary, in: .rect(cornerRadius: 24))
    }

    private func weekDetail(_ week: PeriodSummary, overLimit: Bool) -> String {
        guard weeklyLimit > 0 else { return "\(week.alcoholFreeDays) alcohol-free" }
        if overLimit { return "\(week.drinks - weeklyLimit) over your limit of \(weeklyLimit)" }
        return "\(weeklyLimit - week.drinks) left of \(weeklyLimit)"
    }

    private func change(_ drinks: Int?, by delta: Int) {
        let newValue = max(0, (drinks ?? 0) + delta)
        withAnimation { EntryStore.setDrinks(newValue, for: todayKey, in: context) }
    }
}

private struct RoundButton: View {
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title.weight(.bold))
                .frame(width: 64, height: 64)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
    }
}

#Preview {
    TodayView().modelContainer(SampleData.previewContainer)
}
