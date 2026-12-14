import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Today widget (small, Lock Screen circular and rectangular)

struct TodayWidgetContent: View {
    let snapshot: WidgetSnapshot
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        default: small
        }
    }

    private var style: DayStyle { snapshot.todayStyle }
    private var level: DrinkLevel { style.level }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Today").font(.caption.weight(.bold))
                Spacer()
                Image(systemName: "wineglass").font(.caption)
            }
            Spacer(minLength: 0)
            Text(snapshot.today.map(String.init) ?? "–")
                .font(.system(size: 46, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
                .minimumScaleFactor(0.6)
            Text(caption)
                .font(.caption.weight(.medium))
                .opacity(0.85)
            Spacer(minLength: 6)
            HStack(spacing: 6) {
                if snapshot.today == nil {
                    Button(intent: LogAlcoholFreeDayIntent()) {
                        buttonLabel("leaf.fill")
                    }
                    .accessibilityLabel("Log alcohol-free day")
                }
                Button(intent: AddDrinkIntent()) {
                    buttonLabel("plus")
                }
                .accessibilityLabel("Add a drink")
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(level == .unlogged ? Color.primary : style.foreground)
    }

    private func buttonLabel(_ systemImage: String) -> some View {
        Image(systemName: systemImage)
            .font(.headline.weight(.bold))
            .frame(maxWidth: .infinity, minHeight: 34)
            .background((level == .unlogged ? Color.primary.opacity(0.1) : Color.white.opacity(0.3)), in: .capsule)
    }

    private var caption: String {
        switch snapshot.today {
        case nil: "not logged"
        case 0?: "alcohol-free"
        case 1?: "drink"
        default: "drinks"
        }
    }

    private var circular: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: -2) {
                Text(snapshot.today.map(String.init) ?? "–")
                    .font(.system(.title2, design: .rounded).weight(.bold))
                Image(systemName: snapshot.today == 0 ? "leaf.fill" : "wineglass")
                    .font(.caption2)
            }
        }
        .accessibilityLabel(snapshot.today.map { "\($0) drinks today" } ?? "Nothing logged today")
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label("TipsyTy", systemImage: "wineglass").font(.headline).widgetAccentable()
            Text(snapshot.today.map { $0 == 1 ? "1 drink today" : "\($0) drinks today" } ?? "Nothing logged today")
            Text("\(snapshot.streak)-day streak").foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct TodayWidgetBackground: View {
    let snapshot: WidgetSnapshot
    let family: WidgetFamily

    var body: some View {
        let style = snapshot.todayStyle
        if family == .systemSmall {
            style.level == .unlogged ? Color(.secondarySystemBackground) : style.fill
        } else {
            Color.clear
        }
    }
}

// MARK: - Recent weeks widget (medium)

struct RecentWeeksWidgetContent: View {
    let snapshot: WidgetSnapshot
    private let weeks = 5

    var body: some View {
        let rows = CalendarLayout.recentWeeks(endingWith: snapshot.todayKey, weeks: weeks)
        let overLimit = snapshot.weeklyLimit > 0 && snapshot.weekTotal > snapshot.weeklyLimit

        HStack(spacing: 14) {
            VStack(spacing: 3) {
                HStack(spacing: 3) {
                    ForEach(Array(CalendarLayout.weekdaySymbols().enumerated()), id: \.offset) { _, symbol in
                        Text(symbol).font(.system(size: 8, weight: .semibold)).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                ForEach(rows, id: \.self) { week in
                    HStack(spacing: 3) {
                        ForEach(week, id: \.self) { key in cell(key) }
                    }
                }
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 8) {
                stat("Today", snapshot.today.map(String.init) ?? "–", tint: .primary)
                stat("This week", snapshot.weeklyLimit > 0 ? "\(snapshot.weekTotal)/\(snapshot.weeklyLimit)" : "\(snapshot.weekTotal)",
                     tint: overLimit ? .red : .primary)
                stat("Streak", "\(snapshot.streak)d", tint: .green)
            }
            .frame(width: 92, alignment: .leading)
        }
    }

    private func cell(_ key: String) -> some View {
        let style = snapshot.style(for: key)
        let level = style.level
        return RoundedRectangle(cornerRadius: 3)
            .fill(level == .unlogged ? Color(.quaternarySystemFill) : style.fill)
            .overlay {
                if key == snapshot.todayKey {
                    RoundedRectangle(cornerRadius: 3).strokeBorder(.primary, lineWidth: 1.5)
                } else if let border = level.border {
                    RoundedRectangle(cornerRadius: 3).strokeBorder(border, lineWidth: 1.5)
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .opacity(key > snapshot.todayKey ? 0.35 : 1)
    }

    private func stat(_ title: String, _ value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
            Text(value).font(.system(.title3, design: .rounded).weight(.bold)).foregroundStyle(tint)
                .minimumScaleFactor(0.7).lineLimit(1)
        }
    }
}
