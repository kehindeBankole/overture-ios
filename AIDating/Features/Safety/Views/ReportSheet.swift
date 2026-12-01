import SwiftUI

/// Report {name}. Reasons come from the server, in its order; Report stays off until one is
/// picked. From a chat message, the message shows at the top and "Offensive messages" is
/// preselected. Reporting always blocks too, so there's no separate toggle.
struct ReportSheet: View {
    let person: PersonCard
    /// Set when reporting from a message: shown at the top and sent as `messageId`.
    var message: ChatMessage?
    /// The report went through. The sheet has already started closing.
    let onReported: () -> Void

    static let detailsLimit = 1000
    static let messageReason = "offensive_messages"

    @Environment(SafetyModel.self) private var safety
    @Environment(\.dismiss) private var dismiss
    @State private var reason: String?
    @State private var details = ""
    @State private var isSending = false
    @State private var isShowingError = false

    var body: some View {
        NavigationStack {
            Form {
                if let message {
                    Section {
                        ChatBubble(message: message, hasTail: false, maxWidth: 300)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    } header: {
                        Text("Message you're reporting")
                            .textCase(.uppercase)
                            .font(.footnote)
                            .foregroundStyle(Palette.labelSecondary)
                    }
                }
                reasonsSection
                detailsSection
            }
            .groupedFormStyle()
            .navigationTitle("Report \(person.displayName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .tint(Palette.labelPrimary)
                        .glassToolbarButton()
                }
                ToolbarItem(placement: .confirmationAction) {
                    if isSending {
                        ProgressView()
                    } else {
                        Button("Report", action: send)
                            .prominentToolbarButton()
                            .disabled(reason == nil)
                    }
                }
            }
            .alert("Couldn't send your report. Try again.", isPresented: $isShowingError) {
                Button("OK", role: .cancel) {}
            }
        }
        .interactiveDismissDisabled(isSending || !details.isEmpty)
        .presentationDetents([.large])
        .sheetStyle()
        .task {
            await safety.loadReasonsIfNeeded()
            preselect()
        }
    }

    @ViewBuilder
    private var reasonsSection: some View {
        Section {
            if safety.reasons.isEmpty {
                if safety.reasonsFailed {
                    Button("Couldn't load reasons. Try again") {
                        Task {
                            await safety.loadReasonsIfNeeded()
                            preselect()
                        }
                    }
                    .foregroundStyle(Palette.accent)
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                }
            } else {
                ForEach(safety.reasons) { option in
                    SelectableRow(title: LocalizedStringKey(option.label), isSelected: reason == option.key) {
                        reason = option.key
                    }
                }
            }
        } header: {
            FormSectionHeader("What happened?")
        }
        .listRowBackground(Palette.surface)
    }

    private var detailsSection: some View {
        Section {
            VStack(alignment: .trailing, spacing: Metrics.space8) {
                TextField("Tell us more (optional)", text: $details, axis: .vertical)
                    .lineLimit(3...8)
                    .foregroundStyle(Palette.labelPrimary)
                    .onChange(of: details) { _, text in
                        if text.count > Self.detailsLimit { details = String(text.prefix(Self.detailsLimit)) }
                    }
                Text(verbatim: "\(details.count)/\(Self.detailsLimit)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(Palette.labelTertiary)
                    .accessibilityLabel("\(details.count) of \(Self.detailsLimit) characters")
            }
            .padding(.vertical, 4)
        } footer: {
            Text("Reporting also blocks \(person.displayName): you won't see each other again, and if you matched, the chat is removed. \(person.displayName) won't be told. Our team reviews every report.")
        }
        .listRowBackground(Palette.surface)
    }

    private func preselect() {
        guard reason == nil, message != nil, safety.reasons.contains(where: { $0.key == Self.messageReason }) else { return }
        reason = Self.messageReason
    }

    private func send() {
        guard let reason else { return }
        isSending = true
        Task {
            do {
                try await safety.report(person, reason: reason, details: details, messageId: message?.serverId)
                dismiss()
                onReported()
            } catch {
                isSending = false
                isShowingError = true
            }
        }
    }
}
