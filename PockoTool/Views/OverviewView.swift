import SwiftUI
import UniformTypeIdentifiers

/// The booklet at a glance: its 8 leaves in reading order, with the Pocko-wide settings alongside.
struct OverviewView: View {
    @Environment(LibraryStore.self) private var store
    @State var pocko: Pocko
    @State private var editing: Int?
    @State private var showingPreview = false
    @State private var fillingFromFiles = false

    var body: some View {
        EditorLayout {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 130, maximum: 180), spacing: 24)], spacing: 22) {
                    Button { showingPreview = true } label: { leaf(-1, caption: "Title page", number: nil) }
                        .buttonStyle(.plain)
                    ForEach(pocko.sheets.indices, id: \.self) { i in
                        Button { editing = i } label: { leaf(i, caption: pocko.sheets[i].name, number: i + 1) }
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
            inspector
        }
        .navigationTitle(pocko.title)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Fill from Files…") { fillingFromFiles = true }
                    .disabled(pocko.filledCount == pocko.sheets.count)
                Button { showingPreview = true } label: { Label("Print Preview", systemImage: "printer") }
            }
        }
        .navigationDestination(item: $editing) { SheetEditorView(pocko: $pocko, index: $0) }
        .navigationDestination(isPresented: $showingPreview) { PrintPreviewView(pocko: pocko) }
        .fileImporter(isPresented: $fillingFromFiles, allowedContentTypes: [.image], allowsMultipleSelection: true) { result in
            guard case .success(let urls) = result else { return }
            fillEmptySheets(with: urls.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending })
        }
        .onChange(of: pocko) { store.save(pocko) }
    }

    private func leaf(_ index: Int, caption: String, number: Int?) -> some View {
        VStack(spacing: 6) {
            UnitCanvas(size: FlipperRenderer.leaf) { store.renderer(for: pocko).drawLeaf(index, in: $0) }
                .paperCard()
            HStack {
                Text(caption).font(.subheadline.weight(.semibold)).lineLimit(1)
                Spacer()
                if let number { Text("\(number)").font(.caption).foregroundStyle(.secondary) }
            }
        }
    }

    private var inspector: some View {
        Form {
            Section("Title page") {
                TextField("Title", text: $pocko.title)
                TextField("Subtitle", text: $pocko.subtitle, axis: .vertical).lineLimit(2...3)
            }
            Section("Spine") {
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
                TextField("Spine text", text: $pocko.spine.text)
            }
            Section("Sheets") {
                LabeledContent("Name pattern") {
                    TextField("Night", text: $pocko.namePrefix).multilineTextAlignment(.trailing)
                        .onChange(of: pocko.namePrefix) { pocko.applyNamePrefix() }
                }
                Picker("Theme", selection: $pocko.theme) {
                    ForEach(ThemeID.allCases) { Text($0.label).tag($0) }
                }
                LabeledContent("Version stamp") {
                    TextField("v01-01-2027", text: $pocko.version).multilineTextAlignment(.trailing)
                }
            }
        }
        .formStyle(.grouped)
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
