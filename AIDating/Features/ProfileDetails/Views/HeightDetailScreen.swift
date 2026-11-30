import SwiftUI

/// Height: wheel, 120–230 cm in steps of 1. Shows ft/in for US locales;
/// always saves cm. Opening with no value starts at 170 without saving; nothing is set until
/// the wheel moves. Saved on back. Clear empties it and pops.
struct HeightDetailScreen: View {
    let limits: ProfileOptions.Limits
    let heightCm: Int?
    let onSave: (Int?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var value: Int
    @State private var touched = false
    @State private var cleared = false

    init(limits: ProfileOptions.Limits, heightCm: Int?, onSave: @escaping (Int?) -> Void) {
        self.limits = limits
        self.heightCm = heightCm
        self.onSave = onSave
        _value = State(initialValue: heightCm ?? 170)
    }

    var body: some View {
        Form {
            Section {
                Picker("Height", selection: $value) {
                    ForEach(limits.heightMinCm...limits.heightMaxCm, id: \.self) { cm in
                        Text(Self.format(cm)).tag(cm)
                    }
                }
                .pickerStyle(.wheel)
                .labelsHidden()
                .listRowBackground(Palette.surface)
            } footer: {
                Text("Leave it empty to hide it from your profile.")
            }
        }
        .groupedFormStyle()
        .navigationTitle("Height")
        .navigationBarTitleDisplayMode(.inline)
        .glassBackButton()
        .toolbar {
            if heightCm != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear") {
                        cleared = true
                        onSave(nil)
                        dismiss()
                    }
                    .tint(Palette.labelPrimary)
                    .glassToolbarButton()
                }
            }
        }
        .onChange(of: value) { touched = true }
        .onDisappear {
            guard !cleared, touched, value != heightCm else { return }
            onSave(value)
        }
    }

    /// "1.80 m" or "5′11″", from the user's locale.
    static func format(_ cm: Int) -> String {
        Measurement(value: Double(cm), unit: UnitLength.centimeters)
            .formatted(.measurement(width: .abbreviated, usage: .personHeight))
    }
}
