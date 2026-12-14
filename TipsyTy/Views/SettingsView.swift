import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query private var entries: [DayEntry]

    @AppStorage(SettingsKey.lightMax, store: AppSettings.defaults) private var lightMax = AppSettings.defaultLightMax
    @AppStorage(SettingsKey.moderateMax, store: AppSettings.defaults) private var moderateMax = AppSettings.defaultModerateMax
    @AppStorage(SettingsKey.dayStartHour, store: AppSettings.defaults) private var dayStartHour = AppSettings.defaultDayStartHour
    @AppStorage(SettingsKey.weeklyLimit, store: AppSettings.defaults) private var weeklyLimit = 0
    @AppStorage(SettingsKey.pricePerDrink, store: AppSettings.defaults) private var pricePerDrink = 0.0
    @AppStorage(SettingsKey.appearance, store: AppSettings.defaults) private var appearance = Appearance.system.rawValue

    @State private var confirmingDelete = false

    var body: some View {
        NavigationStack {
            Form {
                colorsSection
                loggingSection
                goalSection
                spendingSection

                Section("Appearance") {
                    Picker("Appearance", selection: $appearance) {
                        ForEach(Appearance.allCases) { Text($0.label).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                }

                dataSection

                Section {
                    LabeledContent("Version", value: appVersion)
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Delete all logged days?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete all data", role: .destructive, action: deleteAll)
            } message: {
                Text("This can't be undone. Export a CSV first if you want a copy.")
            }
        }
    }

    private var colorsSection: some View {
        Section {
            Stepper("Yellow up to \(lightMax)", value: $lightMax, in: 1...10)
            Stepper("Orange up to \(moderateMax)", value: $moderateMax, in: (lightMax + 1)...20)
            LegendView(scale: ColorScale(lightMax: lightMax, moderateMax: moderateMax))
                .padding(.vertical, 4)
        } header: {
            Text("Calendar colors")
        } footer: {
            Text("Green is an alcohol-free day. Anything above orange is red.")
        }
        .onChange(of: lightMax) { _, newValue in
            if moderateMax <= newValue { moderateMax = newValue + 1 }
        }
    }

    private var loggingSection: some View {
        Section {
            Picker("Day starts at", selection: $dayStartHour) {
                ForEach(0...6, id: \.self) { Text(hourLabel($0)).tag($0) }
            }
        } header: {
            Text("Logging")
        } footer: {
            Text("Drinks logged before this time count toward the day before, so a late night stays on one day.")
        }
    }

    private var goalSection: some View {
        Section {
            Toggle("Weekly limit", isOn: Binding(
                get: { weeklyLimit > 0 },
                set: { weeklyLimit = $0 ? 14 : 0 }
            ))
            if weeklyLimit > 0 {
                Stepper("\(weeklyLimit) drinks per week", value: $weeklyLimit, in: 1...50)
            }
        } header: {
            Text("Goal")
        } footer: {
            Text("Today and Stats show how you're doing against it.")
        }
    }

    private var spendingSection: some View {
        Section {
            LabeledContent("Price per drink") {
                TextField("0", value: $pricePerDrink, format: .currency(code: currencyCode))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
        } header: {
            Text("Spending")
        } footer: {
            Text("Used to estimate what you've spent. Leave at 0 to hide it.")
        }
    }

    private var dataSection: some View {
        Section {
            ShareLink(item: CSVExport(rows: entries.map { .init(dayKey: $0.dayKey, drinks: $0.drinks, note: $0.note) }),
                      preview: SharePreview("TipsyTy export")) {
                Label("Export CSV", systemImage: "square.and.arrow.up")
            }
            .disabled(entries.isEmpty)

            Button("Delete all data", systemImage: "trash", role: .destructive) {
                confirmingDelete = true
            }
            .disabled(entries.isEmpty)
        } header: {
            Text("Data")
        } footer: {
            Text("\(entries.count) days logged. Your data stays on this iPhone.")
        }
    }

    private func deleteAll() {
        try? context.delete(model: DayEntry.self)
        try? context.save()
    }

    private func hourLabel(_ hour: Int) -> String {
        if hour == 0 { return "Midnight" }
        let date = Calendar.current.date(from: DateComponents(hour: hour)) ?? .now
        return date.formatted(.dateTime.hour())
    }

    private var currencyCode: String { Locale.current.currency?.identifier ?? "USD" }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView().modelContainer(SampleData.previewContainer)
}
