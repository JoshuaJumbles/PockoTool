import SwiftUI
import UniformTypeIdentifiers

/// The Pocko at a glance: its leaves or spreads in reading order, with the Pocko-wide settings alongside.
struct OverviewView: View {
    @Environment(LibraryStore.self) private var store
    @State var pocko: Pocko
    @State private var editing: Int?
    @State private var showingPreview = false
    // One importer serves both jobs: SwiftUI only honours one fileImporter per screen.
    private enum ImportPurpose { case fillSheets, spine, overlay, back, cover, artBackground }
    @State private var importPurpose = ImportPurpose.fillSheets
    @State private var importing = false

    private var isBooklet: Bool { pocko.format == .booklet }

    var body: some View {
        EditorLayout {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: isBooklet ? 170 : 130, maximum: isBooklet ? 230 : 180), spacing: 24)], spacing: 22) {
                    Button { showingPreview = true } label: {
                        isBooklet ? tile(-1, caption: "Cover", number: "24 · 1") : tile(-1, caption: "Title page", number: nil)
                    }
                    .buttonStyle(.plain)
                    ForEach(pocko.sheets.indices, id: \.self) { i in
                        Button { editing = i } label: {
                            isBooklet ? tile(i, caption: spreadCaption(i), number: "\(2 * i + 2) · \(2 * i + 3)")
                                      : tile(i, caption: pocko.sheets[i].name, number: "\(i + 1)")
                        }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Move Earlier") { move(i, by: -1) }.disabled(i == 0)
                                Button("Move Later") { move(i, by: 1) }.disabled(i == pocko.sheets.count - 1)
                            }
                    }
                }
                .padding(24)
            }
        } inspector: {
            if isBooklet { bookletInspector } else { flipperInspector }
        }
        .navigationTitle(pocko.title)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Fill from Files…") { importPurpose = .fillSheets; importing = true }
                    .disabled(pocko.filledCount == pocko.sheets.count)
                Button { showingPreview = true } label: { Label("Print Preview", systemImage: "printer") }
            }
        }
        .navigationDestination(item: $editing) { index in
            if isBooklet { SpreadEditorView(pocko: $pocko, index: index) } else { SheetEditorView(pocko: $pocko, index: index) }
        }
        .navigationDestination(isPresented: $showingPreview) { PrintPreviewView(pocko: pocko) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.image], allowsMultipleSelection: importPurpose == .fillSheets) { result in
            guard case .success(let urls) = result else { return }
            switch importPurpose {
            case .fillSheets:
                fillEmptySheets(with: urls.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending })
            default:
                guard let url = urls.first, let name = store.importArt(from: url, into: pocko.id) else { return }
                switch importPurpose {
                case .spine: pocko.spine.imageFile = name
                case .overlay: pocko.overlayFile = name
                case .back: pocko.backFile = name
                case .cover: pocko.coverFile = name
                case .artBackground: pocko.artBackgroundFile = name
                case .fillSheets: break
                }
            }
        }
        .onChange(of: pocko) { store.save(pocko) }
    }

    /// One leaf (Flipper) or one spread (Booklet). Index -1 is the title page or the opened cover.
    private func tile(_ index: Int, caption: String, number: String?) -> some View {
        VStack(spacing: 6) {
            Group {
                if isBooklet {
                    UnitCanvas(size: BookletRenderer.spread) { store.bookletRenderer(for: pocko).drawSpread(index, in: $0) }
                } else {
                    UnitCanvas(size: FlipperRenderer.leaf) { store.renderer(for: pocko).drawLeaf(index, in: $0) }
                }
            }
            .paperCard()
            HStack {
                Text(caption).font(.subheadline.weight(.semibold)).lineLimit(1)
                Spacer()
                if let number { Text(number).font(.caption).foregroundStyle(.secondary) }
            }
        }
    }

    private func spreadCaption(_ index: Int) -> String {
        let first = (pocko.sheets[index].text ?? "").split(separator: "\n").first.map(String.init) ?? ""
        return first.isEmpty ? pocko.sheets[index].name : first
    }

    private var bookletInspector: some View {
        Form {
            Section("Cover") {
                TextField("Title", text: $pocko.title).autocorrectionDisabled()
                MultilineField(title: "Subtitle", text: $pocko.subtitle)
                graphicRows("Cover Image", file: pocko.coverFile, purpose: .cover) { pocko.coverFile = nil }
            }
            Section("Back cover") {
                MultilineField(title: "Credit", text: Binding(get: { pocko.backText ?? "" }, set: { pocko.backText = $0 }))
            }
            Section {
                Picker("Theme", selection: $pocko.theme) {
                    ForEach(FormatID.booklet.themes) { Text($0.label).tag($0) }
                }
                graphicRows("Art Page Background", file: pocko.artBackgroundFile, purpose: .artBackground) { pocko.artBackgroundFile = nil }
            } header: {
                Text("Art pages")
            } footer: {
                Text("The background sits behind the art on every art page and the back cover, in place of the theme's frame. Pages are 2.125 × 3.67 in; page numbers are added for you.")
            }
        }
        .formStyle(.grouped)
    }

    private var flipperInspector: some View {
        Form {
            Section("Title page") {
                TextField("Title", text: $pocko.title).autocorrectionDisabled()
                MultilineField(title: "Subtitle", text: $pocko.subtitle)
            }
            Section("Spine") {
                if let file = pocko.spine.imageFile {
                    Label(file, systemImage: "photo").lineLimit(1).truncationMode(.middle)
                    Picker("Image runs", selection: $pocko.spine.imageLayout) {
                        ForEach(SpineImageLayout.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } else {
                    Picker("Pattern", selection: $pocko.spine.pattern) {
                        ForEach(SpinePattern.allCases) { Text($0.rawValue.capitalized).tag($0) }
                    }
                    HStack(spacing: 10) {
                        ForEach(Spine.palette, id: \.self) { hex in
                            Button { pocko.spine.colorHex = hex } label: {
                                Circle().fill(Color(hex: hex)).frame(width: 26, height: 26)
                                    .overlay(Circle().stroke(Color.accentColor, lineWidth: pocko.spine.colorHex == hex ? 3 : 0).padding(-4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Spine colour \(hex)")
                        }
                    }
                    .padding(.vertical, 4)
                }
                Button(pocko.spine.imageFile == nil ? "Choose Spine Image…" : "Replace Spine Image…") { importPurpose = .spine; importing = true }
                if pocko.spine.imageFile != nil {
                    Button("Use a Pattern Instead", role: .destructive) { pocko.spine.imageFile = nil }
                }
                TextField("Spine text (optional)", text: $pocko.spine.text)
            }
            Section("Sheets") {
                LabeledContent("Name pattern") {
                    TextField("Night", text: $pocko.namePrefix).multilineTextAlignment(.trailing)
                        .onChange(of: pocko.namePrefix) { pocko.applyNamePrefix() }
                }
                Picker("Theme", selection: $pocko.theme) {
                    ForEach(FormatID.flipper.themes) { Text($0.label).tag($0) }
                }
                LabeledContent("Version stamp") {
                    TextField("v01-01-2027", text: $pocko.version).multilineTextAlignment(.trailing)
                }
            }
            Section {
                graphicRows("Front Template", file: pocko.overlayFile, purpose: .overlay) { pocko.overlayFile = nil }
            } header: {
                Text("Front template")
            } footer: {
                Text("Drawn over the art on every front, in place of the theme's own overlay. Use a transparent PNG at 2.5 × 3.5 in.")
            }
            Section {
                graphicRows("Back Graphic", file: pocko.backFile, purpose: .back) { pocko.backFile = nil }
            } header: {
                Text("Back sheets")
            } footer: {
                Text("Used on every back sheet, in place of the dot grid.")
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder
    private func graphicRows(_ title: String, file: String?, purpose: ImportPurpose, clear: @escaping () -> Void) -> some View {
        if let file {
            Label(file, systemImage: "photo").lineLimit(1).truncationMode(.middle)
        }
        Button(file == nil ? "Choose \(title)…" : "Replace \(title)…") { importPurpose = purpose; importing = true }
        if file != nil {
            Button("Remove \(title)", role: .destructive, action: clear)
        }
    }

    private func move(_ index: Int, by offset: Int) {
        pocko.sheets.swapAt(index, index + offset)
    }

    private func fillEmptySheets(with urls: [URL]) {
        var remaining = urls[...]
        for i in pocko.sheets.indices where pocko.sheets[i].artFile == nil {
            guard let url = remaining.popFirst() else { break }
            pocko.sheets[i].artFile = store.importArt(from: url, into: pocko.id)
        }
    }
}
