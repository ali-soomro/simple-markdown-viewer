import SwiftUI
import UniformTypeIdentifiers

final class MarkdownDocument: ReferenceFileDocument {
    typealias Snapshot = String

    static var readableContentTypes: [UTType] {
        var types: [UTType] = [.plainText]
        if let md = UTType("net.daringfireball.markdown") { types.append(md) }
        if let md = UTType(filenameExtension: "md") { types.append(md) }
        if let mdown = UTType(filenameExtension: "mdown") { types.append(mdown) }
        if let markdown = UTType(filenameExtension: "markdown") { types.append(markdown) }
        return types
    }

    @Published var text: String

    init() { self.text = "" }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let str = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
        else { throw CocoaError(.fileReadCorruptFile) }
        self.text = str
    }

    func snapshot(contentType: UTType) throws -> String { text }

    func fileWrapper(snapshot: String, configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(snapshot.utf8))
    }

    func reload(from url: URL) {
        guard let data = try? Data(contentsOf: url),
              let str = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1)
        else { return }
        if str != text { text = str }
    }
}
