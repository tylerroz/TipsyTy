import SwiftData
import SwiftUI

/// Edit any day's drink count, blackout mark and note.
struct DayEditorSheet: View {
    let dayKey: String

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var drinks = 0
    @State private var note = ""
    @State private var blackout = false
    @State private var isLogged = false
    @State private var loaded = false

    @Environment(\.colorScale) private var scale

    var body: some View {
        let level = scale.level(for: drinks, blackout: blackout)
        NavigationStack {
            Form {
                Section {
                    HStack {
                        stepButton("minus", delta: -1).disabled(drinks == 0)
                        Spacer()
                        VStack(spacing: 2) {
                            Text("\(drinks)")
                                .font(.system(size: 48, weight: .bold, design: .rounded))
                                .contentTransition(.numericText())
                            Text(drinks == 1 ? "drink" : "drinks")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        stepButton("plus", delta: 1)
                    }
                    .padding(.vertical, 8)

                    if drinks >= DayEntry.blackoutMinimum {
                        Toggle(isOn: $blackout) {
                            Label("Blackout", systemImage: "eye.slash.fill")
                        }
                        .tint(.red)
                    }
                } footer: {
                    Label(drinks == 0 ? "Alcohol-free day" : "Shown as \(colorName(level)) on the calendar",
                          systemImage: "circle.fill")
                        .foregroundStyle(level.border ?? level.color)
                }
                .onChange(of: drinks) { _, newValue in
                    if newValue < DayEntry.blackoutMinimum { blackout = false }
                }

                Section("Note") {
                    TextField("Optional", text: $note, axis: .vertical)
                        .lineLimit(1...5)
                }

                if isLogged {
                    Section {
                        Button("Clear entry", role: .destructive) {
                            EntryStore.clear(dayKey, in: context)
                            dismiss()
                        }
                    } footer: {
                        Text("Marks the day as not logged.")
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        EntryStore.save(drinks: drinks, note: note, blackout: blackout, for: dayKey, in: context)
                        dismiss()
                    }
                }
            }
            .onAppear(perform: load)
        }
        .presentationDetents([.medium, .large])
    }

    private var title: String {
        DayKey.date(from: dayKey)?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) ?? dayKey
    }

    private func stepButton(_ systemImage: String, delta: Int) -> some View {
        Button {
            withAnimation { drinks = max(0, drinks + delta) }
        } label: {
            Image(systemName: systemImage)
                .font(.title2.weight(.bold))
                .frame(width: 52, height: 52)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
        .accessibilityLabel(delta > 0 ? "Add a drink" : "Remove a drink")
    }

    private func colorName(_ level: DrinkLevel) -> String {
        switch level {
        case .unlogged: "gray"
        case .none: "green"
        case .light: "yellow"
        case .moderate: "orange"
        case .heavy: "red"
        case .blackout: "black (blackout)"
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let entry = EntryStore.entry(for: dayKey, in: context) {
            drinks = entry.drinks
            note = entry.note ?? ""
            blackout = entry.blackout
            isLogged = true
        }
    }
}

#Preview {
    DayEditorSheet(dayKey: DayKey.key(for: .now)).modelContainer(SampleData.previewContainer)
}
