/// One invalid field in a VALIDATION_FAILED error, e.g. path "displayName" or "interestedIn.1".
nonisolated struct APIFieldError: Decodable, Sendable, Equatable {
    let path: String
    let message: String
}
