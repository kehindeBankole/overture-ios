/// One profile detail to save (`PATCH /me`, one field per save). Unlike `ProfilePatch`, a
/// nil value is sent as JSON null, which clears the field. Arrays replace the whole list.
nonisolated enum DetailPatch: Encodable, Equatable, Sendable {
    case relationshipGoal(String?)
    case heightCm(Int?)
    case jobTitle(String?)
    case education(String?)
    case hometown(String?)
    case area(String?)
    case languages([String])
    case religion(String?)
    case drinking(String?)
    case smoking(String?)
    case hasChildren(String?)
    case familyPlans(String?)
    case interests([String])
    case prompts([PromptAnswer])

    private struct Key: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init(_ string: String) { stringValue = string }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: Key.self)
        switch self {
        case .relationshipGoal(let v): try c.encode(v, forKey: Key("relationshipGoal"))
        case .heightCm(let v): try c.encode(v, forKey: Key("heightCm"))
        case .jobTitle(let v): try c.encode(v, forKey: Key("jobTitle"))
        case .education(let v): try c.encode(v, forKey: Key("education"))
        case .hometown(let v): try c.encode(v, forKey: Key("hometown"))
        case .area(let v): try c.encode(v, forKey: Key("area"))
        case .languages(let v): try c.encode(v, forKey: Key("languages"))
        case .religion(let v): try c.encode(v, forKey: Key("religion"))
        case .drinking(let v): try c.encode(v, forKey: Key("drinking"))
        case .smoking(let v): try c.encode(v, forKey: Key("smoking"))
        case .hasChildren(let v): try c.encode(v, forKey: Key("hasChildren"))
        case .familyPlans(let v): try c.encode(v, forKey: Key("familyPlans"))
        case .interests(let v): try c.encode(v, forKey: Key("interests"))
        case .prompts(let v): try c.encode(v, forKey: Key("prompts"))
        }
    }

    /// The edit-sheet section a save failure shows under.
    var section: DetailSection {
        switch self {
        case .relationshipGoal: .lookingFor
        case .prompts: .prompts
        case .interests: .interests
        case .area, .heightCm, .jobTitle, .education, .hometown, .languages, .religion: .basics
        case .drinking, .smoking, .hasChildren, .familyPlans: .habits
        }
    }
}

/// Sections of the detail form (after Bio).
nonisolated enum DetailSection: Hashable, Sendable {
    case lookingFor, prompts, interests, basics, habits
}
