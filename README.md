# PockoTool

A pipeline tool for producing **Pockos**: small, pocketable printed booklets (pen-and-paper games, coloring books, notes) laid out for a single sheet of Letter paper.

## Concepts

- **Format** – the geometry of a booklet: paper size, zones, rotation, which leaf lands where, cut and fold lines. Two so far:
  - *Flipper*: 8 leaves bound along a top spine, each content zone a 2.5 × 3.5 in card, with a back sheet behind every front. Landscape Letter.
  - *Booklet*: a 24-page side-fold booklet, 2.125 × 3.67 in pages, made of 11 spreads (a text page facing an art page) plus cover and back cover. Portrait Letter.
- **Theme** – the reusable look for a format: front-sheet overlay, default back sheet, fonts, label style, title-page fields.
- **Pocko** – the content: title, subtitle, spine graphic and text, and the format's units (7 sheets or 11 spreads), each with its text and art.

## Status

Early design. See `prototype/` for a clickable mock of the screen flow.

## Prototype

A static, clickable mock of the iPad screen flow (library → new Pocko → booklet → sheet editor → print preview → export). State is in memory only.

```bash
python3 -m http.server 4173 --directory prototype
```

Then open http://localhost:4173.
