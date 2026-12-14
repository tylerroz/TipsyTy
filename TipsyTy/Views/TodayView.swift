import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var entries: [DayEntry]
    @State private var now = Date()
    @State private var editingNote = false
    @State private var draft = 0
    @State private var submitCount = 0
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
                    counter(saved: drinks)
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
        // Start from what's saved, and follow it when the widget, Siri, the editor sheet
        // or a new day changes it.
        .onAppear { draft = entries.drinksByDay[todayKey] ?? 0 }
        .onChange(of: entries.drinksByDay[todayKey]) { _, saved in draft = saved ?? 0 }
        .onChange(of: todayKey) { draft = entries.drinksByDay[todayKey] ?? 0 }
    }

    /// The count picked with +/–. Nothing is saved until Submit.
    private func counter(saved: Int?) -> some View {
        let isDirty = draft != saved
        // Untouched and never logged reads as "not logged", not as a green 0.
        let level = (saved == nil && draft == 0) ? DrinkLevel.unlogged : scale.level(for: draft)

        return VStack(spacing: 16) {
            if let date = DayKey.date(from: todayKey) {
                Text(date, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }

            ZStack {
                Circle()
                    .fill(level == .unlogged ? Color(.secondarySystemFill) : level.color.opacity(isDirty ? 0.45 : 1))
                if isDirty && level != .unlogged {
                    Circle().strokeBorder(level.color, style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                }
                VStack(spacing: 0) {
                    Text("\(draft)")
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Text(draft == 1 ? "drink" : "drinks")
                        .font(.subheadline.weight(.medium))
                }
                .foregroundStyle(level == .unlogged || isDirty ? Color.primary : level.foreground)
            }
            .frame(width: 200, height: 200)
            .animation(.snappy, value: draft)
            .accessibilityElement(children: .combine)

            HStack(spacing: 40) {
                RoundButton(systemImage: "minus") { draft = max(0, draft - 1) }
                    .disabled(draft == 0)
                    .accessibilityLabel("Remove a drink")
                RoundButton(systemImage: "plus") { draft += 1 }
                    .accessibilityLabel("Add a drink")
            }

            VStack(spacing: 8) {
                Button(action: submit) {
                    Label(submitTitle(saved: saved), systemImage: isDirty ? "checkmark.circle.fill" : "checkmark")
                        .frame(maxWidth: 260)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(draft == 0 ? .green : .accentColor)
                .disabled(!isDirty)

                Text(statusText(saved: saved, isDirty: isDirty))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                // Undo for a mistaken submit: back to "not logged", which also ends a streak that started today.
                if saved != nil && !isDirty {
                    Button("Clear today's entry", role: .destructive) {
                        withAnimation { EntryStore.clear(todayKey, in: context) }
                    }
                    .font(.footnote)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: draft)
        .sensoryFeedback(.success, trigger: submitCount)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(.background.secondary, in: .rect(cornerRadius: 24))
    }

    private func submitTitle(saved: Int?) -> String {
        if draft == saved { return "Submitted" }
        if draft == 0 { return "Submit alcohol-free day" }
        return "Submit \(draft) \(draft == 1 ? "drink" : "drinks")"
    }

    private func statusText(saved: Int?, isDirty: Bool) -> String {
        switch (saved, isDirty) {
        case (nil, _): "Nothing logged for today yet"
        case (let saved?, true): "Not submitted. Today is logged as \(saved)."
        case (0?, false): "Logged as an alcohol-free day"
        case (_, false): "Logged for today"
        }
    }

    private func submit() {
        withAnimation { EntryStore.setDrinks(draft, for: todayKey, in: context) }
        submitCount += 1
    }

    private func weekDetail(_ week: PeriodSummary, overLimit: Bool) -> String {
        guard weeklyLimit > 0 else { return "\(week.alcoholFreeDays) alcohol-free" }
        if overLimit { return "\(week.drinks - weeklyLimit) over your limit of \(weeklyLimit)" }
        return "\(weeklyLimit - week.drinks) left of \(weeklyLimit)"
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
