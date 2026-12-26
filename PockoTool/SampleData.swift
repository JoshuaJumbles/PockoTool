import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A sample Pocko with generated maze art, so the app can be tried without any files to hand.
enum SampleData {
    static func addSample(to store: LibraryStore) {
        var pocko = Pocko.new(title: "Sample Mazes", subtitle: "Somewhere\nTo get lost", theme: .flippin, prefix: "Maze",
                              spine: Spine(pattern: .waves, colorHex: Spine.palette[0], text: "Mazes"))
        for i in pocko.sheets.indices {
            let name = "maze-\(i + 1).png"
            let url = store.folder(for: pocko.id).appendingPathComponent(name)
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            if let image = mazeImage(seed: UInt64(i) * 7919 + 13), let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) {
                CGImageDestinationAddImage(dest, image, nil)
                if CGImageDestinationFinalize(dest) { pocko.sheets[i].artFile = name }
            }
        }
        store.save(pocko)
    }

    private struct LCG: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state
        }
    }

    /// A transparent 750 x 1050 PNG (a card at 300 dpi) with a maze drawn clear of the label and score track.
    private static func mazeImage(seed: UInt64) -> CGImage? {
        var rng = LCG(state: seed)
        let cols = Int.random(in: 8...10, using: &rng), rows = Int.random(in: 10...12, using: &rng)
        guard let ctx = CGContext(data: nil, width: 750, height: 1050, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let area = CGRect(x: 66, y: 150, width: 618, height: 770)
        let cw = area.width / CGFloat(cols), ch = area.height / CGFloat(rows)

        var open = Set<[Int]>(), seen: Set<Int> = [0], stack = [0]
        while let cell = stack.last {
            let x = cell % cols, y = cell / cols
            let next = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
                .filter { $0.0 >= 0 && $0.1 >= 0 && $0.0 < cols && $0.1 < rows && !seen.contains($0.1 * cols + $0.0) }
            guard let pick = next.randomElement(using: &rng) else { stack.removeLast(); continue }
            let n = pick.1 * cols + pick.0
            open.insert([min(cell, n), max(cell, n)])
            seen.insert(n)
            stack.append(n)
        }

        ctx.setStrokeColor(Draw.ink)
        ctx.setLineWidth(8)
        ctx.setLineCap(.square)
        for y in 0..<rows {
            for x in 0..<cols {
                let cell = y * cols + x, px = area.minX + CGFloat(x) * cw, py = area.minY + CGFloat(y) * ch
                if x < cols - 1, !open.contains([cell, cell + 1]) {
                    Draw.line(in: ctx, from: CGPoint(x: px + cw, y: py), to: CGPoint(x: px + cw, y: py + ch))
                }
                if y < rows - 1, !open.contains([cell, cell + cols]) {
                    Draw.line(in: ctx, from: CGPoint(x: px, y: py + ch), to: CGPoint(x: px + cw, y: py + ch))
                }
            }
        }
        // Outer wall with an entrance and an exit.
        ctx.addLines(between: [CGPoint(x: area.minX + cw, y: area.minY), CGPoint(x: area.maxX, y: area.minY), CGPoint(x: area.maxX, y: area.maxY)])
        ctx.strokePath()
        ctx.addLines(between: [CGPoint(x: area.maxX - cw, y: area.maxY), CGPoint(x: area.minX, y: area.maxY), CGPoint(x: area.minX, y: area.minY)])
        ctx.strokePath()
        return ctx.makeImage()
    }
}
