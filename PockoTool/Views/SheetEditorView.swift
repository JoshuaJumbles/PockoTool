import SwiftUI
import UniformTypeIdentifiers

/// Edits one sheet: its art, its name label, and the back sheet behind it.
struct SheetEditorView: View {
    @Environment(LibraryStore.self) private var store
    @Binding var pocko: Pocko
    @State var index: Int
    @State private var pickingArt = false

    private var sheet: Binding<Sheet> { $pocko.sheets[index] }

    var body: some View {
        EditorLayout {
            HStack(alignment: .top, spacing: 30) {
                VStack(spacing: 8) {
                    UnitCanvas(size: FlipperRenderer.card) { store.renderer(for: pocko).drawFront(index, in: $0) }
                        .paperCard()
                    Text("Front · 2.5 × 3.5 in").font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: 400)
                VStack(spacing: 8) {
                    UnitCanvas(size: FlipperRenderer.card) { store.renderer(for: pocko).drawBack(index, in: $0) }
                        .paperCard()
                    Text("Back sheet").font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: 220)
                .padding(.top, 40)
            }
            .padding(28)
            .frame(maxHeight: .infinity, alignment: .top)
        } inspector: {
            Form {
                Section("Art") {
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
                Section("Label") {
                    TextField("Name", text: sheet.name)
                    Picker("Side", selection: sheet.labelSide) {
                        Text("Left").tag(LabelSide.left)
                        Text("Right").tag(LabelSide.right)
                    }
                    .pickerStyle(.segmented)
                }
                Section {
                    Picker("Back sheet", selection: sheet.back) {
                        ForEach(BackStyle.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .disabled(pocko.backFile != nil)
                } header: {
                    Text("Back sheet")
                } footer: {
                    Text(pocko.backFile == nil ? "The name also labels the back sheet." : "This Pocko uses its own back graphic on every back sheet. The name still labels it.")
                }
            }
            .formStyle(.grouped)
        }
        .navigationTitle(pocko.sheets[index].name)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button { index -= 1 } label: { Label("Previous sheet", systemImage: "chevron.left") }.disabled(index == 0)
                Text("\(index + 1) of \(pocko.sheets.count)").font(.subheadline).foregroundStyle(.secondary)
                Button { index += 1 } label: { Label("Next sheet", systemImage: "chevron.right") }.disabled(index == pocko.sheets.count - 1)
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
