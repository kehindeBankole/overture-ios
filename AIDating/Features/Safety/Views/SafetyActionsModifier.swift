import SwiftUI

/// What the "…" menu or a message asked for.
enum SafetyRequest: Identifiable, Equatable {
    case block
    /// Report the person, or one of their messages.
    case report(ChatMessage?)

    var id: String {
        switch self {
        case .block: "block"
        case .report(let message): "report-\(message?.id ?? "")"
        }
    }
}

/// The Block confirm and the Report sheet for one person, shared by their profile and chat.
/// Block leaves at once (the request runs behind); Report leaves once the server has it.
/// Either way the screen goes first (`onLeave`), then they disappear everywhere with a toast.
struct SafetyActionsModifier: ViewModifier {
    let person: PersonCard
    @Binding var request: SafetyRequest?
    let onLeave: () -> Void

    @Environment(SafetyModel.self) private var safety
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var blocks = 0
    @State private var reports = 0

    private var isConfirmingBlock: Binding<Bool> {
        Binding(get: { request == .block }, set: { if !$0, request == .block { request = nil } })
    }

    private var reportRequest: Binding<SafetyRequest?> {
        Binding(get: { request == .block ? nil : request }, set: { if $0 == nil, request != .block { request = nil } })
    }

    func body(content: Content) -> some View {
        content
            .alert("Block \(person.displayName)?", isPresented: isConfirmingBlock) {
                Button("Cancel", role: .cancel) {}
                Button("Block", role: .destructive) {
                    blocks += 1
                    leave { safety, person in await safety.blockAndHide(person) }
                }
            } message: {
                Text("They won't see you and you won't see them. If you matched, the chat is removed.")
            }
            .sheet(item: reportRequest) { request in
                if case .report(let message) = request {
                    ReportSheet(person: person, message: message) {
                        reports += 1
                        Task {
                            // Let the sheet finish closing before the screen pops.
                            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 350))
                            let toast = String(localized: "Reported. You won't see \(person.displayName) again.")
                            leave { safety, person in safety.hide(person, toast: toast) }
                        }
                    }
                }
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: blocks)
            .sensoryFeedback(.success, trigger: reports)
    }

    /// Pop first, then hide them, so lists change behind the screen rather than under it.
    private func leave(then hide: @escaping (SafetyModel, PersonCard) async -> Void) {
        let person = person
        let safety = safety
        onLeave()
        Task {
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 400))
            await hide(safety, person)
        }
    }
}

extension View {
    func safetyActions(for person: PersonCard, request: Binding<SafetyRequest?>, onLeave: @escaping () -> Void) -> some View {
        modifier(SafetyActionsModifier(person: person, request: request, onLeave: onLeave))
    }
}
