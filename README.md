# PockoTool

A pipeline tool for producing **Pockos**: small, pocketable printed booklets (pen-and-paper games, coloring books, notes) laid out for a single sheet of Letter paper.

## Concepts

- **Format** – the geometry of a booklet: paper size, zones, rotation, which leaf lands where, cut and fold lines. The first format is the *Flipper*: 8 leaves bound along a top spine, each content zone a 2.5 × 3.5 in card.
- **Theme** – the reusable look for a format: front-sheet overlay, default back sheet, fonts, label style, title-page fields.
- **Pocko** – the content: title, subtitle, spine graphic and text, and 7 sheets, each with a name and art.

## Status

Early design. See `prototype/` for a clickable mock of the screen flow.

## Prototype

A static, clickable mock of the iPad screen flow (library → new Pocko → booklet → sheet editor → print preview → export). State is in memory only.

```bash
python3 -m http.server 4173 --directory prototype
```

Then open http://localhost:4173.
