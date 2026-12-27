import SwiftUI
import UniformTypeIdentifiers

/// Edits one Booklet spread: the text page on the left and the art page on the right.
struct SpreadEditorView: View {
    @Environment(LibraryStore.self) private var store
    @Binding var pocko: Pocko
    @State var index: Int
    @State private var pickingArt = false

    private var sheet: Binding<Sheet> { $pocko.sheets[index] }
    private var text: Binding<String> {
        Binding(get: { pocko.sheets[index].text ?? "" }, set: { pocko.sheets[index].text = $0 })
    }

    var body: some View {
        EditorLayout {
            VStack(spacing: 8) {
                UnitCanvas(size: BookletRenderer.spread) { store.bookletRenderer(for: pocko).drawSpread(index, in: $0) }
                    .paperCard()
                Text("Pages \(2 * index + 2) and \(2 * index + 3) · each 2.125 × 3.67 in").font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: 600)
            .padding(28)
            .frame(maxHeight: .infinity, alignment: .top)
        } inspector: {
            Form {
                Section("Text page") {
                    MultilineField(title: "Text", text: text, lines: 4)
                }
                Section("Art page") {
                    if let file = pocko.sheets[index].artFile {
                        LabeledContent {
                            Button("Remove", role: .destructive) { sheet.wrappedValue.artFile = nil }
                        } label: {
                            Label(file, systemImage: "photo").lineLimit(1).truncationMode(.middle)
                        }
                    }
                    Button(pocko.sheets[index].artFile == nil ? "Choose Art…" : "Replace Art…") { pickingArt = true }
                    Picker("Scale", selection: sheet.fit) {
                        Text("Fit").tag(ArtFit.fit)
                        Text("Fill").tag(ArtFit.fill)
                    }
                    .pickerStyle(.segmented)
                    LabeledContent("Zoom") { Slider(value: sheet.zoom, in: 0.5...2) }
                }
                Section {
                    Button("Use This Text on All Spreads") {
                        for i in pocko.sheets.indices { pocko.sheets[i].text = pocko.sheets[index].text }
                    }
                    Button("Use This Art on All Spreads") {
                        let source = pocko.sheets[index]
                        for i in pocko.sheets.indices {
                            pocko.sheets[i].artFile = source.artFile
                            pocko.sheets[i].fit = source.fit
                            pocko.sheets[i].zoom = source.zoom
                        }
                    }
                    .disabled(pocko.sheets[index].artFile == nil)
                } header: {
                    Text("Repeat")
                } footer: {
                    Text("For fill-in booklets where every spread is the same.")
                }
            }
            .formStyle(.grouped)
        }
        .navigationTitle(pocko.sheets[index].name)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button { index -= 1 } label: { Label("Previous spread", systemImage: "chevron.left") }.disabled(index == 0)
                Text("\(index + 1) of \(pocko.sheets.count)").font(.subheadline).foregroundStyle(.secondary)
                Button { index += 1 } label: { Label("Next spread", systemImage: "chevron.right") }.disabled(index == pocko.sheets.count - 1)
            }
        }
        // Save from here too: the overview behind this screen doesn't see changes until it is shown again.
        .onChange(of: pocko) { store.save(pocko) }
        .fileImporter(isPresented: $pickingArt, allowedContentTypes: [.image]) { result in
            if case .success(let url) = result, let name = store.importArt(from: url, into: pocko.id) {
                sheet.wrappedValue.artFile = name
            }
        }
    }
}
