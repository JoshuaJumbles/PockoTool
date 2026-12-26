import CoreGraphics
import Foundation

/// Draws the Flipper format: 8 leaves bound along a top spine, on one landscape Letter sheet.
///
/// Units are 1/100 inch: a card is 250 x 350 (2.5 x 3.5 in), the sheet is 1100 x 850.
/// The same drawing code feeds the on-screen previews and the print PDF.
struct FlipperRenderer {
    static let card = CGSize(width: 250, height: 350)
    static let spineHeight: CGFloat = 75
    static let sheet = CGSize(width: 1100, height: 850)
    /// A leaf as it sits in the bound booklet: a strip of spine above the face.
    static let leaf = CGSize(width: 250, height: 390)

    enum Side: String, CaseIterable, Identifiable {
        case a = "Side A", b = "Side B"
        var id: Self { self }
    }

    let pocko: Pocko
    /// Looks up a sheet's art by file name.
    let art: (String) -> CGImage?

    private var cardRect: CGRect { CGRect(origin: .zero, size: Self.card) }

    // MARK: Faces

    func drawFront(_ index: Int, in ctx: CGContext) {
        let sheet = pocko.sheets[index]
        ctx.setFillColor(Draw.paper)
        ctx.fill(cardRect)

        ctx.saveGState()
        ctx.clip(to: cardRect)
        if let file = sheet.artFile, let image = art(file) {
            let w = CGFloat(image.width), h = CGFloat(image.height)
            let sx = Self.card.width / w, sy = Self.card.height / h
            let k = (sheet.fit == .fit ? min(sx, sy) : max(sx, sy)) * sheet.zoom
            let size = CGSize(width: w * k, height: h * k)
            Draw.image(image, in: ctx, rect: CGRect(x: (Self.card.width - size.width) / 2, y: (Self.card.height - size.height) / 2, width: size.width, height: size.height))
        } else {
            ctx.setStrokeColor(Draw.faint)
            ctx.setLineWidth(2)
            ctx.setLineDash(phase: 0, lengths: [7, 6])
            ctx.addPath(CGPath(roundedRect: CGRect(x: 22, y: 44, width: 206, height: 250), cornerWidth: 8, cornerHeight: 8, transform: nil))
            ctx.strokePath()
            Draw.text("Add art", in: ctx, at: CGPoint(x: 125, y: 174), font: Draw.plain, size: 14, align: .center, color: Draw.faint)
        }
        ctx.restoreGState()

        if let file = pocko.overlayFile, let overlay = art(file) {
            drawCovering(overlay, in: ctx)
        } else if pocko.theme == .flippin {
            drawScoreTrack(in: ctx)
        }
        let right = sheet.labelSide == .right
        Draw.text(sheet.name.uppercased(), in: ctx, at: CGPoint(x: right ? 240 : 10, y: 23), font: Draw.heavy, size: 15,
                  align: right ? .right : .left, halo: Draw.paper)
    }

    /// Scales an image to cover the whole card, centred and cropped to it.
    private func drawCovering(_ image: CGImage, in ctx: CGContext) {
        let w = CGFloat(image.width), h = CGFloat(image.height)
        let k = max(Self.card.width / w, Self.card.height / h)
        ctx.saveGState()
        ctx.clip(to: cardRect)
        Draw.image(image, in: ctx, rect: CGRect(x: (Self.card.width - w * k) / 2, y: (Self.card.height - h * k) / 2, width: w * k, height: h * k))
        ctx.restoreGState()
    }

    /// The Flippin theme's overlay: a HUMANS / DEMONS score track along the bottom of every front.
    private func drawScoreTrack(in ctx: CGContext) {
        ctx.setFillColor(Draw.paper)
        ctx.fill(CGRect(x: 0, y: 312, width: 250, height: 38))
        ctx.setStrokeColor(Draw.ink)
        ctx.setLineWidth(1.6)
        Draw.line(in: ctx, from: CGPoint(x: 0, y: 312), to: CGPoint(x: 250, y: 312))
        Draw.text("HUMANS", in: ctx, at: CGPoint(x: 10, y: 337), font: Draw.heavy, size: 15)
        Draw.text("DEMONS", in: ctx, at: CGPoint(x: 240, y: 337), font: Draw.heavy, size: 15, align: .right)
        for start in [CGFloat(72), 144] {
            for n in 0..<4 {
                ctx.addPath(CGPath(roundedRect: CGRect(x: start + CGFloat(n) * 9, y: 324, width: 6.5, height: 13), cornerWidth: 1.5, cornerHeight: 1.5, transform: nil))
            }
        }
        ctx.strokePath()
        ctx.setLineWidth(1.8)
        ctx.addLines(between: [CGPoint(x: 125, y: 312), CGPoint(x: 119, y: 321), CGPoint(x: 128, y: 329), CGPoint(x: 121, y: 338), CGPoint(x: 126, y: 350)])
        ctx.strokePath()
    }

    func drawBack(label: String, style: BackStyle, doubleBorder: Bool = false, in ctx: CGContext) {
        ctx.setFillColor(Draw.white)
        ctx.fill(cardRect)
        if let file = pocko.backFile, let image = art(file) {
            drawCovering(image, in: ctx)
            drawBackLabel(label, in: ctx, halo: true)
            return
        }
        switch style {
        case .dots:
            ctx.setFillColor(CGColor(red: 0.55, green: 0.55, blue: 0.6, alpha: 1))
            for row in 0..<22 {
                for col in 0..<18 {
                    ctx.fillEllipse(in: CGRect(x: 7 + CGFloat(col) * 13.9 - 0.9, y: 15 + CGFloat(row) * 13.9 - 0.9, width: 1.8, height: 1.8))
                }
            }
        case .lines:
            ctx.setStrokeColor(Draw.faint)
            ctx.setLineWidth(0.8)
            for row in 1...19 {
                Draw.line(in: ctx, from: CGPoint(x: 12, y: 8 + CGFloat(row) * 16), to: CGPoint(x: 238, y: 8 + CGFloat(row) * 16))
            }
        case .blank:
            break
        }
        if doubleBorder { drawInnerBorder(in: ctx) }
        drawBackLabel(label, in: ctx, halo: false)
    }

    private func drawBackLabel(_ label: String, in ctx: CGContext, halo: Bool) {
        Draw.text(label.uppercased(), in: ctx, at: CGPoint(x: 125, y: 335), font: Draw.plain, size: 13, align: .center,
                  color: CGColor(red: 0.33, green: 0.33, blue: 0.37, alpha: 1), tracking: 1, halo: halo ? Draw.white : nil)
    }

    func drawBack(_ index: Int, in ctx: CGContext) {
        drawBack(label: pocko.sheets[index].name, style: pocko.sheets[index].back, in: ctx)
    }

    func drawTitle(in ctx: CGContext) {
        ctx.setFillColor(Draw.white)
        ctx.fill(cardRect)
        drawInnerBorder(in: ctx)
        Draw.text(pocko.title.uppercased(), in: ctx, at: CGPoint(x: 125, y: 78), font: Draw.heavy, size: 21, align: .center)
        for (n, line) in pocko.subtitle.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            Draw.text(String(line), in: ctx, at: CGPoint(x: 125, y: 98 + CGFloat(n) * 17), font: Draw.medium, size: 13.5, align: .center)
        }
        guard pocko.theme == .flippin else { return }
        for (n, field) in ["TEAM:", "WEEK #:", "DATE:"].enumerated() {
            Draw.text(field, in: ctx, at: CGPoint(x: 22, y: 178 + CGFloat(n) * 50), font: Draw.plain, size: 13)
        }
    }

    private func drawInnerBorder(in ctx: CGContext) {
        ctx.setStrokeColor(Draw.ink)
        ctx.setLineWidth(1.2)
        ctx.stroke(cardRect.insetBy(dx: 6, dy: 6))
    }

    // MARK: Spine

    /// `column` is the leaf's column on the sheet (0–3); it picks the slice of an across-sheet image.
    func drawSpine(in ctx: CGContext, size: CGSize = CGSize(width: card.width, height: spineHeight), text: Bool = true, column: Int = 0) {
        let rect = CGRect(origin: .zero, size: size)
        ctx.saveGState()
        ctx.clip(to: rect)
        ctx.setFillColor(Draw.white)
        ctx.fill(rect)
        if let file = pocko.spine.imageFile, let image = art(file) {
            drawSpineImage(image, in: ctx, size: size, column: column)
        } else {
            drawSpinePattern(in: ctx, size: size)
        }
        if text {
            Draw.text(pocko.spine.text.uppercased(), in: ctx, at: CGPoint(x: size.width / 2, y: size.height - 12), font: Draw.plain, size: 17,
                      align: .center, tracking: 9, halo: Draw.white, haloWidth: 5)
        }
        ctx.restoreGState()
    }

    /// Scales the image to cover its band (one leaf, or all four), centred, and lets the clip crop the rest.
    private func drawSpineImage(_ image: CGImage, in ctx: CGContext, size: CGSize, column: Int) {
        let across = pocko.spine.imageLayout == .acrossSheet
        let band = CGSize(width: size.width * (across ? 4 : 1), height: size.height)
        let w = CGFloat(image.width), h = CGFloat(image.height)
        let k = max(band.width / w, band.height / h)
        let x = (band.width - w * k) / 2 - (across ? CGFloat(column) * size.width : 0)
        Draw.image(image, in: ctx, rect: CGRect(x: x, y: (band.height - h * k) / 2, width: w * k, height: h * k))
    }

    private func drawSpinePattern(in ctx: CGContext, size: CGSize) {
        let color = Draw.color(hex: pocko.spine.colorHex)
        ctx.setFillColor(color)
        ctx.setStrokeColor(color)
        ctx.setLineWidth(2)
        let cols = Int(size.width / 7) + 4, rows = Int(size.height / 7) + 4

        switch pocko.spine.pattern {
        case .waves:
            for gx in 0...cols / 2 {
                for gy in 0...rows / 2 where (gx + gy) % 2 == 1 {
                    for r in [CGFloat(16), 11, 6] {
                        ctx.strokeEllipse(in: CGRect(x: CGFloat(gx) * 18 - r, y: CGFloat(gy) * 18 - r, width: r * 2, height: r * 2))
                    }
                }
            }
        case .zig:
            for row in -1...rows {
                let y = CGFloat(row) * 8
                ctx.addLines(between: (0...cols).map { CGPoint(x: CGFloat($0) * 12, y: y + ($0 % 2 == 0 ? 10 : 0)) })
            }
            ctx.strokePath()
        case .dots:
            for gx in 0...cols / 2 {
                for gy in 0...rows / 2 {
                    ctx.fillEllipse(in: CGRect(x: 3.6 + CGFloat(gx) * 14, y: 3.6 + CGFloat(gy) * 14, width: 6.8, height: 6.8))
                }
            }
        case .stripes:
            ctx.setLineWidth(4.5)
            var x = -size.height
            while x < size.width {
                Draw.line(in: ctx, from: CGPoint(x: x, y: size.height), to: CGPoint(x: x + size.height, y: 0))
                x += 14
            }
        case .checks:
            for gx in 0...cols {
                for gy in 0...rows where (gx + gy) % 2 == 0 {
                    ctx.fill(CGRect(x: CGFloat(gx) * 10, y: CGFloat(gy) * 10, width: 10, height: 10))
                }
            }
        case .scales:
            for row in 0...rows {
                let offset: CGFloat = row % 2 == 0 ? 0 : 14
                for gx in -1...cols / 4 {
                    ctx.addArc(center: CGPoint(x: CGFloat(gx) * 28 + 14 + offset, y: CGFloat(row) * 7 + 14), radius: 14, startAngle: .pi, endAngle: 0, clockwise: false)
                    ctx.strokePath()
                }
            }
        }
    }

    /// Index -1 is the title page.
    func drawLeaf(_ index: Int, in ctx: CGContext) {
        // The column this leaf's front occupies on the sheet, so an across-sheet spine shows the right slice.
        let column = index < 0 ? 0 : index < 3 ? index + 1 : 6 - index
        drawSpine(in: ctx, size: CGSize(width: 250, height: 40), text: false, column: column)
        ctx.saveGState()
        ctx.translateBy(x: 0, y: 40)
        if index < 0 { drawTitle(in: ctx) } else { drawFront(index, in: ctx) }
        ctx.restoreGState()
        ctx.setStrokeColor(Draw.ink)
        ctx.setLineWidth(2)
        Draw.line(in: ctx, from: CGPoint(x: 0, y: 40), to: CGPoint(x: 250, y: 40))
    }

    // MARK: Imposed sheet

    /// Side A: bottom = title, 1, 2, 3; top (rotated 180°) = back cover, backs of 6, 5, 4.
    /// Side B: bottom = 7, 6, 5, 4;    top (rotated 180°) = title back, backs of 1, 2, 3.
    /// Printed double sided and flipped on the long edge, each front lands on its own back.
    func drawSheet(_ side: Side, guides: Bool, in ctx: CGContext) {
        let x0: CGFloat = 50, y0: CGFloat = 37.5
        let cw = Self.card.width, ch = Self.card.height, sh = Self.spineHeight
        ctx.setFillColor(Draw.white)
        ctx.fill(CGRect(origin: .zero, size: Self.sheet))

        let bottom: [(CGContext) -> Void] = side == .a
            ? [{ drawTitle(in: $0) }] + [0, 1, 2].map { i in { drawFront(i, in: $0) } }
            : [6, 5, 4, 3].map { i in { drawFront(i, in: $0) } }
        let top: [(CGContext) -> Void] = side == .a
            ? [{ drawBack(label: pocko.version, style: .dots, doubleBorder: true, in: $0) }] + [5, 4, 3].map { i in { drawBack(i, in: $0) } }
            : [{ drawBack(label: "", style: .dots, doubleBorder: true, in: $0) }] + [0, 1, 2].map { i in { drawBack(i, in: $0) } }

        for col in 0..<4 {
            let x = x0 + CGFloat(col) * cw
            ctx.saveGState()
            ctx.translateBy(x: x + cw, y: y0 + ch)
            ctx.rotate(by: .pi)
            top[col](ctx)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.translateBy(x: x, y: y0 + ch)
            drawSpine(in: ctx, column: col)
            ctx.restoreGState()

            ctx.saveGState()
            ctx.translateBy(x: x, y: y0 + ch + sh)
            bottom[col](ctx)
            ctx.restoreGState()
        }

        ctx.setStrokeColor(Draw.ink)
        ctx.setLineWidth(5)
        let block = CGRect(x: x0, y: y0, width: 4 * cw, height: 2 * ch + sh)
        ctx.stroke(block)
        Draw.line(in: ctx, from: CGPoint(x: x0, y: y0 + ch), to: CGPoint(x: block.maxX, y: y0 + ch))
        Draw.line(in: ctx, from: CGPoint(x: x0, y: y0 + ch + sh), to: CGPoint(x: block.maxX, y: y0 + ch + sh))
        for col in 1..<4 {
            Draw.line(in: ctx, from: CGPoint(x: x0 + CGFloat(col) * cw, y: y0), to: CGPoint(x: x0 + CGFloat(col) * cw, y: block.maxY))
        }

        guard guides else { return }
        ctx.setLineWidth(2.5)
        ctx.setLineDash(phase: 0, lengths: [10, 8])
        ctx.setStrokeColor(CGColor(red: 0.88, green: 0.11, blue: 0.45, alpha: 1))
        for col in 1..<4 {
            Draw.line(in: ctx, from: CGPoint(x: x0 + CGFloat(col) * cw, y: 0), to: CGPoint(x: x0 + CGFloat(col) * cw, y: Self.sheet.height))
        }
        ctx.setStrokeColor(CGColor(red: 0.03, green: 0.57, blue: 0.70, alpha: 1))
        Draw.line(in: ctx, from: CGPoint(x: 0, y: y0 + ch + sh / 2), to: CGPoint(x: Self.sheet.width, y: y0 + ch + sh / 2))
        ctx.setLineDash(phase: 0, lengths: [])
    }

    // MARK: PDF

    /// Two landscape Letter pages, Side A then Side B, without guides.
    func pdfData() -> Data {
        let data = NSMutableData()
        var box = CGRect(x: 0, y: 0, width: 792, height: 612)
        guard let consumer = CGDataConsumer(data: data as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &box, nil) else { return Data() }
        for side in Side.allCases {
            ctx.beginPDFPage(nil)
            ctx.saveGState()
            ctx.translateBy(x: 0, y: box.height)
            ctx.scaleBy(x: 0.72, y: -0.72)
            drawSheet(side, guides: false, in: ctx)
            ctx.restoreGState()
            ctx.endPDFPage()
        }
        ctx.closePDF()
        return data as Data
    }
}
