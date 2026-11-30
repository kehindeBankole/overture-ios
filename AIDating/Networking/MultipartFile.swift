import Foundation

/// One file for a `multipart/form-data` upload.
nonisolated struct MultipartFile: Sendable {
    let field: String
    let fileName: String
    let mimeType: String
    let data: Data

    /// The request body and its Content-Type (with the boundary).
    func encoded(boundary: String = "Boundary-\(UUID().uuidString)") -> (body: Data, contentType: String) {
        var body = Data()
        body.append(Data("--\(boundary)\r\n".utf8))
        body.append(Data("Content-Disposition: form-data; name=\"\(field)\"; filename=\"\(fileName)\"\r\n".utf8))
        body.append(Data("Content-Type: \(mimeType)\r\n\r\n".utf8))
        body.append(data)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        return (body, "multipart/form-data; boundary=\(boundary)")
    }
}
