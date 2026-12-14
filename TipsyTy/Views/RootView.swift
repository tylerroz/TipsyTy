import SwiftUI
import WidgetKit

struct RootView: View {
    enum TabID: String, Hashable { case today, calendar, stats, settings }

    // Debug builds accept `-startTab calendar|stats|settings` so screenshots can open on any tab.
    @State private var selection: TabID =
        UserDefaults.standard.string(forKey: "startTab").flatMap(TabID.init(rawValue:)) ?? .today

    @AppStorage(SettingsKey.lightMax, store: AppSettings.defaults) private var lightMax = AppSettings.defaultLightMax
    @AppStorage(SettingsKey.moderateMax, store: AppSettings.defaults) private var moderateMax = AppSettings.defaultModerateMax
    @AppStorage(SettingsKey.dayStartHour, store: AppSettings.defaults) private var dayStartHour = AppSettings.defaultDayStartHour
    @AppStorage(SettingsKey.appearance, store: AppSettings.defaults) private var appearance = Appearance.system.rawValue
    @AppStorage(SettingsKey.weeklyLimit, store: AppSettings.defaults) private var weeklyLimit = 0
    @Environment(\.modelContext) private var context

    var body: some View {
        TabView(selection: $selection) {
            Tab("Today", systemImage: "wineglass", value: .today) { TodayView() }
            Tab("Calendar", systemImage: "calendar", value: .calendar) { CalendarView() }
            Tab("Stats", systemImage: "chart.bar.xaxis", value: .stats) { StatsView() }
            Tab("Settings", systemImage: "gearshape", value: .settings) { SettingsView() }
        }
        .environment(\.colorScale, ColorScale(lightMax: lightMax, moderateMax: moderateMax))
        .environment(\.dayStartHour, dayStartHour)
        .preferredColorScheme(Appearance(rawValue: appearance)?.colorScheme)
        // Widgets draw with these settings, so redraw them when any change.
        .onChange(of: [lightMax, moderateMax, dayStartHour, weeklyLimit]) {
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onChange(of: dayStartHour) {
            Task { await ReminderScheduler.refresh(using: context) }
        }
    }
}

#Preview {
    RootView().modelContainer(SampleData.previewContainer)
}
