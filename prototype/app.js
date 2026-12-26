// Screen flow mock. State lives in memory only; reload to reset.
// Routes: #library  #new  #booklet/ID  #sheet/ID/N  #preview/ID/A|B  #export/ID
const NUM = ['One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven'];
const COLORS = ['#2b2f7a', '#a3341f', '#1f6f4a', '#8a5a00', '#6b2a7a', '#1d1d1f'];
const FILES = ['maze_forest.png', 'maze_spiral.png', 'maze_chase.png', 'maze_tentacles.png', 'maze_spikes.png', 'maze_cages.png', 'maze_webs.png', 'maze_bonus.png'];
let nextId = 1, ui = { menu: null, picker: false, guides: true, toast: null, draft: null };

function makePocko(title, subtitle, spineText, spine, artKind, filled, prefix = 'Night') {
  const id = nextId++;
  return {
    id, title, subtitle, spineText, spine, theme: 'flippin', format: 'flipper', prefix, version: 'v12-26-2026', edited: 'Today',
    sheets: NUM.map((n, i) => ({
      name: `${prefix} ${n}`, side: 'left', back: 'dots', fit: 'fit', zoom: 1,
      art: i < filled ? { kind: artKind, seed: id * 100 + i * 7 + 3, file: artKind === 'maze' ? FILES[i] : `sheet_0${i + 1}.png` } : null,
    })),
  };
}
const pockos = [
  makePocko('Flippin Maze', "Let's see\nWhere it all leads", 'Creation', { pattern: 'waves', color: COLORS[0] }, 'maze', 7),
  makePocko('Flippin Tuplet', 'Lets just disagree\nTo disagree', 'Tuplet', { pattern: 'zig', color: COLORS[1] }, 'doodle', 7),
  makePocko('Maze Book 2', 'More places\nTo get lost', 'Mazes', { pattern: 'scales', color: COLORS[2] }, 'maze', 3, 'Maze'),
];
pockos[1].edited = 'Dec 20'; pockos[2].edited = 'Dec 18';
const find = id => pockos.find(p => p.id === +id) || pockos[0];
const app = document.getElementById('app');
const go = h => { location.hash = h; };
function toast(msg) { ui.toast = msg; render(); setTimeout(() => { ui.toast = null; render(); }, 1800); }

// ---------- screens ----------
function libraryScreen() {
  const items = pockos.map(p => `
    <div class="lib-item">
      <a href="#booklet/${p.id}"><div class="card">${leafSVG(p, -1)}</div>
        <div class="name">${esc(p.title)}</div><div class="meta">${p.sheets.filter(s => s.art).length}/7 sheets · ${p.edited}</div></a>
      <button class="more" data-act="menu" data-id="${p.id}" aria-label="More">•••</button>
      ${ui.menu === p.id ? `<div class="menu"><button data-act="open" data-id="${p.id}">Open</button><button data-act="duplicate" data-id="${p.id}">Duplicate</button><button class="danger" data-act="delete" data-id="${p.id}">Delete</button></div>` : ''}
    </div>`).join('');
  return `<div class="bar"><div class="grow"></div><a class="btn primary" href="#new">＋ New Pocko</a></div>
    <div class="body"><div class="main"><h1 class="big-title">Pockos</h1>
      <div class="lib-grid">${items}<a class="new-tile" href="#new"><b>＋</b>New Pocko</a></div></div></div>`;
}

function newModal() {
  const d = ui.draft || (ui.draft = { title: '', subtitle: '', theme: 'flippin' });
  return `<div class="scrim"><div class="modal">
    <div class="bar"><a class="btn ghost" href="#library">Cancel</a><div class="grow"></div><h1>New Pocko</h1><div class="grow"></div><button class="primary" data-act="create">Create</button></div>
    <div class="content">
      <h3>Format</h3>
      <div class="choices">
        <button class="choice on"><b>Flipper</b><small>8 leaves, top spine, 2.5 × 3.5 in cards, one Letter sheet</small></button>
        <button class="choice" disabled><b>Side-fold booklet</b><small>Content on both sides of each page · later</small></button>
      </div>
      <h3>Theme</h3>
      <div class="choices">
        <button class="choice ${d.theme === 'flippin' ? 'on' : ''}" data-act="draft-theme" data-v="flippin"><b>Flippin</b><small>Score track overlay, team / week / date title page</small></button>
        <button class="choice ${d.theme === 'plain' ? 'on' : ''}" data-act="draft-theme" data-v="plain"><b>Plain</b><small>Label only, no overlay</small></button>
      </div>
      <h3>Details</h3>
      <label class="field"><span>Title</span><input type="text" data-draft="title" value="${esc(d.title)}" placeholder="Flippin Maze"></label>
      <label class="field"><span>Subtitle</span><textarea data-draft="subtitle" placeholder="Two short lines">${esc(d.subtitle)}</textarea></label>
    </div></div></div>`;
}

function bookletScreen(p) {
  const leaves = [`<a class="leaf" href="#preview/${p.id}/A"><div class="card">${leafSVG(p, -1)}</div><div class="cap"><b>Title page</b></div></a>`]
    .concat(p.sheets.map((s, i) => `<a class="leaf" draggable="true" data-leaf="${i}" href="#sheet/${p.id}/${i}"><div class="card">${leafSVG(p, i)}</div><div class="cap"><b>${esc(s.name)}</b><i>${i + 1}</i></div></a>`)).join('');
  const empty = p.sheets.filter(s => !s.art).length;
  return `<div class="bar"><a class="btn ghost" href="#library">‹ Library</a><h1 id="bar-title">${esc(p.title)}</h1><span class="sub">Flipper · ${p.theme === 'flippin' ? 'Flippin' : 'Plain'}</span><div class="grow"></div>
      <button data-act="fill" data-id="${p.id}" ${empty ? '' : 'disabled'}>Fill from files…</button><a class="btn primary" href="#preview/${p.id}/A">Print preview</a></div>
    <div class="body"><div class="main"><div class="leaf-grid" id="live">${leaves}</div><p class="hint" style="text-align:center;margin-top:18px">Tap a sheet to edit it · drag to reorder</p></div>
    <div class="inspector">
      <h3>Title page</h3>
      <label class="field"><span>Title</span><input type="text" data-p="title" value="${esc(p.title)}"></label>
      <label class="field"><span>Subtitle</span><textarea data-p="subtitle">${esc(p.subtitle)}</textarea></label>
      <h3>Spine</h3>
      <div class="swatches">${SPINE_PATTERNS.map(k => `<button class="${p.spine.pattern === k ? 'on' : ''}" data-act="spine" data-v="${k}" aria-label="${k}">${wrap(spineInner({ spine: { pattern: k, color: p.spine.color }, spineText: '' }, 120, 40, false), 120, 40)}</button>`).join('')}</div>
      <div class="colors">${COLORS.map(c => `<button class="${p.spine.color === c ? 'on' : ''}" style="background:${c}" data-act="spine-color" data-v="${c}" aria-label="colour"></button>`).join('')}</div>
      <p class="hint">Or <a href="#" data-act="noop">choose a spine image…</a></p>
      <label class="field" style="margin-top:10px"><span>Spine text</span><input type="text" data-p="spineText" value="${esc(p.spineText)}"></label>
      <h3>Sheets</h3>
      <label class="field"><span>Name pattern (name + number)</span><input type="text" data-p="prefix" value="${esc(p.prefix)}"></label>
      <label class="field"><span>Theme</span><select data-p="theme"><option value="flippin" ${p.theme === 'flippin' ? 'selected' : ''}>Flippin</option><option value="plain" ${p.theme === 'plain' ? 'selected' : ''}>Plain</option></select></label>
      <label class="field"><span>Version stamp (back cover)</span><input type="text" data-p="version" value="${esc(p.version)}"></label>
    </div></div>`;
}

function sheetScreen(p, i) {
  const s = p.sheets[i];
  const stage = () => `<figure class="front"><div class="card">${frontSVG(p, i)}</div><figcaption>Front · 2.5 × 3.5 in</figcaption></figure>
    <figure class="back"><div class="card">${backSVG(p, i)}</div><figcaption>Back sheet</figcaption></figure>`;
  sheetScreen.live = stage;
  const seg = (key, opts) => `<div class="seg">${opts.map(([v, l]) => `<button class="${s[key] === v ? 'on' : ''}" data-act="set" data-k="${key}" data-v="${v}">${l}</button>`).join('')}</div>`;
  const picker = ui.picker ? `<div class="scrim"><div class="modal" style="width:440px">
      <div class="bar"><button class="ghost" data-act="picker-close">Cancel</button><div class="grow"></div><h1>Dropbox › Maze</h1><div class="grow"></div><span style="width:60px"></span></div>
      <div class="content"><div class="list">${FILES.map((f, n) => `<button data-act="pick" data-n="${n}"><span class="ico">▦</span><span><b>${f}</b><small>PNG · transparent · 750 × 1050</small></span></button>`).join('')}</div></div></div></div>` : '';
  return `<div class="bar"><a class="btn ghost" href="#booklet/${p.id}">‹ ${esc(p.title)}</a><h1>${esc(s.name)}</h1><span class="sub">Sheet ${i + 1} of 7</span><div class="grow"></div>
      <a class="btn" href="#sheet/${p.id}/${(i + 6) % 7}">‹ Prev</a><a class="btn" href="#sheet/${p.id}/${(i + 1) % 7}">Next ›</a></div>
    <div class="body"><div class="main"><div class="sheet-stage" id="live">${stage()}</div></div>
    <div class="inspector">
      <h3>Art</h3>
      ${s.art ? `<div class="filechip"><span>▦ ${s.art.file}</span><button data-act="clear-art">Remove</button></div>` : ''}
      <button class="${s.art ? '' : 'primary'}" data-act="picker-open" style="width:100%;justify-content:center">${s.art ? 'Replace art…' : 'Choose art…'}</button>
      <div style="margin-top:12px">${seg('fit', [['fit', 'Fit'], ['fill', 'Fill']])}</div>
      <label class="field" style="margin-top:10px"><span>Zoom</span><input type="range" min="0.6" max="1.6" step="0.02" value="${s.zoom}" data-s="zoom"></label>
      <h3>Label</h3>
      <label class="field"><span>Name (also labels the back sheet)</span><input type="text" data-s="name" value="${esc(s.name)}"></label>
      ${seg('side', [['left', 'Left'], ['right', 'Right']])}
      <h3>Back sheet</h3>
      ${seg('back', [['dots', 'Dot grid'], ['lines', 'Lined'], ['blank', 'Blank']])}
      <p class="hint">Or <a href="#" data-act="noop">choose a back-sheet image…</a></p>
    </div></div>${picker}`;
}

function previewScreen(p, side, exporting) {
  const exp = exporting ? `<div class="scrim"><div class="modal" style="width:440px">
      <div class="bar"><div class="grow"></div><h1>Export “${esc(p.title)}”</h1><div class="grow"></div><a class="btn ghost" href="#preview/${p.id}/${side}">Done</a></div>
      <div class="content"><div class="list">
        <button data-act="export" data-v="Saved ${esc(p.title)}.pdf to Files"><span class="ico">⤓</span><span><b>Save print PDF</b><small>2 pages, Letter landscape · Files or Dropbox</small></span></button>
        <button data-act="export" data-v="Sent to printer"><span class="ico">⎙</span><span><b>Print</b><small>Double sided, flip on long edge</small></span></button>
        <button data-act="export" data-v="Exported 7 card PNGs"><span class="ico">▦</span><span><b>Export cards as images</b><small>7 fronts as PNG, 2.5 × 3.5 in</small></span></button>
      </div></div></div></div>` : '';
  return `<div class="bar"><a class="btn ghost" href="#booklet/${p.id}">‹ ${esc(p.title)}</a><h1>Print preview</h1><div class="grow"></div>
      <div class="seg" style="width:180px"><button class="${side === 'A' ? 'on' : ''}" data-act="side" data-v="A">Side A</button><button class="${side === 'B' ? 'on' : ''}" data-act="side" data-v="B">Side B</button></div>
      <div class="grow"></div><button data-act="guides">${ui.guides ? 'Hide' : 'Show'} guides</button><a class="btn primary" href="#export/${p.id}">Export…</a></div>
    <div class="body"><div class="main" style="padding-top:18px"><div class="paper">${sheetSVG(p, side, ui.guides)}</div>
      <div class="legend"><span>Letter, landscape · print double sided, flip on long edge</span>${ui.guides ? '<span><i style="color:#e11d74"></i>Cut</span><span><i style="color:#0891b2"></i>Fold</span>' : ''}</div></div></div>${exp}`;
}

// ---------- routing ----------
let cur = {};
function render() {
  const [name = 'library', a, b] = location.hash.slice(1).split('/');
  const p = find(a);
  cur = { name, p, i: +b || 0, side: b === 'B' ? 'B' : 'A' };
  let html;
  if (name === 'booklet') html = bookletScreen(p);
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
  if (cur.name === 'booklet' && live) {
    live.querySelectorAll('.card').forEach((c, n) => { c.innerHTML = leafSVG(cur.p, n - 1); });
    live.querySelectorAll('.cap b').forEach((c, n) => { if (n) c.textContent = cur.p.sheets[n - 1].name; });
    document.getElementById('bar-title').textContent = cur.p.title;
  }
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
  const { act, v, id } = t.dataset, p = id ? find(id) : cur.p;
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
    case 'draft-theme': ui.draft.theme = v; break;
    case 'create': {
      const d = ui.draft, n = makePocko(d.title || 'Untitled Pocko', d.subtitle || 'Subtitle', (d.title || 'Pocko').split(' ').pop(),
        { pattern: SPINE_PATTERNS[pockos.length % 6], color: COLORS[pockos.length % 6] }, 'maze', 0, 'Page');
      n.theme = d.theme; n.edited = 'Just now'; pockos.unshift(n); return go(`booklet/${n.id}`);
    }
    case 'fill': p.sheets.forEach((s, i) => { if (!s.art) s.art = { kind: 'maze', seed: p.id * 100 + i * 7 + 3, file: FILES[i] }; }); break;
    case 'spine': p.spine.pattern = v; break;
    case 'spine-color': p.spine.color = v; break;
    case 'set': p.sheets[cur.i][t.dataset.k] = v; break;
    case 'picker-open': ui.picker = true; break;
    case 'picker-close': ui.picker = false; break;
    case 'pick': p.sheets[cur.i].art = { kind: 'maze', seed: 900 + +t.dataset.n * 13, file: FILES[+t.dataset.n] }; ui.picker = false; break;
    case 'clear-art': p.sheets[cur.i].art = null; break;
    case 'side': return go(`preview/${p.id}/${v}`);
    case 'guides': ui.guides = !ui.guides; break;
    case 'export': go(`preview/${p.id}/A`); return toast(v);
    case 'noop': return toast('Opens the file picker');
  }
  render();
});

// Drag a sheet onto another to move it there.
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
