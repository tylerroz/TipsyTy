import SwiftUI
import WidgetKit

@main
struct TipsyTyWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        RecentWeeksWidget()
    }
}

struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> WidgetSnapshot { .sample() }

    func getSnapshot(in context: Context, completion: @escaping (WidgetSnapshot) -> Void) {
        completion(context.isPreview ? .sample() : .load())
    }

    /// One entry, refreshed when the next logging day begins. Logging anywhere in the app
    /// also reloads widgets right away.
    func getTimeline(in context: Context, completion: @escaping (Timeline<WidgetSnapshot>) -> Void) {
        let now = Date()
        let next = DayKey.nextDayStart(after: now, dayStartHour: AppSettings.dayStartHour)
            ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [.load(now: now)], policy: .after(next)))
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayWidget", provider: SnapshotProvider()) { snapshot in
            TodayWidgetView(snapshot: snapshot)
        }
        .configurationDisplayName("Today")
        .description("See today's count and add a drink with one tap.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
    }
}

private struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let snapshot: WidgetSnapshot

    var body: some View {
        TodayWidgetContent(snapshot: snapshot, family: family)
            .containerBackground(for: .widget) { TodayWidgetBackground(snapshot: snapshot, family: family) }
    }
}

struct RecentWeeksWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RecentWeeksWidget", provider: SnapshotProvider()) { snapshot in
            RecentWeeksWidgetContent(snapshot: snapshot)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Recent Weeks")
        .description("Your last five weeks on the color grid, with this week's total and your streak.")
        .supportedFamilies([.systemMedium])
    }
}

#Preview(as: .systemSmall) {
    TodayWidget()
} timeline: {
    WidgetSnapshot.sample(today: nil)
    WidgetSnapshot.sample(today: 2)
}

#Preview(as: .systemMedium) {
    RecentWeeksWidget()
} timeline: {
    WidgetSnapshot.sample()
}
