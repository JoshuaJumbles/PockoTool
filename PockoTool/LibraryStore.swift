import CoreGraphics
import Foundation
import ImageIO
import Observation

/// The library of Pockos. Each one is a self-contained package folder in Documents/Pockos:
/// `<id>.pocko/pocko.json` plus a copy of every art file it uses.
@Observable
final class LibraryStore {
    private(set) var pockos: [Pocko] = []

    @ObservationIgnored private let root: URL
    @ObservationIgnored private var imageCache: [String: CGImage] = [:]
    @ObservationIgnored private let fm = FileManager.default

    init() {
        root = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Pockos", isDirectory: true)
        try? fm.createDirectory(at: root, withIntermediateDirectories: true)
        load()
    }

    func folder(for id: UUID) -> URL { root.appendingPathComponent("\(id.uuidString).pocko", isDirectory: true) }

    private func load() {
        let decoder = JSONDecoder()
        let folders = (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        pockos = folders.filter { $0.pathExtension == "pocko" }
            .compactMap { try? decoder.decode(Pocko.self, from: Data(contentsOf: $0.appendingPathComponent("pocko.json"))) }
            .sorted { $0.modified > $1.modified }
    }

    private func write(_ pocko: Pocko) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? fm.createDirectory(at: folder(for: pocko.id), withIntermediateDirectories: true)
        try? encoder.encode(pocko).write(to: folder(for: pocko.id).appendingPathComponent("pocko.json"), options: .atomic)
    }

    func pocko(_ id: UUID) -> Pocko? { pockos.first { $0.id == id } }

    func save(_ pocko: Pocko) {
        var saved = pocko
        saved.modified = Date()
        if let i = pockos.firstIndex(where: { $0.id == pocko.id }) { pockos[i] = saved } else { pockos.insert(saved, at: 0) }
        write(saved)
    }

    @discardableResult
    func create(format: FormatID, title: String, subtitle: String, theme: ThemeID) -> Pocko {
        let pocko = Pocko.new(format: format, title: title.isEmpty ? "Untitled Pocko" : title, subtitle: subtitle, theme: theme)
        save(pocko)
        return pocko
    }

    /// Copies the whole package, art included, so the copy can be edited independently.
    func duplicate(_ pocko: Pocko) {
        var copy = pocko
        copy.id = UUID()
        copy.title += " copy"
        try? fm.copyItem(at: folder(for: pocko.id), to: folder(for: copy.id))
        save(copy)
    }

    func delete(_ pocko: Pocko) {
        try? fm.removeItem(at: folder(for: pocko.id))
        pockos.removeAll { $0.id == pocko.id }
    }

    /// Copies a picked file into the package and returns its name there.
    func importArt(from url: URL, into id: UUID) -> String? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let ext = url.pathExtension.isEmpty ? "png" : url.pathExtension
        let name = "\(url.deletingPathExtension().lastPathComponent)-\(UUID().uuidString.prefix(6)).\(ext)"
        do {
            try fm.createDirectory(at: folder(for: id), withIntermediateDirectories: true)
            try fm.copyItem(at: url, to: folder(for: id).appendingPathComponent(name))
            return name
        } catch {
            return nil
        }
    }

    func image(_ file: String, in id: UUID) -> CGImage? {
        let url = folder(for: id).appendingPathComponent(file)
        if let cached = imageCache[url.path] { return cached }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        imageCache[url.path] = image
        return image
    }

    func renderer(for pocko: Pocko) -> FlipperRenderer {
        FlipperRenderer(pocko: pocko) { [weak self] in self?.image($0, in: pocko.id) }
    }

    func bookletRenderer(for pocko: Pocko) -> BookletRenderer {
        BookletRenderer(pocko: pocko) { [weak self] in self?.image($0, in: pocko.id) }
    }

    /// Writes the print PDF to a temporary file named after the Pocko, ready to share or print.
    func exportPDF(_ pocko: Pocko) -> URL? {
        let safe = pocko.title.replacingOccurrences(of: "/", with: "-")
        let url = fm.temporaryDirectory.appendingPathComponent("\(safe.isEmpty ? "Pocko" : safe).pdf")
        do {
            let data = pocko.format == .booklet ? bookletRenderer(for: pocko).pdfData() : renderer(for: pocko).pdfData()
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }
}
