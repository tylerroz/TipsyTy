import SwiftUI

struct RootView: View {
    enum TabID: Hashable { case today, calendar }

    // Debug builds accept `-startTab calendar` so screenshots can open on any tab.
    @State private var selection: TabID =
        UserDefaults.standard.string(forKey: "startTab") == "calendar" ? .calendar : .today

    var body: some View {
        TabView(selection: $selection) {
            Tab("Today", systemImage: "wineglass", value: .today) { TodayView() }
            Tab("Calendar", systemImage: "calendar", value: .calendar) { CalendarView() }
        }
    }
}

#Preview {
    RootView().modelContainer(SampleData.previewContainer)
}
