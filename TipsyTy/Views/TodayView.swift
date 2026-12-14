import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var entries: [DayEntry]
    @State private var now = Date()
    @State private var editingNote = false
    @State private var draft = 0
    @State private var draftBlackout = false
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
        let savedBlackout = entries.blackoutDays.contains(todayKey)
        let week = StatsCalculator.summary(byDay, days: StatsCalculator.weekDays(containing: todayKey))
        let streak = StatsCalculator.currentAlcoholFreeStreak(byDay, today: todayKey)
        let overLimit = weeklyLimit > 0 && week.drinks > weeklyLimit

        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    counter(saved: drinks, savedBlackout: savedBlackout)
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
        .onAppear(perform: resetDraft)
        .onChange(of: drinks) { resetDraft() }
        .onChange(of: savedBlackout) { resetDraft() }
        .onChange(of: todayKey) { resetDraft() }
        // The Blackout switch only exists at 7+ drinks; going below turns it off.
        .onChange(of: draft) { _, newValue in
            if newValue < DayEntry.blackoutMinimum { draftBlackout = false }
        }
    }

    /// Sets the draft back to what's saved for today.
    private func resetDraft() {
        let saved = entries.latestByDay[todayKey]
        draft = saved?.drinks ?? 0
        draftBlackout = saved?.blackout ?? false
    }

    /// The count picked with +/–. Nothing is saved until Submit.
    private func counter(saved: Int?, savedBlackout: Bool) -> some View {
        let isDirty = draft != saved || draftBlackout != savedBlackout
        // Untouched and never logged reads as "not logged", not as a green 0.
        let style = (saved == nil && draft == 0) ? scale.style(for: nil) : scale.style(for: draft, blackout: draftBlackout)
        let level = style.level

        return VStack(spacing: 16) {
            if let date = DayKey.date(from: todayKey) {
                Text(date, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }

            ZStack {
                Circle()
                    .fill(level == .unlogged ? Color(.secondarySystemFill) : style.fill.opacity(isDirty ? 0.45 : 1))
                if isDirty && level != .unlogged {
                    Circle().strokeBorder(style.border ?? style.fill, style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                } else if let border = level.border {
                    Circle().strokeBorder(border, lineWidth: 4)
                }
                VStack(spacing: 0) {
                    Text("\(draft)")
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Text(draft == 1 ? "drink" : "drinks")
                        .font(.subheadline.weight(.medium))
                }
                .foregroundStyle(level == .unlogged || isDirty ? Color.primary : style.foreground)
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

            if draft >= DayEntry.blackoutMinimum {
                Toggle(isOn: $draftBlackout.animation(.snappy)) {
                    Label("Blackout", systemImage: "eye.slash.fill")
                        .font(.headline)
                }
                .tint(.red)
                .frame(maxWidth: 260)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // One button: Submit while there's something to save, Clear once today is saved.
            if saved != nil && !isDirty {
                Button(role: .destructive) {
                    withAnimation { EntryStore.clear(todayKey, in: context) }
                } label: {
                    Label("Clear today's entry", systemImage: "xmark.circle")
                        .frame(maxWidth: 260)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .tint(.red)
            } else {
                Button(action: submit) {
                    Label(submitTitle, systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: 260)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(draft == 0 ? .green : .accentColor)
            }
        }
        .sensoryFeedback(.selection, trigger: draft)
        .animation(.snappy, value: draft >= DayEntry.blackoutMinimum)
        .sensoryFeedback(.success, trigger: submitCount)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(.background.secondary, in: .rect(cornerRadius: 24))
    }

    private var submitTitle: String {
        draft == 0 ? "Submit alcohol-free day" : "Submit \(draft) \(draft == 1 ? "drink" : "drinks")"
    }

    private func submit() {
        let note = EntryStore.entry(for: todayKey, in: context)?.note
        withAnimation {
            EntryStore.save(drinks: draft, note: note, blackout: draftBlackout, for: todayKey, in: context)
        }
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
