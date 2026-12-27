import CoreGraphics
import Foundation

/// Draws the Booklet format: a 24-page side-fold booklet on one portrait Letter sheet.
///
/// Each page is a quarter-width, third-height panel (212.5 x 366.67 units; 2.125 x 3.67 in).
/// Page 1 is the cover and 24 the back cover. The 11 spreads between them are a text page
/// (even, left) facing an art page (odd, right).
struct BookletRenderer {
    static let page = CGSize(width: 212.5, height: 1100.0 / 3)
    static let spread = CGSize(width: 425, height: 1100.0 / 3)
    static let sheet = CGSize(width: 850, height: 1100)

    /// Saddle-stitch layout, 4 x 3 pages per side. Flipped on the long edge, each folded
    /// piece backs onto its partner: (2, 23) behind (24, 1), (4, 21) behind (22, 3), and so on.
    static func layout(_ side: PrintSide) -> [[Int]] {
        side == .a ? [[2, 23, 4, 21], [6, 19, 8, 17], [10, 15, 12, 13]]
                   : [[22, 3, 24, 1], [18, 7, 20, 5], [14, 11, 16, 9]]
    }

    let pocko: Pocko
    let art: (String) -> CGImage?

    private var rect: CGRect { CGRect(origin: .zero, size: Self.page) }
    private var width: CGFloat { Self.page.width }
    private var height: CGFloat { Self.page.height }

    // MARK: Pages

    func drawPage(_ number: Int, in ctx: CGContext) {
        switch number {
        case 1: drawCover(in: ctx)
        case 24: drawBackCover(in: ctx)
        default: number % 2 == 0 ? drawText((number - 2) / 2, in: ctx) : drawArt((number - 3) / 2, in: ctx)
        }
    }

    func drawText(_ index: Int, in ctx: CGContext) {
        ctx.setFillColor(Draw.white)
        ctx.fill(rect)
        let lines = (pocko.sheets[index].text ?? "").split(separator: "\n", omittingEmptySubsequences: false)
        for (n, line) in lines.enumerated() {
            Draw.text(String(line), in: ctx, at: CGPoint(x: 13, y: 34 + CGFloat(n) * 26), font: Draw.plain, size: 21)
        }
        Draw.text("\(2 * index + 2)", in: ctx, at: CGPoint(x: 13, y: height - 16), font: Draw.plain, size: 12)
    }

    func drawArt(_ index: Int, in ctx: CGContext) {
        let sheet = pocko.sheets[index]
        drawArtBackground(in: ctx)
        if let file = sheet.artFile, let image = art(file) {
            Draw.image(image, in: ctx, placedIn: rect, fill: sheet.fit == .fill, zoom: sheet.zoom)
        } else {
            ctx.setStrokeColor(Draw.faint)
            ctx.setLineWidth(2)
            ctx.setLineDash(phase: 0, lengths: [7, 6])
            ctx.addPath(CGPath(roundedRect: rect.insetBy(dx: 28, dy: 62), cornerWidth: 8, cornerHeight: 8, transform: nil))
            ctx.strokePath()
            ctx.setLineDash(phase: 0, lengths: [])
            Draw.text("Add art", in: ctx, at: CGPoint(x: width / 2, y: height / 2 + 5), font: Draw.plain, size: 14, align: .center, color: Draw.faint)
        }
        Draw.text("\(2 * index + 3)", in: ctx, at: CGPoint(x: width - 14, y: height - 16), font: Draw.plain, size: 12, align: .right, halo: Draw.white, haloWidth: 3)
    }

    /// The Pocko's own background graphic, else the theme's stand-in painted frame, else plain white.
    private func drawArtBackground(in ctx: CGContext) {
        ctx.setFillColor(Draw.white)
        ctx.fill(rect)
        if let file = pocko.artBackgroundFile, let image = art(file) {
            Draw.image(image, in: ctx, placedIn: rect, fill: true)
        } else if pocko.theme == .brush {
            let paper = CGColor(red: 0.99, green: 0.99, blue: 0.98, alpha: 1)
            ctx.saveGState()
            ctx.clip(to: rect)
            ctx.setFillColor(CGColor(red: 0.2, green: 0.19, blue: 0.18, alpha: 1))
            ctx.fill(rect)
            ctx.setShadow(offset: .zero, blur: 9, color: paper)
            ctx.setFillColor(paper)
            ctx.addPath(CGPath(roundedRect: rect.insetBy(dx: 14, dy: 14), cornerWidth: 6, cornerHeight: 6, transform: nil))
            ctx.fillPath()
            ctx.restoreGState()
            ctx.setStrokeColor(CGColor(red: 0.89, green: 0.89, blue: 0.87, alpha: 1))
            ctx.setLineWidth(2)
            var y: CGFloat = 60
            while y < height - 20 {
                Draw.line(in: ctx, from: CGPoint(x: 16, y: y), to: CGPoint(x: width - 16, y: y))
                y += 48
            }
        }
    }

    func drawCover(in ctx: CGContext) {
        ctx.setFillColor(Draw.white)
        ctx.fill(rect)
        let words = pocko.title.uppercased().split(separator: " ")
        for (n, word) in words.enumerated() {
            Draw.text(String(word), in: ctx, at: CGPoint(x: width / 2, y: 54 + CGFloat(n) * 36), font: Draw.heavy, size: 38, align: .center)
        }
        let subtitle = pocko.subtitle.split(separator: "\n", omittingEmptySubsequences: false)
        let subtitleTop = height - 34 - CGFloat(subtitle.count) * 19
        if let file = pocko.coverFile, let image = art(file) {
            let top = 34 + CGFloat(words.count) * 36
            Draw.image(image, in: ctx, placedIn: CGRect(x: 16, y: top, width: width - 32, height: max(40, subtitleTop - top - 6)), fill: false)
        }
        for (n, line) in subtitle.enumerated() {
            Draw.text(String(line), in: ctx, at: CGPoint(x: width / 2, y: subtitleTop + 19 + CGFloat(n) * 19), font: Draw.plain, size: 15, align: .center)
        }
    }

    func drawBackCover(in ctx: CGContext) {
        drawArtBackground(in: ctx)
        let lines = (pocko.backText ?? "").split(separator: "\n", omittingEmptySubsequences: false)
        for (n, line) in lines.enumerated() {
            Draw.text(String(line), in: ctx, at: CGPoint(x: width - 22, y: height - 24 - CGFloat(lines.count - 1 - n) * 17), font: "Menlo-Regular", size: 12,
                      align: .right, tracking: 1.5, halo: Draw.white, haloWidth: 3)
        }
    }

    /// A spread as it reads in the hand. Index -1 is the cover opened flat: back cover, then front.
    func drawSpread(_ index: Int, in ctx: CGContext) {
        let pages = index < 0 ? [24, 1] : [2 * index + 2, 2 * index + 3]
        for (n, page) in pages.enumerated() {
            ctx.saveGState()
            ctx.translateBy(x: CGFloat(n) * width, y: 0)
            drawPage(page, in: ctx)
            ctx.restoreGState()
        }
        ctx.setStrokeColor(Draw.faint)
        ctx.setLineWidth(1.2)
        Draw.line(in: ctx, from: CGPoint(x: width, y: 0), to: CGPoint(x: width, y: height))
    }

    // MARK: Imposed sheet

    func drawSheet(_ side: PrintSide, guides: Bool, in ctx: CGContext) {
        ctx.setFillColor(Draw.white)
        ctx.fill(CGRect(origin: .zero, size: Self.sheet))
        for (r, row) in Self.layout(side).enumerated() {
            for (c, page) in row.enumerated() {
                ctx.saveGState()
                ctx.translateBy(x: CGFloat(c) * width, y: CGFloat(r) * height)
                ctx.clip(to: rect)
                drawPage(page, in: ctx)
                ctx.restoreGState()
            }
        }
        guard guides else { return }
        ctx.setLineWidth(2.5)
        ctx.setLineDash(phase: 0, lengths: [10, 8])
        ctx.setStrokeColor(CGColor(red: 0.88, green: 0.11, blue: 0.45, alpha: 1))
        Draw.line(in: ctx, from: CGPoint(x: 0, y: height), to: CGPoint(x: 850, y: height))
        Draw.line(in: ctx, from: CGPoint(x: 0, y: 2 * height), to: CGPoint(x: 850, y: 2 * height))
        Draw.line(in: ctx, from: CGPoint(x: 425, y: 0), to: CGPoint(x: 425, y: 1100))
        ctx.setStrokeColor(CGColor(red: 0.03, green: 0.57, blue: 0.70, alpha: 1))
        Draw.line(in: ctx, from: CGPoint(x: width, y: 0), to: CGPoint(x: width, y: 1100))
        Draw.line(in: ctx, from: CGPoint(x: 3 * width, y: 0), to: CGPoint(x: 3 * width, y: 1100))
        ctx.setLineDash(phase: 0, lengths: [])
    }

    /// Two portrait Letter pages, Side A then Side B, without guides.
    func pdfData() -> Data {
        Draw.pdf(size: Self.sheet, pages: PrintSide.allCases.map { side in { drawSheet(side, guides: false, in: $0) } })
    }
}
