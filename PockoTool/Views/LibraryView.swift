import SwiftUI

struct LibraryView: View {
    @Environment(LibraryStore.self) private var store
    @State private var path: [UUID] = []
    @State private var showingNew = false

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if store.pockos.isEmpty {
                    ContentUnavailableView {
                        Label("No Pockos yet", systemImage: "book.closed")
                    } description: {
                        Text("Start a new booklet, or add a sample to look around.")
                    } actions: {
                        Button("New Pocko") { showingNew = true }.buttonStyle(.borderedProminent)
                        Button("Add sample Pocko") { SampleData.addSample(to: store) }
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 200), spacing: 30, alignment: .top)], alignment: .leading, spacing: 30) {
                            ForEach(store.pockos) { pocko in
                                tile(pocko)
                            }
                        }
                        .padding(26)
                    }
                    .background(Color.canvasBackground)
                }
            }
            .navigationTitle("Pockos")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingNew = true } label: { Label("New Pocko", systemImage: "plus") }
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let pocko = store.pocko(id) {
                    OverviewView(pocko: pocko)
                } else {
                    ContentUnavailableView("This Pocko was deleted", systemImage: "trash")
                }
            }
            .sheet(isPresented: $showingNew) {
                NewPockoView { path.append($0.id) }
            }
        }
    }

    private func tile(_ pocko: Pocko) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            NavigationLink(value: pocko.id) {
                Group {
                    if pocko.format == .booklet {
                        UnitCanvas(size: BookletRenderer.page) { store.bookletRenderer(for: pocko).drawCover(in: $0) }
                    } else {
                        UnitCanvas(size: FlipperRenderer.leaf) { store.renderer(for: pocko).drawLeaf(-1, in: $0) }
                    }
                }
                .paperCard()
            }
            .buttonStyle(.plain)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pocko.title).font(.headline).lineLimit(1)
                    Text("\(pocko.format.label) · \(pocko.filledCount)/\(pocko.sheets.count) · \(pocko.modified.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 4)
                Menu {
                    actions(pocko)
                } label: {
                    Image(systemName: "ellipsis").padding(6).contentShape(Rectangle())
                }
                .accessibilityLabel("More for \(pocko.title)")
            }
        }
        .contextMenu { actions(pocko) }
    }

    @ViewBuilder
    private func actions(_ pocko: Pocko) -> some View {
        Button { path.append(pocko.id) } label: { Label("Open", systemImage: "book") }
        Button { store.duplicate(pocko) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
        Button(role: .destructive) { store.delete(pocko) } label: { Label("Delete", systemImage: "trash") }
    }
}

struct NewPockoView: View {
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var subtitle = ""
    @State private var format = FormatID.flipper
    @State private var theme = ThemeID.flippin
    var onCreate: (Pocko) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Format", selection: $format) {
                        ForEach(FormatID.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: format) { theme = format.themes[0] }
                } header: {
                    Text("Format")
                } footer: {
                    Text(format.blurb)
                }
                Section("Theme") {
                    Picker("Theme", selection: $theme) {
                        ForEach(format.themes) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Details") {
                    TextField("Title", text: $title).autocorrectionDisabled()
                    MultilineField(title: "Subtitle (two short lines)", text: $subtitle)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Pocko")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let pocko = store.create(format: format, title: title, subtitle: subtitle, theme: theme)
                        dismiss()
                        onCreate(pocko)
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 380)
        #endif
    }
}
