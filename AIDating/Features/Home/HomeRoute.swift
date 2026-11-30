/// Screens pushed in the Home tab's stack.
enum HomeRoute: Hashable {
    case notifications
    case datingMode
    case saved
    case savedProfile(SavedPerson)
}
