// Screen flow mock. State lives in memory only; reload to reset.
// Routes: #library  #new  #booklet/ID  #sheet/ID/N  #preview/ID/A|B  #export/ID
const NUM = ['One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven'];
const COLORS = ['#2b2f7a', '#a3341f', '#1f6f4a', '#8a5a00', '#6b2a7a', '#1d1d1f'];
const FILES = ['maze_forest.png', 'maze_spiral.png', 'maze_chase.png', 'maze_tentacles.png', 'maze_spikes.png', 'maze_cages.png', 'maze_webs.png', 'maze_bonus.png'];
const PROMPTS = ['My pockets\nare full of', 'And my shoes\nremember', 'The morning\ntastes like', 'My neighbour\nis hiding', 'And the bus\nsmells of', 'My lunch\nis shaped like', 'The ceiling\nis humming', 'And my phone\ndreams of', 'My plants\nare plotting', 'The weekend\nfeels like', 'And tomorrow\nis made of'];

// What differs between formats: the unit you fill in, how many, the themes on offer.
const FORMATS = {
  flipper: {
    label: 'Flipper', unit: 'sheet', units: 'sheets', count: 7, blurb: '8 leaves, top spine, 2.5 × 3.5 in cards, one Letter sheet',
    themes: [['flippin', 'Flippin', 'Score track overlay, team / week / date title page'], ['plain', 'Plain', 'Label only, no overlay']],
    paper: 'Letter, landscape', cuts: 'Cut into 4 strips, fold each at the spine',
  },
  booklet: {
    label: 'Booklet', unit: 'spread', units: 'spreads', count: 11, blurb: '24 pages, side fold, 2.125 × 3.67 in, one Letter sheet',
    themes: [['brush', 'Brush frame', 'Painted frame behind each art page'], ['plain', 'Plain', 'Art on white']],
    paper: 'Letter, portrait', cuts: 'Cut into 6 pieces, fold each in half, nest and staple',
  },
};
const themeName = p => FORMATS[p.format].themes.find(t => t[0] === p.theme)[1];

let nextId = 1, ui = { menu: null, picker: false, guides: true, toast: null, draft: null };
const sheetBase = () => ({ side: 'left', back: 'dots', fit: 'fit', zoom: 1, art: null });

function makeFlipper(title, subtitle, spineText, spine, artKind, filled, prefix = 'Night') {
  const id = nextId++;
  return {
    id, format: 'flipper', title, subtitle, spineText, spine, theme: 'flippin', prefix, version: 'v12-26-2026', edited: 'Today',
    sheets: NUM.map((n, i) => ({
      ...sheetBase(), name: `${prefix} ${n}`,
      art: i < filled ? { kind: artKind, seed: id * 100 + i * 7 + 3, file: artKind === 'maze' ? FILES[i] : `sheet_0${i + 1}.png` } : null,
    })),
  };
}
function makeBooklet(title, subtitle, backText, texts, filled) {
  const id = nextId++;
  return {
    id, format: 'booklet', title, subtitle, backText, theme: 'brush', edited: 'Today',
    sheets: Array.from({ length: 11 }, (_, i) => ({
      ...sheetBase(), name: `Spread ${i + 1}`, text: texts[i] || '',
      art: i < filled ? { kind: 'doodle', seed: id * 100 + i * 7 + 3, file: `page_${String(i + 1).padStart(2, '0')}.png` } : null,
    })),
  };
}
const pockos = [
  makeFlipper('Flippin Maze', "Let's see\nWhere it all leads", 'Creation', { pattern: 'waves', color: COLORS[0] }, 'maze', 7),
  makeFlipper('Flippin Tuplet', 'Lets just disagree\nTo disagree', 'Tuplet', { pattern: 'zig', color: COLORS[1] }, 'doodle', 7),
  makeBooklet('Pocko Sampler', 'Hello my name is\nand my pockets..', 'JUMB\nCo & Goods', PROMPTS, 11),
  makeFlipper('Maze Book 2', 'More places\nTo get lost', 'Mazes', { pattern: 'scales', color: COLORS[2] }, 'maze', 3, 'Maze'),
];
pockos[1].edited = 'Dec 20'; pockos[2].edited = 'Dec 19'; pockos[3].edited = 'Dec 18';
const find = id => pockos.find(p => p.id === +id) || pockos[0];
const app = document.getElementById('app');
const go = h => { location.hash = h; };
function toast(msg) { ui.toast = msg; render(); setTimeout(() => { ui.toast = null; render(); }, 1800); }
const coverSVG = p => p.format === 'booklet' ? bookCoverSVG(p) : leafSVG(p, -1);
const field = (label, key, value, attr = 'data-p', area = false) => `<label class="field"><span>${label}</span>${area
  ? `<textarea ${attr}="${key}">${esc(value)}</textarea>` : `<input type="text" ${attr}="${key}" value="${esc(value)}">`}</label>`;

// ---------- screens ----------
function libraryScreen() {
  const items = pockos.map(p => { const f = FORMATS[p.format]; return `
    <div class="lib-item">
      <a href="#booklet/${p.id}"><div class="card">${coverSVG(p)}</div>
        <div class="name">${esc(p.title)}</div><div class="meta">${f.label} · ${p.sheets.filter(s => s.art).length}/${f.count} · ${p.edited}</div></a>
      <button class="more" data-act="menu" data-id="${p.id}" aria-label="More">•••</button>
      ${ui.menu === p.id ? `<div class="menu"><button data-act="open" data-id="${p.id}">Open</button><button data-act="duplicate" data-id="${p.id}">Duplicate</button><button class="danger" data-act="delete" data-id="${p.id}">Delete</button></div>` : ''}
    </div>`; }).join('');
  return `<div class="bar"><div class="grow"></div><a class="btn primary" href="#new">＋ New Pocko</a></div>
    <div class="body"><div class="main"><h1 class="big-title">Pockos</h1>
      <div class="lib-grid">${items}<a class="new-tile" href="#new"><b>＋</b>New Pocko</a></div></div></div>`;
}

function newModal() {
  const d = ui.draft || (ui.draft = { title: '', subtitle: '', format: 'flipper', theme: 'flippin' });
  const choice = (on, act, v, b, small) => `<button class="choice ${on ? 'on' : ''}" data-act="${act}" data-v="${v}"><b>${b}</b><small>${small}</small></button>`;
  return `<div class="scrim"><div class="modal">
    <div class="bar"><a class="btn ghost" href="#library">Cancel</a><div class="grow"></div><h1>New Pocko</h1><div class="grow"></div><button class="primary" data-act="create">Create</button></div>
    <div class="content">
      <h3>Format</h3>
      <div class="choices">${Object.entries(FORMATS).map(([k, f]) => choice(d.format === k, 'draft-format', k, f.label, f.blurb)).join('')}</div>
      <h3>Theme</h3>
      <div class="choices">${FORMATS[d.format].themes.map(([k, b, small]) => choice(d.theme === k, 'draft-theme', k, b, small)).join('')}</div>
      <h3>Details</h3>
      <label class="field"><span>Title</span><input type="text" data-draft="title" value="${esc(d.title)}" placeholder="Flippin Maze"></label>
      <label class="field"><span>Subtitle</span><textarea data-draft="subtitle" placeholder="Two short lines">${esc(d.subtitle)}</textarea></label>
    </div></div></div>`;
}

// One tile per unit in reading order: leaves for a flipper, spreads for a booklet.
function tiles(p) {
  const book = p.format === 'booklet', svg = i => book ? spreadSVG(p, i) : leafSVG(p, i);
  return [`<a class="leaf" href="#preview/${p.id}/${book ? 'B' : 'A'}"><div class="card">${svg(-1)}</div><div class="cap"><b>${book ? 'Cover' : 'Title page'}</b>${book ? '<i>24 · 1</i>' : ''}</div></a>`]
    .concat(p.sheets.map((s, i) => `<a class="leaf" draggable="true" data-leaf="${i}" href="#sheet/${p.id}/${i}"><div class="card">${svg(i)}</div>
      <div class="cap"><b>${esc(book ? s.text.split('\n')[0] || s.name : s.name)}</b><i>${book ? `${2 * i + 2} · ${2 * i + 3}` : i + 1}</i></div></a>`)).join('');
}
function overviewScreen(p) {
  const f = FORMATS[p.format], book = p.format === 'booklet';
  const themeSelect = `<label class="field"><span>Theme</span><select data-p="theme">${f.themes.map(([k, b]) => `<option value="${k}" ${p.theme === k ? 'selected' : ''}>${b}</option>`).join('')}</select></label>`;
  const inspector = book ? `
      <h3>Cover</h3>${field('Title', 'title', p.title)}${field('Subtitle', 'subtitle', p.subtitle, 'data-p', true)}
      <p class="hint"><a href="#" data-act="noop">Choose a cover image…</a></p>
      <h3>Back cover</h3>${field('Credit', 'backText', p.backText, 'data-p', true)}
      <h3>Spreads</h3>${themeSelect}
      <p class="hint">Each spread is a text page facing an art page. Page numbers are added for you.</p>` : `
      <h3>Title page</h3>${field('Title', 'title', p.title)}${field('Subtitle', 'subtitle', p.subtitle, 'data-p', true)}
      <h3>Spine</h3>
      <div class="swatches">${SPINE_PATTERNS.map(k => `<button class="${p.spine.pattern === k ? 'on' : ''}" data-act="spine" data-v="${k}" aria-label="${k}">${wrap(spineInner({ spine: { pattern: k, color: p.spine.color }, spineText: '' }, 120, 40, false), 120, 40)}</button>`).join('')}</div>
      <div class="colors">${COLORS.map(c => `<button class="${p.spine.color === c ? 'on' : ''}" style="background:${c}" data-act="spine-color" data-v="${c}" aria-label="colour"></button>`).join('')}</div>
      <p class="hint">Or <a href="#" data-act="noop">choose a spine image…</a></p>
      <div style="margin-top:10px">${field('Spine text', 'spineText', p.spineText)}</div>
      <h3>Sheets</h3>${field('Name pattern (name + number)', 'prefix', p.prefix)}${themeSelect}${field('Version stamp (back cover)', 'version', p.version)}`;
  return `<div class="bar"><a class="btn ghost" href="#library">‹ Library</a><h1 id="bar-title">${esc(p.title)}</h1><span class="sub">${f.label} · ${themeName(p)}</span><div class="grow"></div>
      <button data-act="fill" data-id="${p.id}" ${p.sheets.some(s => !s.art) ? '' : 'disabled'}>Fill from files…</button><a class="btn primary" href="#preview/${p.id}/A">Print preview</a></div>
    <div class="body"><div class="main"><div class="${book ? 'spread-grid' : 'leaf-grid'}" id="live">${tiles(p)}</div><p class="hint" style="text-align:center;margin-top:18px">Tap a ${f.unit} to edit it · drag to reorder</p></div>
    <div class="inspector">${inspector}</div></div>`;
}

function sheetScreen(p, i) {
  const s = p.sheets[i], f = FORMATS[p.format], book = p.format === 'booklet', n = p.sheets.length;
  const stage = () => book
    ? `<figure class="spread"><div class="card">${spreadSVG(p, i)}</div><figcaption>Pages ${2 * i + 2} and ${2 * i + 3} · each 2.125 × 3.67 in</figcaption></figure>`
    : `<figure class="front"><div class="card">${frontSVG(p, i)}</div><figcaption>Front · 2.5 × 3.5 in</figcaption></figure>
       <figure class="back"><div class="card">${backSVG(p, i)}</div><figcaption>Back sheet</figcaption></figure>`;
  sheetScreen.live = stage;
  const seg = (key, opts) => `<div class="seg">${opts.map(([v, l]) => `<button class="${s[key] === v ? 'on' : ''}" data-act="set" data-k="${key}" data-v="${v}">${l}</button>`).join('')}</div>`;
  const wide = 'style="width:100%;justify-content:center;margin-top:8px"';
  const picker = ui.picker ? `<div class="scrim"><div class="modal" style="width:440px">
      <div class="bar"><button class="ghost" data-act="picker-close">Cancel</button><div class="grow"></div><h1>Dropbox › Art</h1><div class="grow"></div><span style="width:60px"></span></div>
      <div class="content"><div class="list">${FILES.map((file, k) => `<button data-act="pick" data-n="${k}"><span class="ico">▦</span><span><b>${file}</b><small>PNG · transparent · 750 × 1050</small></span></button>`).join('')}</div></div></div></div>` : '';
  const art = `<h3>Art${book ? ' page' : ''}</h3>
      ${s.art ? `<div class="filechip"><span>▦ ${s.art.file}</span><button data-act="clear-art">Remove</button></div>` : ''}
      <button class="${s.art ? '' : 'primary'}" data-act="picker-open" style="width:100%;justify-content:center">${s.art ? 'Replace art…' : 'Choose art…'}</button>
      <div style="margin-top:12px">${seg('fit', [['fit', 'Fit'], ['fill', 'Fill']])}</div>
      <label class="field" style="margin-top:10px"><span>Zoom</span><input type="range" min="0.6" max="1.6" step="0.02" value="${s.zoom}" data-s="zoom"></label>`;
  const rest = book ? `
      <h3>Text page</h3>
      <label class="field"><span>Text</span><textarea data-s="text" style="height:74px">${esc(s.text)}</textarea></label>
      <h3>Repeat</h3>
      <p class="hint" style="margin-top:0">For fill-in booklets where every spread is the same.</p>
      <button data-act="all-text" ${wide}>Use this text on all spreads</button>
      <button data-act="all-art" ${wide} ${s.art ? '' : 'disabled'}>Use this art on all spreads</button>` : `
      <h3>Label</h3>${field('Name (also labels the back sheet)', 'name', s.name, 'data-s')}
      ${seg('side', [['left', 'Left'], ['right', 'Right']])}
      <h3>Back sheet</h3>
      ${seg('back', [['dots', 'Dot grid'], ['lines', 'Lined'], ['blank', 'Blank']])}
      <p class="hint">Or <a href="#" data-act="noop">choose a back-sheet image…</a></p>`;
  return `<div class="bar"><a class="btn ghost" href="#booklet/${p.id}">‹ ${esc(p.title)}</a><h1>${esc(s.name)}</h1><span class="sub">${f.label === 'Booklet' ? 'Spread' : 'Sheet'} ${i + 1} of ${n}</span><div class="grow"></div>
      <a class="btn" href="#sheet/${p.id}/${(i + n - 1) % n}">‹ Prev</a><a class="btn" href="#sheet/${p.id}/${(i + 1) % n}">Next ›</a></div>
    <div class="body"><div class="main"><div class="sheet-stage" id="live">${stage()}</div></div>
    <div class="inspector">${book ? rest + art : art + rest}</div></div>${picker}`;
}

function previewScreen(p, side, exporting) {
  const f = FORMATS[p.format], book = p.format === 'booklet';
  const exp = exporting ? `<div class="scrim"><div class="modal" style="width:440px">
      <div class="bar"><div class="grow"></div><h1>Export “${esc(p.title)}”</h1><div class="grow"></div><a class="btn ghost" href="#preview/${p.id}/${side}">Done</a></div>
      <div class="content"><div class="list">
        <button data-act="export" data-v="Saved ${esc(p.title)}.pdf to Files"><span class="ico">⤓</span><span><b>Save print PDF</b><small>2 pages, ${f.paper} · Files or Dropbox</small></span></button>
        <button data-act="export" data-v="Sent to printer"><span class="ico">⎙</span><span><b>Print</b><small>Double sided, flip on long edge</small></span></button>
        <button data-act="export" data-v="Exported ${book ? '24 page' : '7 card'} PNGs"><span class="ico">▦</span><span><b>Export ${book ? 'pages' : 'cards'} as images</b><small>${book ? '24 pages as PNG, 2.125 × 3.67 in' : '7 fronts as PNG, 2.5 × 3.5 in'}</small></span></button>
      </div></div></div></div>` : '';
  return `<div class="bar"><a class="btn ghost" href="#booklet/${p.id}">‹ ${esc(p.title)}</a><h1>Print preview</h1><div class="grow"></div>
      <div class="seg" style="width:180px"><button class="${side === 'A' ? 'on' : ''}" data-act="side" data-v="A">Side A</button><button class="${side === 'B' ? 'on' : ''}" data-act="side" data-v="B">Side B</button></div>
      <div class="grow"></div><button data-act="guides">${ui.guides ? 'Hide' : 'Show'} guides</button><a class="btn primary" href="#export/${p.id}">Export…</a></div>
    <div class="body"><div class="main" style="padding-top:18px"><div class="paper ${book ? 'portrait' : ''}">${sheetSVG(p, side, ui.guides)}</div>
      <div class="legend"><span>${f.paper} · print double sided, flip on long edge · ${f.cuts}</span>${ui.guides ? '<span><i style="color:#e11d74"></i>Cut</span><span><i style="color:#0891b2"></i>Fold</span>' : ''}</div></div></div>${exp}`;
}

// ---------- routing ----------
let cur = {};
function render() {
  const [name = 'library', a, b] = location.hash.slice(1).split('/');
  const p = find(a);
  cur = { name, p, i: Math.min(+b || 0, p.sheets.length - 1), side: b === 'B' ? 'B' : 'A' };
  let html;
  if (name === 'booklet') html = overviewScreen(p);
  else if (name === 'sheet') html = sheetScreen(p, cur.i);
  else if (name === 'preview') html = previewScreen(p, cur.side, false);
  else if (name === 'export') html = previewScreen(p, 'A', true);
  else html = libraryScreen() + (name === 'new' ? newModal() : '');
  if (name !== 'new') ui.draft = null;
  app.innerHTML = html + (ui.toast ? `<div class="toast">${esc(ui.toast)}</div>` : '');
}
// Redraw only the artwork while typing, so inputs keep focus.
function liveUpdate() {
  const live = document.getElementById('live');
  if (cur.name === 'sheet' && live) live.innerHTML = sheetScreen.live();
  if (cur.name === 'booklet' && live) { live.innerHTML = tiles(cur.p); document.getElementById('bar-title').textContent = cur.p.title; }
}

app.addEventListener('input', e => {
  const t = e.target, p = cur.p;
  if (t.dataset.draft) { ui.draft[t.dataset.draft] = t.value; return; }
  if (t.dataset.p) {
    p[t.dataset.p] = t.value;
    if (t.dataset.p === 'prefix') p.sheets.forEach((s, i) => { s.name = `${t.value} ${NUM[i]}`.trim(); });
    if (t.dataset.p === 'theme') return render();
  }
  if (t.dataset.s) p.sheets[cur.i][t.dataset.s] = t.dataset.s === 'zoom' ? +t.value : t.value;
  liveUpdate();
});

app.addEventListener('click', e => {
  const t = e.target.closest('[data-act]');
  if (!t) { if (ui.menu) { ui.menu = null; render(); } return; }
  const { act, v, id } = t.dataset, p = id ? find(id) : cur.p, s = p.sheets[cur.i];
  e.preventDefault();
  switch (act) {
    case 'menu': ui.menu = ui.menu === p.id ? null : p.id; break;
    case 'open': ui.menu = null; return go(`booklet/${p.id}`);
    case 'duplicate': {
      const copy = JSON.parse(JSON.stringify(p));
      copy.id = nextId++; copy.title = p.title + ' copy'; copy.edited = 'Just now';
      pockos.splice(pockos.indexOf(p) + 1, 0, copy); ui.menu = null; break;
    }
    case 'delete': pockos.splice(pockos.indexOf(p), 1); ui.menu = null; break;
    case 'draft-format': ui.draft.format = v; ui.draft.theme = FORMATS[v].themes[0][0]; break;
    case 'draft-theme': ui.draft.theme = v; break;
    case 'create': {
      const d = ui.draft, title = d.title || 'Untitled Pocko', sub = d.subtitle || 'Subtitle';
      const n = d.format === 'booklet' ? makeBooklet(title, sub, 'JUMB\nCo & Goods', [], 0)
        : makeFlipper(title, sub, title.split(' ').pop(), { pattern: SPINE_PATTERNS[pockos.length % 6], color: COLORS[pockos.length % 6] }, 'maze', 0, 'Page');
      n.theme = d.theme; n.edited = 'Just now'; pockos.unshift(n); return go(`booklet/${n.id}`);
    }
    case 'fill': p.sheets.forEach((x, i) => { if (!x.art) x.art = { kind: p.format === 'booklet' ? 'doodle' : 'maze', seed: p.id * 100 + i * 7 + 3, file: FILES[i % 8] }; }); break;
    case 'spine': p.spine.pattern = v; break;
    case 'spine-color': p.spine.color = v; break;
    case 'set': s[t.dataset.k] = v; break;
    case 'picker-open': ui.picker = true; break;
    case 'picker-close': ui.picker = false; break;
    case 'pick': s.art = { kind: p.format === 'booklet' ? 'doodle' : 'maze', seed: 900 + +t.dataset.n * 13, file: FILES[+t.dataset.n] }; ui.picker = false; break;
    case 'clear-art': s.art = null; break;
    case 'all-text': p.sheets.forEach(x => { x.text = s.text; }); render(); return toast('Text copied to all 11 spreads');
    case 'all-art': p.sheets.forEach(x => { x.art = { ...s.art }; x.fit = s.fit; x.zoom = s.zoom; }); render(); return toast('Art copied to all 11 spreads');
    case 'side': return go(`preview/${p.id}/${v}`);
    case 'guides': ui.guides = !ui.guides; break;
    case 'export': go(`preview/${p.id}/A`); return toast(v);
    case 'noop': return toast('Opens the file picker');
  }
  render();
});

// Drag a sheet or spread onto another to move it there.
let dragFrom = null;
app.addEventListener('dragstart', e => { const l = e.target.closest('[data-leaf]'); if (l) dragFrom = +l.dataset.leaf; });
app.addEventListener('dragover', e => { const l = e.target.closest('[data-leaf]'); if (l && dragFrom !== null) { e.preventDefault(); l.classList.add('dragover'); } });
app.addEventListener('dragleave', e => { const l = e.target.closest('[data-leaf]'); if (l) l.classList.remove('dragover'); });
app.addEventListener('drop', e => {
  const l = e.target.closest('[data-leaf]');
  if (!l || dragFrom === null) return;
  e.preventDefault();
  const s = cur.p.sheets; s.splice(+l.dataset.leaf, 0, s.splice(dragFrom, 1)[0]);
  dragFrom = null; render();
});

function fit() {
  const k = Math.min(1, (innerWidth - 40) / 1180, (innerHeight - 40) / 820);
  document.getElementById('device').style.transform = `scale(${k})`;
}
addEventListener('resize', fit); addEventListener('hashchange', () => { ui.menu = null; ui.picker = false; render(); });
fit(); render();
