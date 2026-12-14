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
    /// False until +/- is tapped, so an untouched, unlogged day previews as gray, not green.
    @State private var touched = false

    @Environment(\.colorScale) private var scale

    var body: some View {
        let style = (!isLogged && !touched) ? scale.style(for: nil) : scale.style(for: drinks, blackout: blackout)
        NavigationStack {
            Form {
                Section {
                    HStack {
                        stepButton("minus", delta: -1).disabled(drinks == 0)
                        Spacer()
                        DayPreviewTile(drinks: drinks, style: style)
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
            withAnimation(.snappy) {
                drinks = max(0, drinks + delta)
                touched = true
            }
        } label: {
            Image(systemName: systemImage)
                .font(.title2.weight(.bold))
                .frame(width: 52, height: 52)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
        .accessibilityLabel(delta > 0 ? "Add a drink" : "Remove a drink")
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

/// The day's calendar square, drawn large: it takes on the color for the count as you change it,
/// with a small pop on every change.
private struct DayPreviewTile: View {
    let drinks: Int
    let style: DayStyle
    private var level: DrinkLevel { style.level }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26)
                .fill(level == .unlogged ? Color(.secondarySystemFill) : style.fill)
            RoundedRectangle(cornerRadius: 26)
                .strokeBorder(style.border ?? .clear, lineWidth: 4)

            VStack(spacing: -2) {
                Text("\(drinks)")
                    .font(.system(size: 54, weight: .bold, design: .rounded))
                    .contentTransition(.numericText(value: Double(drinks)))
                Text(drinks == 1 ? "drink" : "drinks")
                    .font(.subheadline.weight(.semibold))
                    .opacity(0.85)
            }
            .foregroundStyle(style.foreground)

            if let badge {
                Image(systemName: badge)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(level == .blackout ? Color.red : style.foreground)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(10)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(width: 128, height: 128)
        .animation(.snappy, value: style)
        .phaseAnimator([1.0, 1.06, 1.0], trigger: style) { tile, scale in
            tile.scaleEffect(scale)
        } animation: { _ in .spring(duration: 0.18) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(level == .unlogged ? "Not logged" : "\(drinks) \(drinks == 1 ? "drink" : "drinks")"
                            + (level == .blackout ? ", blackout" : ""))
    }

    /// A leaf for an alcohol-free day, a crossed-out eye for a blackout.
    private var badge: String? {
        switch level {
        case .none: "leaf.fill"
        case .blackout: "eye.slash.fill"
        default: nil
        }
    }
}

#Preview {
    DayEditorSheet(dayKey: DayKey.key(for: .now)).modelContainer(SampleData.previewContainer)
}
