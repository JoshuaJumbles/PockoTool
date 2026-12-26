import CoreGraphics
import CoreText
import Foundation

/// Small drawing helpers. Everything assumes a y-down context (origin top-left),
/// which is what SwiftUI's Canvas provides and what the PDF export sets up.
enum Draw {
    static let ink = CGColor(red: 0.114, green: 0.114, blue: 0.122, alpha: 1)
    static let paper = CGColor(red: 0.984, green: 0.980, blue: 0.953, alpha: 1)
    static let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)
    static let faint = CGColor(red: 0.72, green: 0.72, blue: 0.77, alpha: 1)

    static let heavy = "HelveticaNeue-CondensedBlack"
    static let plain = "HelveticaNeue"
    static let medium = "HelveticaNeue-Medium"

    enum Align { case left, center, right }

    static func color(hex: String) -> CGColor {
        let v = UInt32(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        return CGColor(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }

    /// Draws one line of text with its baseline at `point`. `halo` strokes an outline behind the glyphs.
    static func text(_ string: String, in ctx: CGContext, at point: CGPoint, font: String, size: CGFloat,
                     align: Align = .left, color: CGColor = ink, tracking: CGFloat = 0, halo: CGColor? = nil, haloWidth: CGFloat = 4) {
        let ctFont = CTFontCreateWithName(font as CFString, size, nil)
        let base: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): ctFont,
            NSAttributedString.Key(kCTKernAttributeName as String): tracking,
        ]
        func line(_ extra: [NSAttributedString.Key: Any]) -> CTLine {
            CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: base.merging(extra) { $1 }))
        }
        let fill = line([NSAttributedString.Key(kCTForegroundColorAttributeName as String): color])
        let width = CGFloat(CTLineGetTypographicBounds(fill, nil, nil, nil)) - tracking
        let x = align == .left ? point.x : align == .center ? point.x - width / 2 : point.x - width

        ctx.saveGState()
        ctx.translateBy(x: x, y: point.y)
        ctx.scaleBy(x: 1, y: -1)
        ctx.setLineJoin(.round)
        if let halo {
            ctx.textPosition = .zero
            CTLineDraw(line([
                NSAttributedString.Key(kCTStrokeColorAttributeName as String): halo,
                NSAttributedString.Key(kCTStrokeWidthAttributeName as String): haloWidth / size * 100,
            ]), ctx)
        }
        ctx.textPosition = .zero
        CTLineDraw(fill, ctx)
        ctx.restoreGState()
    }

    /// Draws an image upright into `rect` in a y-down context.
    static func image(_ image: CGImage, in ctx: CGContext, rect: CGRect) {
        ctx.saveGState()
        ctx.translateBy(x: rect.minX, y: rect.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(image, in: CGRect(origin: .zero, size: rect.size))
        ctx.restoreGState()
    }

    static func line(in ctx: CGContext, from a: CGPoint, to b: CGPoint) {
        ctx.move(to: a)
        ctx.addLine(to: b)
        ctx.strokePath()
    }
}
