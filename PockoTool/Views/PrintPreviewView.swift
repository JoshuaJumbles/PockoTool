import SwiftUI

/// The imposed print sheet exactly as it will come out of the printer, and the PDF export.
struct PrintPreviewView: View {
    @Environment(LibraryStore.self) private var store
    let pocko: Pocko
    @State private var side = PrintSide.a
    @State private var guides = true
    @State private var pdf: URL?

    var body: some View {
        VStack(spacing: 14) {
            Picker("Side", selection: $side) {
                ForEach(PrintSide.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 260)

            Group {
                if pocko.format == .booklet {
                    UnitCanvas(size: BookletRenderer.sheet) { store.bookletRenderer(for: pocko).drawSheet(side, guides: guides, in: $0) }
                } else {
                    UnitCanvas(size: FlipperRenderer.sheet) { store.renderer(for: pocko).drawSheet(side, guides: guides, in: $0) }
                }
            }
            .paperCard()
            .frame(maxWidth: 900)

            HStack(spacing: 18) {
                Text(pocko.format == .booklet
                     ? "Letter, portrait · print double sided, flip on long edge · cut into 6, fold, nest and staple"
                     : "Letter, landscape · print double sided, flip on long edge")
                if guides {
                    Label("Cut", systemImage: "scissors").foregroundStyle(.pink)
                    Label("Fold", systemImage: "arrow.up.and.down").foregroundStyle(.teal)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(22)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.canvasBackground)
        .navigationTitle("Print Preview")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Toggle(isOn: $guides) { Label("Guides", systemImage: "ruler") }
                if let pdf {
                    ShareLink(item: pdf) { Label("Export PDF", systemImage: "square.and.arrow.up") }
                }
            }
        }
        .task { pdf = store.exportPDF(pocko) }
    }
}
