import Foundation

enum FormatID: String, Codable { case flipper, booklet }

enum ThemeID: String, Codable, CaseIterable, Identifiable {
    case flippin, plain
    var id: Self { self }
    var label: String { self == .flippin ? "Flippin" : "Plain" }
}

enum SpinePattern: String, Codable, CaseIterable, Identifiable {
    case waves, zig, dots, stripes, checks, scales
    var id: Self { self }
}

enum ArtFit: String, Codable, CaseIterable { case fit, fill }
enum LabelSide: String, Codable, CaseIterable { case left, right }
enum BackStyle: String, Codable, CaseIterable {
    case dots, lines, blank
    var label: String { ["dots": "Dot grid", "lines": "Lined", "blank": "Blank"][rawValue]! }
}

/// How a spine image is placed along the band.
enum SpineImageLayout: String, Codable, CaseIterable {
    /// The whole image repeats on every leaf's spine.
    case perLeaf
    /// One image runs across all four columns of the sheet, a quarter on each leaf.
    case acrossSheet
    var label: String { self == .perLeaf ? "Each leaf" : "Across sheet" }
}

struct Spine: Codable, Equatable {
    var pattern: SpinePattern = .waves
    var colorHex = "2B2F7A"
    var text: String
    /// File name inside the Pocko's package folder. When set, it replaces the pattern.
    var imageFile: String?
    var imageLayout: SpineImageLayout = .perLeaf
    static let palette = ["2B2F7A", "A3341F", "1F6F4A", "8A5A00", "6B2A7A", "1D1D1F"]

    enum CodingKeys: String, CodingKey { case pattern, colorHex, text, imageFile, imageLayout }
}

extension Spine {
    /// Tolerates Pockos saved before spine images existed.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        pattern = try c.decodeIfPresent(SpinePattern.self, forKey: .pattern) ?? .waves
        colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? "2B2F7A"
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        imageFile = try c.decodeIfPresent(String.self, forKey: .imageFile)
        imageLayout = try c.decodeIfPresent(SpineImageLayout.self, forKey: .imageLayout) ?? .perLeaf
    }
}

/// One content leaf of a Flipper: a front (art under the theme overlay) and its back sheet.
struct Sheet: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    /// File name inside the Pocko's package folder.
    var artFile: String?
    var fit: ArtFit = .fit
    var zoom: Double = 1
    var labelSide: LabelSide = .left
    var back: BackStyle = .dots
}

struct Pocko: Codable, Equatable, Identifiable {
    var id = UUID()
    var format: FormatID = .flipper
    var theme: ThemeID = .flippin
    var title: String
    var subtitle: String
    var spine: Spine
    var namePrefix: String
    var version: String
    /// Template graphic drawn over the art on every front. Replaces the theme's built-in overlay.
    var overlayFile: String?
    /// Graphic for every back sheet. Replaces the per-sheet dot grid / lined / blank choice.
    var backFile: String?
    var sheets: [Sheet]
    var modified = Date()

    static let numberWords = ["One", "Two", "Three", "Four", "Five", "Six", "Seven"]

    static func new(title: String, subtitle: String, theme: ThemeID, prefix: String = "Page", spine: Spine? = nil) -> Pocko {
        let stamp = Date().formatted(.dateTime.month(.twoDigits).day(.twoDigits).year()).replacingOccurrences(of: "/", with: "-")
        return Pocko(
            theme: theme, title: title, subtitle: subtitle,
            spine: spine ?? Spine(text: title.split(separator: " ").last.map(String.init) ?? title),
            namePrefix: prefix, version: "v" + stamp,
            sheets: numberWords.map { Sheet(name: "\(prefix) \($0)") })
    }

    /// Rename every sheet from the prefix: "Night" gives "Night One" … "Night Seven".
    mutating func applyNamePrefix() {
        for i in sheets.indices {
            sheets[i].name = "\(namePrefix) \(Self.numberWords[i])".trimmingCharacters(in: .whitespaces)
        }
    }

    var filledCount: Int { sheets.filter { $0.artFile != nil }.count }
}
