// Drawing for the mock: cards, spine and the imposed print sheet, all as SVG.
// Units: 100 per inch. A card is 250 x 350 (2.5 x 3.5 in), Letter is 1100 x 850.
const CARD_W = 250, CARD_H = 350, SPINE_H = 75;
const INK = '#1d1d1f', PAPER = '#fbfaf3';
const HEAVY = `font-family="'Arial Black', Impact, 'Helvetica Neue', sans-serif" font-weight="900"`;
const PLAIN = `font-family="'Helvetica Neue', Arial, sans-serif"`;
let uid = 0;

function esc(s) { return String(s).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c])); }
function rng(seed) {
  let a = seed >>> 0;
  return () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
}

// ---- placeholder art (stands in for the user's PNGs) ----
function mazeArt(seed) {
  const r = rng(seed), cols = 9 + Math.floor(r() * 3), rows = 11 + Math.floor(r() * 3);
  const x0 = 22, y0 = 40, cw = 206 / cols, ch = 258 / rows;
  const seen = new Set([0]), stack = [0], open = new Set();
  while (stack.length) {
    const c = stack[stack.length - 1], cx = c % cols, cy = Math.floor(c / cols);
    const n = [[cx + 1, cy], [cx - 1, cy], [cx, cy + 1], [cx, cy - 1]]
      .filter(([x, y]) => x >= 0 && y >= 0 && x < cols && y < rows && !seen.has(y * cols + x));
    if (!n.length) { stack.pop(); continue; }
    const [nx, ny] = n[Math.floor(r() * n.length)], k = ny * cols + nx;
    open.add(Math.min(c, k) + ':' + Math.max(c, k)); seen.add(k); stack.push(k);
  }
  let d = '';
  for (let y = 0; y < rows; y++) for (let x = 0; x < cols; x++) {
    const c = y * cols + x, px = x0 + x * cw, py = y0 + y * ch;
    if (x < cols - 1 && !open.has(c + ':' + (c + 1))) d += `M${px + cw} ${py}v${ch}`;
    if (y < rows - 1 && !open.has(c + ':' + (c + cols))) d += `M${px} ${py + ch}h${cw}`;
  }
  d += `M${x0 + cw} ${y0}H${x0 + 206}V${y0 + 258}M${x0 + 206 - cw} ${y0 + 258}H${x0}V${y0}`;
  return `<path d="${d}" fill="none" stroke="${INK}" stroke-width="2.6" stroke-linecap="square"/>`;
}
function doodleArt(seed) {
  const r = rng(seed); let s = '';
  for (let i = 0; i < 9; i++) {
    const x = 30 + r() * 190, y = 50 + r() * 230, w = 22 + r() * 40;
    s += r() > .5
      ? `<circle cx="${x}" cy="${y}" r="${w / 2}" fill="${PAPER}" stroke="${INK}" stroke-width="2.4"/>`
      : `<rect x="${x - w / 2}" y="${y - w / 3}" width="${w}" height="${w * .66}" rx="6" fill="${PAPER}" stroke="${INK}" stroke-width="2.4" transform="rotate(${r() * 40 - 20} ${x} ${y})"/>`;
  }
  let d = `M10 ${180 + r() * 60}`;
  for (let x = 40; x <= 250; x += 30) d += ` Q${x - 15} ${150 + r() * 120} ${x} ${180 + r() * 60}`;
  return `<path d="${d}" fill="none" stroke="${INK}" stroke-width="2.4"/>` + s;
}
function artMarkup(art) { return art.kind === 'maze' ? mazeArt(art.seed) : doodleArt(art.seed); }

// ---- spine ----
const SPINE_PATTERNS = ['waves', 'zig', 'dots', 'stripes', 'checks', 'scales'];
function spinePattern(id, kind, color) {
  const p = (w, h, body) => `<pattern id="${id}" width="${w}" height="${h}" patternUnits="userSpaceOnUse"><rect width="${w}" height="${h}" fill="#fff"/>${body}</pattern>`;
  const st = `fill="none" stroke="${color}" stroke-width="2"`;
  switch (kind) {
    case 'zig': return p(24, 16, `<path d="M0 12 L12 2 L24 12" ${st}/><path d="M0 20 L12 10 L24 20" ${st}/>`);
    case 'dots': return p(14, 14, `<circle cx="7" cy="7" r="3.4" fill="${color}"/>`);
    case 'stripes': return p(14, 14, `<path d="M-4 18 L18 -4 M-4 4 L4 -4 M10 18 L18 10" stroke="${color}" stroke-width="4.5"/>`);
    case 'checks': return p(20, 20, `<rect width="10" height="10" fill="${color}"/><rect x="10" y="10" width="10" height="10" fill="${color}"/>`);
    case 'scales': return p(28, 14, `<path d="M0 14 A14 14 0 0 1 28 14" ${st}/><path d="M-14 7 A14 14 0 0 1 14 7 M14 7 A14 14 0 0 1 42 7" ${st}/>`);
    default: return p(36, 36, [16, 11, 6].map(q => `<circle cx="18" cy="0" r="${q}" ${st}/><circle cx="18" cy="36" r="${q}" ${st}/><circle cx="0" cy="18" r="${q}" ${st}/><circle cx="36" cy="18" r="${q}" ${st}/>`).join(''));
  }
}
function spineInner(pocko, w = CARD_W, h = SPINE_H, text = true) {
  const id = 'sp' + (++uid);
  const letters = text ? esc(pocko.spineText.toUpperCase()) : '';
  return `<defs>${spinePattern(id, pocko.spine.pattern, pocko.spine.color)}</defs>
    <rect width="${w}" height="${h}" fill="url(#${id})"/>
    ${letters ? `<text x="${w / 2}" y="${h - 12}" text-anchor="middle" ${PLAIN} font-size="17" letter-spacing="9" fill="${INK}" stroke="#fff" stroke-width="5" paint-order="stroke">${letters}</text>` : ''}`;
}

// ---- card faces (inner markup, 250 x 350) ----
function frontInner(pocko, i) {
  const s = pocko.sheets[i];
  let art;
  if (s.art) {
    const k = (s.fit === 'fill' ? 1.16 : 1) * s.zoom;
    art = `<g transform="translate(125 170) scale(${k}) translate(-125 -170)">${artMarkup(s.art)}</g>`;
  } else {
    art = `<rect x="22" y="44" width="206" height="250" rx="8" fill="none" stroke="#b9b9c6" stroke-width="2" stroke-dasharray="7 6"/>
      <text x="125" y="165" text-anchor="middle" ${PLAIN} font-size="40" fill="#b9b9c6">+</text>
      <text x="125" y="190" text-anchor="middle" ${PLAIN} font-size="13" fill="#9a9aa6">Add art</text>`;
  }
  const lx = s.side === 'right' ? 240 : 10, anchor = s.side === 'right' ? 'end' : 'start';
  let overlay = `<text x="${lx}" y="22" text-anchor="${anchor}" ${HEAVY} font-size="13" fill="${INK}" stroke="${PAPER}" stroke-width="4" paint-order="stroke">${esc(s.name.toUpperCase())}</text>`;
  if (pocko.theme === 'flippin') {
    const boxes = x => [0, 1, 2, 3].map(n => `<rect x="${x + n * 9}" y="324" width="6.5" height="13" rx="1.5" fill="none" stroke="${INK}" stroke-width="1.6"/>`).join('');
    overlay += `<rect x="0" y="312" width="250" height="38" fill="${PAPER}"/><path d="M0 312H250" stroke="${INK}" stroke-width="1.6"/>
      <text x="10" y="336" ${HEAVY} font-size="12.5" fill="${INK}">HUMANS</text>${boxes(76)}
      <path d="M125 312l-6 9 9 8-7 9 5 12" fill="none" stroke="${INK}" stroke-width="1.8"/>${boxes(140)}
      <text x="240" y="336" text-anchor="end" ${HEAVY} font-size="12.5" fill="${INK}">DEMONS</text>`;
  }
  return `<rect width="250" height="350" fill="${PAPER}"/><svg width="250" height="350" overflow="hidden">${art}</svg>${overlay}`;
}
function backInner(label, kind = 'dots', double = false) {
  const id = 'bk' + (++uid);
  const pat = kind === 'lines'
    ? `<pattern id="${id}" width="250" height="16" patternUnits="userSpaceOnUse"><path d="M12 15.5H238" stroke="#b5b5bf" stroke-width=".8"/></pattern>`
    : `<pattern id="${id}" width="13.9" height="13.9" patternUnits="userSpaceOnUse"><circle cx="7" cy="7" r=".9" fill="#8c8c98"/></pattern>`;
  return `<defs>${pat}</defs><rect width="250" height="350" fill="#fff"/>
    ${kind === 'blank' ? '' : `<rect y="8" width="250" height="306" fill="url(#${id})"/>`}
    ${double ? `<rect x="6" y="6" width="238" height="338" fill="none" stroke="${INK}" stroke-width="1.2"/>` : ''}
    <text x="125" y="335" text-anchor="middle" ${PLAIN} font-size="13" letter-spacing="1" fill="#55555f">${esc(label.toUpperCase())}</text>`;
}
function titleInner(pocko) {
  const sub = pocko.subtitle.split('\n').map((l, n) => `<text x="125" y="${98 + n * 17}" text-anchor="middle" ${PLAIN} font-weight="600" font-size="13.5" fill="${INK}">${esc(l)}</text>`).join('');
  const fields = pocko.theme === 'flippin' ? ['TEAM:', 'WEEK #:', 'DATE:'].map((f, n) => `<text x="22" y="${178 + n * 50}" ${PLAIN} font-size="13" fill="${INK}">${f}</text>`).join('') : '';
  return `<rect width="250" height="350" fill="#fff"/><rect x="6" y="6" width="238" height="338" fill="none" stroke="${INK}" stroke-width="1.2"/>
    <text x="125" y="78" text-anchor="middle" ${HEAVY} font-size="17" fill="${INK}">${esc(pocko.title.toUpperCase())}</text>${sub}${fields}`;
}
const wrap = (inner, w = CARD_W, h = CARD_H) => `<svg viewBox="0 0 ${w} ${h}" xmlns="http://www.w3.org/2000/svg">${inner}</svg>`;
const frontSVG = (p, i) => wrap(frontInner(p, i));
const backSVG = (p, i) => wrap(backInner(p.sheets[i].name, p.sheets[i].back));
const titleSVG = p => wrap(titleInner(p));
const spineSVG = (p, text = true) => wrap(spineInner(p, CARD_W, SPINE_H, text), CARD_W, SPINE_H);
// A leaf as it sits in the bound booklet: spine strip on top, face below.
const leafSVG = (p, i) => wrap(`${spineInner(p, CARD_W, 40, false)}<g transform="translate(0 40)">${i < 0 ? titleInner(p) : frontInner(p, i)}</g><path d="M0 40H250" stroke="${INK}" stroke-width="2"/>`, CARD_W, CARD_H + 40);

// ---- imposed Letter sheet ----
// Side A: bottom = title, 1, 2, 3; top (rotated) = back cover, backs of 6, 5, 4.
// Side B: bottom = 7, 6, 5, 4;    top (rotated) = title back, backs of 1, 2, 3.
// Flip on the long edge so each front lands on its own back.
function sheetSVG(pocko, side, guides) {
  const X = 50, Y = 37.5, W = 4 * CARD_W, H = 2 * CARD_H + SPINE_H;
  const s = pocko.sheets, back = i => backInner(s[i].name, s[i].back);
  const bottom = side === 'A' ? [titleInner(pocko), ...[0, 1, 2].map(i => frontInner(pocko, i))] : [6, 5, 4, 3].map(i => frontInner(pocko, i));
  const top = side === 'A' ? [backInner(pocko.version, 'dots', true), back(5), back(4), back(3)] : [backInner('', 'dots', true), back(0), back(1), back(2)];
  let out = `<rect width="1100" height="850" fill="#fff"/>`;
  for (let c = 0; c < 4; c++) {
    const x = X + c * CARD_W;
    out += `<g transform="translate(${x + CARD_W} ${Y + CARD_H}) rotate(180)">${top[c]}</g>`;
    out += `<g transform="translate(${x} ${Y + CARD_H})">${spineInner(pocko)}</g>`;
    out += `<g transform="translate(${x} ${Y + CARD_H + SPINE_H})">${bottom[c]}</g>`;
  }
  let frame = `M${X} ${Y}h${W}v${H}h${-W}z M${X} ${Y + CARD_H}h${W} M${X} ${Y + CARD_H + SPINE_H}h${W}`;
  for (let c = 1; c < 4; c++) frame += ` M${X + c * CARD_W} ${Y}v${H}`;
  out += `<path d="${frame}" fill="none" stroke="${INK}" stroke-width="5"/>`;
  if (guides) {
    for (let c = 1; c < 4; c++) out += `<path d="M${X + c * CARD_W} 0V850" stroke="#e11d74" stroke-width="2.5" stroke-dasharray="10 8"/>`;
    out += `<path d="M0 ${Y + CARD_H + SPINE_H / 2}H1100" stroke="#0891b2" stroke-width="2.5" stroke-dasharray="10 8"/>`;
  }
  return wrap(out, 1100, 850);
}
