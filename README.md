# PockoTool

A pipeline tool for producing **Pockos**: small, pocketable printed booklets (pen-and-paper games, coloring books, notes) laid out for a single sheet of Letter paper.

## Concepts

- **Format** – the geometry of a booklet: paper size, zones, rotation, which leaf lands where, cut and fold lines. Two so far:
  - *Flipper*: 8 leaves bound along a top spine, each content zone a 2.5 × 3.5 in card, with a back sheet behind every front. Landscape Letter.
  - *Booklet*: a 24-page side-fold booklet, 2.125 × 3.67 in pages, made of 11 spreads (a text page facing an art page) plus cover and back cover. Portrait Letter.
- **Theme** – the reusable look for a format: front-sheet overlay, default back sheet, fonts, label style, title-page fields.
- **Pocko** – the content: title, subtitle, spine graphic and text, and the format's units (7 sheets or 11 spreads), each with its text and art.

## Status

The SwiftUI app (`PockoTool.xcodeproj`, iPad, iPhone and Mac from one target) covers the Flipper format end to end: library, overview, sheet editor, print preview and PDF export. The Booklet format exists only in the prototype so far.

- `PockoTool/Model.swift` – the Pocko, its sheets and spine
- `PockoTool/FlipperRenderer.swift` – one set of drawing code for on-screen previews and the print PDF
- `PockoTool/LibraryStore.swift` – each Pocko is a package folder (`pocko.json` plus copies of its art) in the app's Documents
- `PockoTool/Views/` – the screens

Open the project in Xcode and run, or:

```bash
xcodebuild -project PockoTool.xcodeproj -scheme PockoTool -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' build
```

`prototype/` holds the clickable mock of the screen flow that the app follows.

## Prototype

A static, clickable mock of the iPad screen flow (library → new Pocko → booklet → sheet editor → print preview → export). State is in memory only.

```bash
python3 -m http.server 4173 --directory prototype
```

Then open http://localhost:4173.
