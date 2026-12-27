import SwiftUI

/// Shows renderer output at any size: `size` is the drawing's own unit space (1/100 inch).
struct UnitCanvas: View {
    let size: CGSize
    let draw: (CGContext) -> Void

    var body: some View {
        Canvas { context, canvasSize in
            context.withCGContext { cg in
                cg.scaleBy(x: canvasSize.width / size.width, y: canvasSize.height / size.height)
                draw(cg)
            }
        }
        .aspectRatio(size.width / size.height, contentMode: .fit)
    }
}

extension View {
    /// Paper look for a card or sheet preview.
    func paperCard() -> some View {
        background(.white)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .shadow(color: .black.opacity(0.18), radius: 5, y: 2)
    }
}

/// A labelled multi-line text box. Return adds a line, which a TextField does not reliably do.
struct MultilineField: View {
    let title: String
    @Binding var text: String
    var lines = 2

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            TextEditor(text: $text)
                .frame(minHeight: CGFloat(lines) * 24 + 12)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, -5)
                .accessibilityLabel(title)
        }
    }
}

extension Color {
    init(hex: String) { self.init(cgColor: Draw.color(hex: hex)) }
    static let canvasBackground = Color.gray.opacity(0.12)
}

/// Main content beside an inspector on iPad and Mac; stacked on iPhone.
struct EditorLayout<Main: View, Inspector: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @ViewBuilder var main: Main
    @ViewBuilder var inspector: Inspector

    var body: some View {
        if sizeClass == .compact {
            VStack(spacing: 0) {
                main.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.canvasBackground)
                Divider()
                inspector.frame(maxHeight: .infinity)
            }
        } else {
            HStack(spacing: 0) {
                main.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.canvasBackground)
                Divider()
                inspector.frame(width: 340)
            }
        }
    }
}
