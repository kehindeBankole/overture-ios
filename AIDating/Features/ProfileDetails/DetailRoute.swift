/// Detail sub-screens pushed inside the Edit Profile sheet.
enum DetailRoute: Hashable {
    case choice(ChoiceField)
    case height
    case text(TextDetail)
    case multi(MultiField)
    case promptPicker
    /// New or existing answer for this prompt key.
    case promptAnswer(String)

    enum ChoiceField: Hashable, CaseIterable {
        case relationshipGoal, religion, drinking, smoking, hasChildren, familyPlans
    }

    enum TextDetail: Hashable {
        case area, jobTitle, education, hometown
    }

    enum MultiField: Hashable {
        case languages, interests
    }
}
