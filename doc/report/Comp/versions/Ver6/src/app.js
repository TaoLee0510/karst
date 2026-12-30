(function () {
  'use strict';
  const D = JSON.parse(document.getElementById('data').textContent);
  const COL = { ks: '#eb6834', ak: '#2a78d6', paper: '#898781', ends: '#1baf7a', anch: '#eb6834', ss: '#6250d6', pw: '#e87ba4' };
  const NS = 'http://www.w3.org/2000/svg';

  // ------------------------------------------------------------------ helpers
  // Labels of the fits as the benchmark writes them (benchmark/paper/R/labels.R):
  // LBL.ks KARST, LBL.ak alfak dev2@<commit>, LBL.paper the paper's fits. Keys: ks = KARST
  // (default model), ak = alfak (rerun), paper, pw / ss = KARST pairwise / state space.
  // Shown text names alfak without its commit, which the page states once.
  const LBL = D.labels;
  const esc = (t) => t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const RE_AK = new RegExp(esc(LBL.ak), 'g'), RE_PAPER = new RegExp(esc(LBL.paper), 'g');
  const disp = (v) => (typeof v === 'string' ? v.replace(RE_PAPER, 'paper\'s fits').replace(RE_AK, 'alfak') : v);
  const SHOWN = new Set(['data-tip', 'title', 'aria-label']);
  function h(tag, attrs, ...kids) {
    const e = document.createElement(tag);
    for (const [k, v] of Object.entries(attrs || {})) {
      if (v == null || v === false) continue;
      if (k === 'class') e.className = v;
      else if (k === 'html') e.innerHTML = disp(v);
      else e.setAttribute(k, v === true ? '' : SHOWN.has(k) ? disp(v) : v);
    }
    for (const c of kids) if (c != null) e.append(c.nodeType ? c : document.createTextNode(disp(String(c))));
    return e;
  }
  function s(tag, attrs, parent) {
    const e = document.createElementNS(NS, tag);
    for (const [k, v] of Object.entries(attrs || {})) {
      if (v == null) continue;
      if (k === 'text') e.textContent = disp(v); else e.setAttribute(k, SHOWN.has(k) ? disp(v) : v);
    }
    if (parent) parent.appendChild(e);
    return e;
  }
  const isNum = (v) => typeof v === 'number' && isFinite(v);
  const f2 = (v) => (isNum(v) ? v.toFixed(2) : '–');
  const f3 = (v) => (isNum(v) ? v.toFixed(3) : '–');
  const pc = (v) => (isNum(v) ? Math.round(v * 100) + '%' : '–');
  const SUP = { '-': '⁻', 0: '⁰', 1: '¹', 2: '²', 3: '³', 4: '⁴', 5: '⁵', 6: '⁶', 7: '⁷', 8: '⁸', 9: '⁹' };
  function sci(v, digits) {
    if (!isNum(v) || v === 0) return String(v);
    const e = Math.floor(Math.log10(Math.abs(v)));
    const m = v / Math.pow(10, e);
    const ms = digits == null ? String(+m.toFixed(1)) : m.toFixed(digits);
    return (ms === '1' ? '' : ms + '×') + '10' + String(e).split('').map((c) => SUP[c]).join('');
  }
  function pv(p) {
    if (!isNum(p)) return '–';
    if (p < 1e-4) return '< 10' + String(Math.floor(Math.log10(p)) + 1).split('').map((c) => SUP[c]).join('');
    return p < 0.001 ? p.toFixed(4) : p.toFixed(3);
  }
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

  // ------------------------------------------------------------------ tooltip
  const tip = document.getElementById('tip');
  function placeTip(e) {
    const pad = 14;
    const r = tip.getBoundingClientRect();
    let x = e.clientX + pad, y = e.clientY + pad;
    if (x + r.width > innerWidth - 8) x = e.clientX - r.width - pad;
    if (y + r.height > innerHeight - 8) y = e.clientY - r.height - pad;
    tip.style.left = x + 'px'; tip.style.top = y + 'px';
  }
  document.addEventListener('pointermove', (e) => {
    const t = e.target && e.target.closest ? e.target.closest('[data-tip]') : null;
    if (!t) { tip.hidden = true; return; }
    tip.innerHTML = t.getAttribute('data-tip');
    tip.hidden = false;
    placeTip(e);
  });
  document.addEventListener('scroll', () => { tip.hidden = true; }, { passive: true });

  // ------------------------------------------------------------------ controls
  function seg(label, options, value, onChange) {
    const wrap = h('div', { class: 'control' }, label ? h('span', {}, label) : null);
    const g = h('div', { class: 'seg', role: 'group', 'aria-label': label || 'choice' });
    for (const o of options) {
      const b = h('button', { type: 'button', 'aria-pressed': String(o.value === value) }, o.label);
      if (o.value === value) b.classList.add('on');
      if (o.disabled) b.disabled = true;
      b.addEventListener('click', () => onChange(o.value));
      g.append(b);
    }
    wrap.append(g);
    return wrap;
  }
  function legend(series) {
    const l = h('div', { class: 'legend' });
    for (const sr of series) {
      const sw = h('i', { class: 'sw' + (sr.hollow ? ' hollow' : '') });
      if (!sr.hollow) sw.style.background = sr.color; else sw.style.borderColor = sr.color;
      l.append(h('span', {}, sw, sr.label));
    }
    return l;
  }
  function dataTable(el, cols, rows) {
    const d = h('details', { class: 'tbl' }, h('summary', {}, 'Numbers'));
    const t = h('table');
    t.append(h('tr', {}, ...cols.map((c) => h('th', {}, c))));
    for (const r of rows) t.append(h('tr', {}, ...r.map((v) => h('td', {}, v == null ? '–' : String(v)))));
    d.append(t);
    el.append(d);
  }

  // ------------------------------------------------------------------ scales and axes
  function lin(d0, d1, r0, r1) { const f = (v) => r0 + ((v - d0) / (d1 - d0)) * (r1 - r0); f.d = [d0, d1]; return f; }
  function logsc(d0, d1, r0, r1) {
    const a = Math.log(d0), b = Math.log(d1);
    const f = (v) => r0 + ((Math.log(Math.max(v, d0 * 1e-6)) - a) / (b - a)) * (r1 - r0);
    f.d = [d0, d1]; f.log = true; return f;
  }
  function niceTicks(a, b, n) {
    const span = b - a, raw = span / (n || 5);
    const mag = Math.pow(10, Math.floor(Math.log10(raw))), err = raw / mag;
    const step = (err >= 7.5 ? 10 : err >= 3.5 ? 5 : err >= 1.5 ? 2 : 1) * mag;
    const t = [];
    for (let v = Math.ceil(a / step - 1e-9) * step; v <= b + 1e-9; v += step) t.push(+v.toFixed(10));
    return t;
  }
  function logTicks(a, b) {
    const t = [];
    const ms = Math.log10(b / a) > 2.5 ? [1] : [1, 2, 5];
    for (let e = Math.floor(Math.log10(a)); e <= Math.ceil(Math.log10(b)); e++) {
      for (const m of ms) { const v = m * Math.pow(10, e); if (v >= a * 0.999 && v <= b * 1.001) t.push(v); }
    }
    return t;
  }
  function frame(el, height, m) {
    const box = h('div');
    el.append(box);
    const w = Math.max(320, box.clientWidth || el.clientWidth || 640);
    const svg = s('svg', { width: w, height: height, viewBox: `0 0 ${w} ${height}`, role: 'img' }, box);
    return { svg, w, h: height, m, iw: w - m.l - m.r, ih: height - m.t - m.b, box };
  }
  function yAxis(f, y, ticks, fmt, label) {
    const g = s('g', { class: 'grid' }, f.svg);
    for (const t of ticks) {
      const yy = y(t);
      s('line', { x1: f.m.l, x2: f.w - f.m.r, y1: yy, y2: yy }, g);
      s('text', { x: f.m.l - 8, y: yy + 4, 'text-anchor': 'end', class: 'tick', text: fmt(t) }, f.svg);
    }
    if (label) {
      const cy = f.m.t + f.ih / 2;
      s('text', { x: 14, y: cy, transform: `rotate(-90 14 ${cy})`, 'text-anchor': 'middle', class: 'axis-label', text: label }, f.svg);
    }
  }
  function baseline(f, yy) {
    s('line', { x1: f.m.l, x2: f.w - f.m.r, y1: yy, y2: yy, stroke: '#c3c2b7', 'stroke-width': 1 }, f.svg);
  }
  function multiText(svg, x, y, txt, cls, anchor) {
    const lines = String(txt).split('\n');
    lines.forEach((ln, i) => s('text', { x, y: y + i * 15, 'text-anchor': anchor || 'middle', class: cls || 'tick', text: ln }, svg));
  }
  function yScale(f, o) {
    const [a, b] = o.domain;
    return o.log ? logsc(a, b, f.m.t + f.ih, f.m.t) : lin(a, b, f.m.t + f.ih, f.m.t);
  }
  function refLines(f, y, refs) {
    for (const r of refs || []) {
      const yy = y(r.v);
      s('line', { x1: f.m.l, x2: f.w - f.m.r, y1: yy, y2: yy, stroke: r.color || '#52514e', 'stroke-width': 1.25, 'stroke-dasharray': r.dash || null }, f.svg);
      if (r.label) s('text', { x: f.w - f.m.r - 4, y: yy - 5, 'text-anchor': 'end', class: 'axis-label', text: r.label }, f.svg);
    }
  }
  function mark(svg, x, yv, ylo, yhi, color, hollow, tipHtml, r) {
    const g = s('g', { 'data-tip': tipHtml }, svg);
    if (ylo != null && yhi != null) s('line', { x1: x, x2: x, y1: ylo, y2: yhi, stroke: color, 'stroke-width': 2, 'stroke-linecap': 'round', opacity: 0.85 }, g);
    s('circle', { cx: x, cy: yv, r: r || 5, fill: hollow ? '#fcfcfb' : color, stroke: hollow ? color : '#fcfcfb', 'stroke-width': hollow ? 2.2 : 2 }, g);
    const top = Math.min(yv, ylo == null ? yv : Math.min(ylo, yhi)) - 6;
    const bot = Math.max(yv, ylo == null ? yv : Math.max(ylo, yhi)) + 6;
    s('rect', { x: x - 9, y: top, width: 18, height: Math.max(12, bot - top), class: 'hit' }, g);
    return g;
  }

  // dot-and-range chart over categories, series dodged within a category
  function dotRange(el, o) {
    const f = frame(el, o.height || 300, { t: 14, r: 14, b: o.bottom || 54, l: 60 });
    const y = yScale(f, o.y);
    const ticks = o.y.ticks || (o.y.log ? logTicks(o.y.domain[0], o.y.domain[1]) : niceTicks(o.y.domain[0], o.y.domain[1], 5));
    yAxis(f, y, ticks, o.y.fmt || ((v) => String(v)), o.y.label);
    baseline(f, f.m.t + f.ih);
    refLines(f, y, o.refs);
    const bw = f.iw / o.cats.length, ns = o.series.length;
    const step = Math.min(24, (bw * 0.75) / Math.max(1, ns));
    const [d0, d1] = o.y.domain;
    o.cats.forEach((c, i) => {
      const cx = f.m.l + bw * (i + 0.5);
      multiText(f.svg, cx, f.m.t + f.ih + 20, c.label, 'tick');
      o.series.forEach((sr, j) => {
        const r = o.rows.find((q) => q.cat === c.key && q.s === sr.key);
        if (!r || !isNum(r.v)) return;
        const x = cx + (j - (ns - 1) / 2) * step;
        const cl = (v) => (isNum(v) ? y(clamp(v, d0, d1)) : null);
        mark(f.svg, x, cl(r.v), cl(r.lo), cl(r.hi), sr.color, sr.hollow || r.hollow, r.tip);
      });
    });
    return f;
  }

  // lines over ordered categories, with optional ranges
  function lineChart(el, o) {
    const f = frame(el, o.height || 300, { t: 14, r: 18, b: o.bottom || 50, l: 60 });
    const y = yScale(f, o.y);
    const ticks = o.y.ticks || (o.y.log ? logTicks(o.y.domain[0], o.y.domain[1]) : niceTicks(o.y.domain[0], o.y.domain[1], 5));
    yAxis(f, y, ticks, o.y.fmt || ((v) => String(v)), o.y.label);
    baseline(f, f.m.t + f.ih);
    refLines(f, y, o.refs);
    const n = o.cats.length, bw = f.iw / n;
    const xc = (i) => f.m.l + bw * (i + 0.5);
    o.cats.forEach((c, i) => multiText(f.svg, xc(i), f.m.t + f.ih + 20, c.label, 'tick'));
    if (o.x && o.x.label) s('text', { x: f.m.l + f.iw / 2, y: f.h - 4, 'text-anchor': 'middle', class: 'axis-label', text: o.x.label }, f.svg);
    const ns = o.series.length, dodge = o.dodge == null ? 7 : o.dodge;
    const [d0, d1] = o.y.domain;
    o.series.forEach((sr, j) => {
      const off = (j - (ns - 1) / 2) * dodge;
      const pts = [];
      o.cats.forEach((c, i) => {
        const r = o.rows.find((q) => q.s === sr.key && q.x === c.key);
        if (r && isNum(r.v)) pts.push({ x: xc(i) + off, r });
      });
      if (pts.length > 1 && !sr.noLine) {
        const segs = sr.lineUntil ? pts.filter((p) => !p.r.noLine) : pts;
        s('path', { d: segs.map((p, k) => (k ? 'L' : 'M') + p.x + ',' + y(clamp(p.r.v, d0, d1))).join(''), fill: 'none', stroke: sr.color, 'stroke-width': 2, 'stroke-linejoin': 'round', 'stroke-linecap': 'round', opacity: sr.hollow ? 0.55 : 1 }, f.svg);
      }
      for (const p of pts) {
        const cl = (v) => (isNum(v) ? y(clamp(v, d0, d1)) : null);
        mark(f.svg, p.x, cl(p.r.v), cl(p.r.lo), cl(p.r.hi), sr.color, sr.hollow || p.r.hollow, p.r.tip);
      }
    });
    return f;
  }

  // ------------------------------------------------------------------ registry
  const RENDER = {};
  function register(name, fn) {
    document.querySelectorAll(`[data-viz="${name}"],[data-widget="${name}"]`).forEach((el) => {
      const r = () => { el.innerHTML = ''; fn(el); };
      (RENDER[name] = RENDER[name] || []).push(r);
    });
  }
  function rerender(...names) { for (const n of names) (RENDER[n] || []).forEach((r) => r()); }
  function renderAll() { Object.keys(RENDER).forEach((n) => rerender(n)); }

  const ST = {
    stab: { metric: 'wasserstein' },
    cost: { measure: 'time' },
    meth: { group: 'land' },
    series: 'anchored',
  };
  const LAMBDAS = [0.2, 0.4, 0.8, 1.6];
  const MEASURE = { r: 'Pearson r', rho: 'Spearman ρ', R: 'rescaled R²' };
  const SUBSET = { '': 'all karyotypes', fq: 'frequent karyotypes', nn: 'karyotypes 1 step from a frequent one', d2: 'karyotypes 2 steps away' };

  // ------------------------------------------------------------------ summary-table panels (methods chart)
  const P = {
    ws: 'Salehi: share of daughters where the forecast beats the parent (wasserstein)',
    eu: 'Salehi: share of daughters where the forecast beats the parent (euclidean)',
    nov: 'Salehi: novel karyotypes, fitness predicts emergence',
    r: 'ABM: landscape Pearson r',
    mr: 'Missegregation: landscape Pearson r',
    fe: 'ABM: forecast beats baseline, passage 10 (euclidean)',
    fw: 'ABM: forecast beats baseline, passage 10 (wasserstein)',
  };
  const accRow = (panel, x, method) => D.acc.find((d) => d.panel === panel && d.x === x && d.method === method);
  function accTip(label, r, vs) {
    let t = `<b>${label}</b><br>${f2(r.value)} (interval ${f2(r.lo)} to ${f2(r.hi)})<br>${r.pairs} paired inputs`;
    if (vs === 'ak' && isNum(r.better_than_alfak)) t += `<br>better than alfak on ${pc(r.better_than_alfak)}, worse on ${pc(r.worse_than_alfak)}; p = ${pv(r.p_vs_alfak)}`;
    if (vs === 'anch' && isNum(r.better_than_anchored)) t += `<br>vs anchored: better on ${pc(r.better_than_anchored)}, worse on ${pc(r.worse_than_anchored)}; p = ${pv(r.p_vs_anchored)}`;
    return t;
  }




  register('cost', (el) => {
    const st = ST.cost;
    const M = {
      time: { title: 'Time per fit (minutes, log scale)', label: 'minutes', log: true, v: (r) => [r.time_median_s / 60, r.time_q10_s / 60, r.time_q90_s / 60], fmt: (v) => (v < 1 ? v.toFixed(1) : v.toFixed(0)), note: 'median; bars 10–90%' },
      memory: { title: 'Peak memory per task (GB, log scale)', label: 'GB', log: true, v: (r) => [r.memory_median_mb / 1024, r.memory_q10_mb / 1024, r.memory_q90_mb / 1024], fmt: (v) => (v < 1 ? v.toFixed(1) : v.toFixed(0)), note: 'median; bars 10–90%' },
      fail: { title: 'Failed fits (share of inputs × minobs)', label: 'share failed', log: false, v: (r) => [r.share_failed, r.share_failed_lo, r.share_failed_hi], fmt: (v) => pc(v), note: 'bars: 95% interval. Salehi failures are the same for both: no frequent karyotype at minobs 20' },
    }[st.measure];
    el.append(h('div', { class: 'viz-title' }, M.title));
    el.append(h('div', { class: 'viz-sub' }, M.note));
    el.append(h('div', { class: 'controls' }, seg('Show', [{ value: 'time', label: 'time' }, { value: 'memory', label: 'memory' }, { value: 'fail', label: 'failures' }], st.measure, (v) => { st.measure = v; rerender('cost'); })));
    const cats = [];
    for (const [src, name] of [['abm', 'Simulations'], ['misseg', 'Missegregation'], ['salehi', 'Salehi']]) {
      for (const g of ['2 time points', 'all time points']) cats.push({ key: src + '|' + g, label: name + '\n' + g, src, g });
    }
    const series = [{ key: 'karst', label: 'KARST', color: COL.ks }, { key: 'alfak', label: 'alfak', color: COL.ak }];
    const rows = [];
    for (const c of cats) for (const sr of series) {
      const r = D.perf.find((d) => d.source === c.src && d.group === c.g && d.method === sr.key);
      if (!r) continue;
      const [v, lo, hi] = M.v(r);
      rows.push({ cat: c.key, s: sr.key, v, lo, hi, lbl: c.label.replace('\n', ', '),
        tip: `<b>${sr.label} · ${c.label.replace('\n', ', ')}</b><br>${M.label}: ${M.fmt(v)} (${M.fmt(lo)} to ${M.fmt(hi)})<br>${r.fits} fits of ${r.inputs} inputs; failed ${r.failed}` });
    }
    el.append(legend(series));
    let dom;
    if (M.log) { const vals = rows.flatMap((r) => [r.lo, r.hi]).filter((v) => isNum(v) && v > 0); dom = [Math.pow(10, Math.floor(Math.log10(Math.min(...vals)))), Math.pow(10, Math.ceil(Math.log10(Math.max(...vals))))]; }
    else dom = [0, Math.max(0.1, Math.ceil(Math.max(...rows.map((r) => r.hi)) * 20) / 20)];
    dotRange(el, { cats, series, rows, y: { domain: dom, log: M.log, label: M.label, fmt: M.log ? (v) => (v >= 1 ? String(v) : String(v)) : (v) => pc(v) }, height: 300, bottom: 52 });
    dataTable(el, ['group', 'method', 'value', 'low', 'high'], rows.map((r) => [r.lbl, r.s, M.fmt(r.v), M.fmt(r.lo), M.fmt(r.hi)]));
  });




  // ------------------------------------------------------------------ charts laid out as the paper's figures
  // Colours as in the paper: viridis for the number of time points (Supp. Fig. 2a, Fig. 1g),
  // ggplot's default hues for the contexts of Fig. 4c, Okabe-Ito for the references of Fig. 2c.
  const INK2 = '#52514e';
  ST.s2 = { metric: 'r', design: 'all', subset: '' };
  ST.s3 = { design: '2', window: 8 };
  ST.f1 = { design: 'all' };

  function facet(el, o) {
    const box = h('div');
    el.append(box);
    const W = Math.max(360, box.clientWidth || el.clientWidth || 800);
    const nr = o.rows.length, nc = o.cols.length;
    const rowStrip = o.rows.some((r) => r.label), colStrip = o.cols.some((c) => c.label);
    const m = Object.assign({ l: 62, r: rowStrip ? 34 : 12, t: colStrip ? 30 : 8, b: 46 }, o.m || {});
    const gx = o.gapX == null ? 10 : o.gapX, gy = o.gapY == null ? 10 : o.gapY;
    const cw = (W - m.l - m.r - gx * (nc - 1)) / nc, ch = o.cellH || 150;
    const H = m.t + nr * ch + gy * (nr - 1) + m.b;
    const svg = s('svg', { width: W, height: H, viewBox: `0 0 ${W} ${H}`, role: 'img' }, box);
    if (colStrip) o.cols.forEach((c, j) => {
      const x = m.l + j * (cw + gx);
      s('rect', { x: x + 0.5, y: 2.5, width: cw - 1, height: 21, fill: '#fcfcfb', stroke: INK2, 'stroke-width': 1 }, svg);
      s('text', { x: x + cw / 2, y: 17.5, 'text-anchor': 'middle', class: 'strip', text: c.label }, svg);
    });
    if (rowStrip) o.rows.forEach((r, i) => {
      const y = m.t + i * (ch + gy), x = W - m.r + 8;
      s('rect', { x: x + 0.5, y: y + 0.5, width: 22, height: ch - 1, fill: '#fcfcfb', stroke: INK2, 'stroke-width': 1 }, svg);
      s('text', { x: x + 15, y: y + ch / 2, transform: `rotate(90 ${x + 15} ${y + ch / 2})`, 'text-anchor': 'middle', class: 'strip', text: r.label }, svg);
    });
    if (o.yLabel) { const cy = m.t + (nr * ch + gy * (nr - 1)) / 2; s('text', { x: 14, y: cy, transform: `rotate(-90 14 ${cy})`, 'text-anchor': 'middle', class: 'axis-label', text: o.yLabel }, svg); }
    if (o.xLabel) s('text', { x: m.l + (W - m.l - m.r) / 2, y: H - 6, 'text-anchor': 'middle', class: 'axis-label', text: o.xLabel }, svg);
    const cell = (i, j) => ({ x: m.l + j * (cw + gx), y: m.t + i * (ch + gy), w: cw, h: ch, left: j === 0, bottom: i === nr - 1 });
    return { svg, cell, W, H };
  }
  // ggplot theme_classic: axis lines and ticks, no grid
  function classicAxes(svg, c, o) {
    s('line', { x1: c.x, x2: c.x, y1: c.y, y2: c.y + c.h, stroke: INK2 }, svg);
    s('line', { x1: c.x, x2: c.x + c.w, y1: c.y + c.h, y2: c.y + c.h, stroke: INK2 }, svg);
    for (const t of o.yTicks || []) {
      const yy = o.y(t);
      s('line', { x1: c.x - 4, x2: c.x, y1: yy, y2: yy, stroke: INK2 }, svg);
      if (c.left) s('text', { x: c.x - 7, y: yy + 4, 'text-anchor': 'end', class: 'tick', text: (o.yFmt || String)(t) }, svg);
    }
    for (const t of o.xTicks || []) {
      s('line', { x1: t.x, x2: t.x, y1: c.y + c.h, y2: c.y + c.h + 4, stroke: INK2 }, svg);
      if (c.bottom && t.label != null) multiText(svg, t.x, c.y + c.h + 17, t.label, 'tick');
    }
  }
  function hline(svg, c, yy, color, dash) { s('line', { x1: c.x, x2: c.x + c.w, y1: yy, y2: yy, stroke: color, 'stroke-width': 1.3, 'stroke-dasharray': dash || null }, svg); }
  function vline(svg, c, xx, color, dash) { s('line', { x1: xx, x2: xx, y1: c.y, y2: c.y + c.h, stroke: color, 'stroke-width': 1.3, 'stroke-dasharray': dash || null }, svg); }
  function errBar(svg, x, ylo, yhi, color, cap) {
    s('line', { x1: x, x2: x, y1: ylo, y2: yhi, stroke: color, 'stroke-width': 1.8 }, svg);
    if (cap) for (const yy of [ylo, yhi]) s('line', { x1: x - cap, x2: x + cap, y1: yy, y2: yy, stroke: color, 'stroke-width': 1.8 }, svg);
  }
  function legendItems(items, title) {
    const l = h('div', { class: 'legend' });
    if (title) l.append(h('span', { style: 'font-weight:600;color:#0b0b0b' }, title));
    for (const it of items) {
      let sw;
      if (it.line) {
        sw = s('svg', { width: 26, height: 10 });
        s('line', { x1: 1, x2: 25, y1: 5, y2: 5, stroke: it.color, 'stroke-width': 2.5, 'stroke-dasharray': it.dash || null }, sw);
      } else {
        sw = h('i', { class: 'sw' + (it.square ? ' sq' : '') });
        sw.style.background = it.color;
      }
      l.append(h('span', {}, sw, it.label));
    }
    return l;
  }
  const quantile = (sorted, p) => { const i = (sorted.length - 1) * p, lo = Math.floor(i), hi = Math.ceil(i); return sorted[lo] + (sorted[hi] - sorted[lo]) * (i - lo); };

  // Supp. Fig. 2a ---------------------------------------------------------------
  function abmFit(row, n, design) {
    if (row === 'paper') return { fit: LBL.paper, window: n };
    return { fit: `${LBL[row]} ${design === 'ends' || n === 2 ? '2 time points' : 'all time points'}`, window: n };
  }

  // ------------------------------------------------------------------ KARST and alfak in the same panel
  // Panels follow the paper's figures but are split by number of time points, window,
  // wavelength or design; the methods are told apart by colour within each panel.
  const METH = [
    { key: 'paper', label: 'paper\'s fits (alfak main 4ad82b0)', color: '#898781', hollow: true },
    { key: 'ak', label: 'alfak dev2 (rerun)', color: COL.ak },
    { key: 'ks', label: 'KARST', color: COL.ks },
  ];
  const methLegend = (keys) => legendItems(METH.filter((m) => keys.includes(m.key)).map((m) => ({ label: m.label, color: m.color })));
  const methLineLegend = (keys) => legendItems(METH.filter((m) => keys.includes(m.key)).map((m) => ({ label: m.label, color: m.color, line: true, dash: m.hollow ? '5 3' : null })));
  const TP = [['2', '2 time points'], ['all', 'all time points']];
  const fitOf = (key, g) => (key === 'paper' ? LBL.paper : `${LBL[key]} ${g === '2' ? '2 time points' : 'all time points'}`);
  function pointMark(svg, x, yv, ylo, yhi, color, hollow, tipHtml, cap) {
    const g = s('g', { 'data-tip': tipHtml }, svg);
    if (ylo != null) errBar(g, x, ylo, yhi, color, cap == null ? 2.5 : cap);
    s('circle', { cx: x, cy: yv, r: 4, fill: hollow ? '#fcfcfb' : color, stroke: color, 'stroke-width': hollow ? 2 : 0 }, g);
    s('rect', { x: x - 6, y: Math.min(yv, ylo == null ? yv : yhi) - 5, width: 12, height: Math.abs((ylo == null ? yv : ylo) - (ylo == null ? yv : yhi)) + 10, class: 'hit' }, g);
  }

  // Supp. Fig. 2a: columns λ, rows number of time points, x minobs, colour method
  register('supp2a', (el) => {
    const st = ST.s2;
    const all = st.design === 'all';
    const meth = all ? ['paper', 'ak', 'ks'] : ['ak', 'ks'];
    el.append(h('div', { class: 'viz-title' }, `${MEASURE[st.metric]} of inferred vs true fitness, ${SUBSET[st.subset]} · ${all ? 'every time point of the window (the paper\'s design)' : 'first and last time point of the window only'}`));
    el.append(h('div', { class: 'viz-sub' }, 'After the paper\'s Supp. Fig. 2a. Points: median over the simulations; bars: 10th–90th percentile. Columns: wavelength λ; rows: ' + (all ? 'number of time points' : 'window length') + '; x-axis: minobs.'));
    const c = h('div', { class: 'controls' });
    c.append(seg('Metric', [{ value: 'r', label: 'Pearson r' }, { value: 'R', label: 'rescaled R²' }, { value: 'rho', label: 'Spearman ρ' }], st.metric, (v) => { st.metric = v; rerender('supp2a'); }));
    c.append(seg('Time points', [{ value: 'all', label: 'all (paper)' }, { value: 'ends', label: 'first and last only' }], st.design, (v) => { st.design = v; rerender('supp2a'); }));
    c.append(seg('Karyotypes', [{ value: '', label: 'all' }, { value: 'fq', label: 'frequent' }, { value: 'nn', label: '1 step' }, { value: 'd2', label: '2 steps' }], st.subset, (v) => { st.subset = v; rerender('supp2a'); }));
    el.append(c);
    el.append(methLegend(meth));
    const rows = [2, 4, 8].map((n) => ({ key: n, label: all ? `${n} time points` : `window of ${n}` }));
    const pts = [];
    for (const n of [2, 4, 8]) for (const w of LAMBDAS) for (const mo of [5, 10, 20]) for (const mk of meth) {
      const f = abmFit(mk, n, st.design);
      const d = D.supp2a.find((q) => q.fit === f.fit && q.window === f.window && q.w === w && q.minobs === mo);
      const pf = st.metric + st.subset;
      if (d) pts.push({ n, w, mo, mk, v: d[pf + '_median'], lo: d[pf + '_q10'], hi: d[pf + '_q90'], ns: d.n, fit: f.fit });
    }
    const lo = Math.max(-1, Math.floor(Math.min(...pts.map((p) => p.lo)) * 4) / 4);
    const F = facet(el, { rows, cols: LAMBDAS.map((w) => ({ key: w, label: `λ = ${w}` })), cellH: 140, gapY: 12, yLabel: MEASURE[st.metric], xLabel: 'minobs (frequent-karyotype threshold)' });
    rows.forEach((r, i) => LAMBDAS.forEach((w, j) => {
      const cl = F.cell(i, j);
      const y = lin(lo, 1, cl.y + cl.h - 4, cl.y + 4), bw = cl.w / 3;
      classicAxes(F.svg, cl, { y, yTicks: niceTicks(lo, 1, 4), yFmt: (v) => String(+v.toFixed(2)), xTicks: [5, 10, 20].map((mo, k) => ({ x: cl.x + bw * (k + 0.5), label: String(mo) })) });
      if (lo < 0) hline(F.svg, cl, y(0), '#e1e0d9');
      [5, 10, 20].forEach((mo, k) => meth.forEach((mk, t) => {
        const p = pts.find((q) => q.n === r.key && q.w === w && q.mo === mo && q.mk === mk);
        if (!p) return;
        const m = METH.find((q) => q.key === mk);
        const x = cl.x + bw * (k + 0.5) + (t - (meth.length - 1) / 2) * Math.min(12, bw / 4);
        pointMark(F.svg, x, y(clamp(p.v, lo, 1)), y(clamp(p.lo, lo, 1)), y(clamp(p.hi, lo, 1)), m.color, m.hollow,
          `<b>${m.label}</b><br>${r.label}, λ = ${w}, minobs ${mo}<br>${MEASURE[st.metric]} median ${f2(p.v)} (10–90%: ${f2(p.lo)} to ${f2(p.hi)})<br>${p.ns} simulations`);
      }));
    }));
    dataTable(el, ['method', 'time points / window', 'λ', 'minobs', 'median', '10%', '90%'], pts.map((p) => [p.mk, p.n, p.w, p.mo, f3(p.v), f3(p.lo), f3(p.hi)]));
  });

  // Supp. Fig. 3: one panel per window, boxes of both methods side by side
  register('supp3', (el) => {
    const st = ST.s3;
    const wins = st.design === '2' ? [2, 4, 8] : [4, 8];
    el.append(h('div', { class: 'viz-title' }, `Pearson correlation, true vs inferred fitness · ${st.design === '2' ? '2 time points' : 'all time points'}`));
    el.append(h('div', { class: 'viz-sub' }, 'After the paper\'s Supp. Fig. 3. Boxes: interquartile range; line: median; whiskers: 1.5 × IQR; dots: simulations (25 per rate). One panel per window.'));
    el.append(h('div', { class: 'controls' }, seg('Time points', [{ value: '2', label: '2' }, { value: 'all', label: 'all' }], st.design, (v) => { st.design = v; rerender('supp3'); })));
    const meth = [{ key: 'alfak', label: 'alfak', color: COL.ak }, { key: 'karst', label: 'KARST', color: COL.ks }];
    el.append(legendItems(meth.map((m) => ({ label: m.label, color: m.color, square: true }))));
    const rates = [...new Set(D.mis_box.map((d) => d.pmis))].sort((a, b) => a - b);
    const designs = wins.map((w) => (st.design === '2' ? `w${w}_ends` : `w${w}_all`));
    const sub = D.mis_box.filter((d) => designs.includes(d.design));
    const lo = Math.floor(Math.min(...sub.map((d) => d.r)) * 10) / 10;
    const F = facet(el, { rows: [{}], cols: wins.map((w) => ({ label: `window of ${w}` })), cellH: 250, gapX: 14, yLabel: 'Pearson r (true vs inferred)', xLabel: 'missegregation rate (per chromosome per division)' });
    const rows = [];
    wins.forEach((w, j) => {
      const cl = F.cell(0, j);
      const y = lin(lo, 1, cl.y + cl.h - 4, cl.y + 4), bw = cl.w / rates.length;
      classicAxes(F.svg, cl, { y, yTicks: niceTicks(lo, 1, 5), yFmt: (v) => v.toFixed(1), xTicks: rates.map((p, k) => ({ x: cl.x + bw * (k + 0.5), label: sci(p) })) });
      rates.forEach((p, k) => meth.forEach((m, t) => {
        const v = sub.filter((d) => d.design === designs[j] && d.pmis === p && d.method === m.key).map((d) => d.r).sort((a, b) => a - b);
        if (!v.length) return;
        const q1 = quantile(v, 0.25), md = quantile(v, 0.5), q3 = quantile(v, 0.75), iqr = q3 - q1;
        const wl = v.find((x) => x >= q1 - 1.5 * iqr), wh = [...v].reverse().find((x) => x <= q3 + 1.5 * iqr);
        const half = Math.min(11, bw * 0.18), cx = cl.x + bw * (k + 0.5) + (t - 0.5) * (half * 2 + 3);
        const g = s('g', { 'data-tip': `<b>${m.label}</b> · window of ${w} · rate ${sci(p)}<br>median ${f2(md)}, IQR ${f2(q1)} to ${f2(q3)}<br>${v.length} simulations` }, F.svg);
        s('line', { x1: cx, x2: cx, y1: y(wl), y2: y(q1), stroke: m.color, 'stroke-width': 1.4 }, g);
        s('line', { x1: cx, x2: cx, y1: y(q3), y2: y(wh), stroke: m.color, 'stroke-width': 1.4 }, g);
        s('rect', { x: cx - half, y: y(q3), width: half * 2, height: Math.max(1, y(q1) - y(q3)), fill: m.color, 'fill-opacity': 0.22, stroke: m.color, 'stroke-width': 1.4 }, g);
        s('line', { x1: cx - half, x2: cx + half, y1: y(md), y2: y(md), stroke: m.color, 'stroke-width': 2.4 }, g);
        v.forEach((x, i) => s('circle', { cx: cx + (((i * 37) % 17) / 16 - 0.5) * half * 1.4, cy: y(x), r: 1.8, fill: '#0b0b0b', opacity: 0.3 }, g));
        rows.push([m.label, w, sci(p), f3(md), f3(q1), f3(q3), v.length]);
      }));
    });
    dataTable(el, ['method', 'window', 'rate', 'median', 'Q1', 'Q3', 'n'], rows);
  });

  // Fig. 1g: columns λ, rows number of time points, one line per method
  register('fig1g', (el) => {
    const st = ST.f1;
    const all = st.design === 'all';
    const meth = all ? ['paper', 'ak', 'ks'] : ['ak', 'ks'];
    el.append(h('div', { class: 'viz-title' }, `Fraction of forecasts beating the no-evolution baseline · ${all ? 'every time point (the paper\'s design)' : 'first and last time point only'}`));
    el.append(h('div', { class: 'viz-sub' }, 'After the paper\'s Fig. 1g. Euclidean distance; per simulation the minobs with the best CV score, kept if it is > 0 (the paper\'s rule). Red dashed line: half.'));
    el.append(h('div', { class: 'controls' }, seg('Time points', [{ value: 'all', label: 'all (paper)' }, { value: 'ends', label: 'first and last only' }], st.design, (v) => { st.design = v; rerender('fig1g'); })));
    el.append(methLineLegend(meth));
    const rows = [2, 4, 8].map((n) => ({ key: n, label: all ? `${n} time points` : `window of ${n}` }));
    const lams = [0.4, 0.8];
    const F = facet(el, { rows, cols: lams.map((w) => ({ key: w, label: `λ = ${w}` })), cellH: 130, gapX: 16, gapY: 12, yLabel: 'beat baseline', xLabel: 'passage number' });
    const tab = [];
    rows.forEach((r, i) => lams.forEach((w, j) => {
      const cl = F.cell(i, j);
      const x = lin(1, 10, cl.x + 8, cl.x + cl.w - 8), y = lin(0, 1, cl.y + cl.h - 3, cl.y + 3);
      classicAxes(F.svg, cl, { y, yTicks: [0, 0.25, 0.5, 0.75, 1], yFmt: (v) => v.toFixed(2), xTicks: [2, 4, 6, 8, 10].map((p) => ({ x: x(p), label: String(p) })) });
      hline(F.svg, cl, y(0.5), '#d62728', '6 4');
      for (const mk of meth) {
        const m = METH.find((q) => q.key === mk);
        const f = abmFit(mk, r.key, st.design);
        const d = D.fig1g.filter((q) => q.fit === f.fit && q.window === f.window && q.w === w).sort((a, b) => a.passage - b.passage);
        if (!d.length) continue;
        s('path', { d: d.map((q, k) => (k ? 'L' : 'M') + x(q.passage) + ',' + y(q.fwin)).join(''), fill: 'none', stroke: m.color, 'stroke-width': m.hollow ? 2 : 2.6, 'stroke-dasharray': m.hollow ? '5 3' : null, 'stroke-linejoin': 'round' }, F.svg);
        for (const q of d) {
          s('circle', { cx: x(q.passage), cy: y(q.fwin), r: 7, class: 'hit', 'data-tip': `<b>${m.label}</b><br>${r.label}, λ = ${w}<br>passage ${q.passage}: ${pc(q.fwin)} of ${q.n} forecasts beat the baseline` }, F.svg);
          tab.push([m.label, r.key, w, q.passage, f3(q.fwin), q.n]);
        }
      }
    }));
    dataTable(el, ['method', 'time points / window', 'λ', 'passage', 'beat baseline', 'n'], tab);
  });

  // Fig. 2c: one panel per design, both methods and the references in each
  register('fig2c', (el) => {
    el.append(h('div', { class: 'viz-title' }, 'Fig. 2c · angle between predicted and observed change'));
    el.append(h('div', { class: 'viz-sub' }, 'Cumulative frequency; curves further left point the right way more often. The paper\'s own fits use all time points.'));
    const refs = [
      { label: 'forked (sister passages)', color: '#bdbdbd', vals: D.fig2c_ref.forked, step: true },
      { label: 'theoretical (random direction)', color: '#0b0b0b', dash: '6 4', vals: D.fig2c_ref.theoretical },
      { label: 'unrelated lineages', color: '#009E73', vals: D.fig2c_ref.unrelated },
    ];
    el.append(legendItems([...METH.map((m) => ({ label: m.label, color: m.color, line: true, dash: m.hollow ? '5 3' : null })), ...refs.map((l) => ({ label: l.label, color: l.color, dash: l.dash, line: true }))]));
    const F = facet(el, { rows: [{}], cols: TP.map((g) => ({ label: g[1] })), cellH: 230, gapX: 16, yLabel: 'cumulative frequency', xLabel: 'angle (degrees)' });
    TP.forEach((g, j) => {
      const cl = F.cell(0, j);
      const x = lin(0, 180, cl.x + 4, cl.x + cl.w - 4), y = lin(0, 1, cl.y + cl.h - 3, cl.y + 3);
      classicAxes(F.svg, cl, { y, yTicks: [0, 0.25, 0.5, 0.75, 1], yFmt: (v) => v.toFixed(2), xTicks: [0, 50, 100, 150].map((a) => ({ x: x(a), label: String(a) })) });
      const lines = [...refs, ...METH.filter((m) => m.key !== 'paper' || g[0] === 'all').map((m) => ({ label: m.label, color: m.color, dash: m.hollow ? '5 3' : null, vals: D.fig2c[fitOf(m.key, g[0])], step: true, main: true }))];
      for (const l of lines) {
        const v = l.vals || [];
        if (!v.length) continue;
        let d;
        if (l.step) {
          d = `M${x(0)},${y(0)}`;
          v.forEach((a, k) => { d += `H${x(a)}V${y((k + 1) / v.length)}`; });
          d += `H${x(180)}`;
        } else d = v.map((a, k) => (k ? 'L' : 'M') + x(clamp(a, 0, 180)) + ',' + y(k / (v.length - 1))).join('');
        const med = quantile([...v].sort((a, b) => a - b), 0.5);
        s('path', { d, fill: 'none', stroke: l.color, 'stroke-width': l.main ? 2.6 : 1.6, 'stroke-dasharray': l.dash || null, 'data-tip': `<b>${l.label}</b> · ${g[1]}<br>median ${med.toFixed(0)}°${l.step ? `, ${v.length} fits` : ''}` }, F.svg);
      }
    });
  });

  // Fig. 2d: one panel per design, both methods' points in each
  const rankOf = (v) => { const o = v.map((x, i) => [x, i]).sort((a, b) => a[0] - b[0]); const r = new Array(v.length); let i = 0; while (i < o.length) { let j = i; while (j + 1 < o.length && o[j + 1][0] === o[i][0]) j++; for (let k = i; k <= j; k++) r[o[k][1]] = (i + j) / 2 + 1; i = j + 1; } return r; };
  const spearman = (a, b) => { const ra = rankOf(a), rb = rankOf(b), n = a.length, ma = ra.reduce((u, x) => u + x, 0) / n, mb = rb.reduce((u, x) => u + x, 0) / n; let num = 0, da = 0, db = 0; for (let i = 0; i < n; i++) { num += (ra[i] - ma) * (rb[i] - mb); da += (ra[i] - ma) ** 2; db += (rb[i] - mb) ** 2; } return num / Math.sqrt(da * db); };
  // `src`: D.fig2d (each method's own selection) or D.fig2d_shared (the origins both keep).
  // A dot is one forecast: an origin (lineage and last training passage) scored at one daughter passage.
  function fig2dPanels(el, src, meths, mx, xLabel = 'actual distance') {
    const sets = TP.map((g) => METH.filter((m) => meths.includes(m.key) && (m.key !== 'paper' || g[0] === 'all')).map((m) => ({ m, pts: src[fitOf(m.key, g[0])] || [] })));
    const F = facet(el, { rows: [{}], cols: TP.map((g) => ({ label: g[1] })), cellH: 230, gapX: 16, yLabel: 'predicted distance', xLabel });
    const tab = [];
    TP.forEach((g, j) => {
      const cl = F.cell(0, j);
      const x = lin(0, mx, cl.x + 4, cl.x + cl.w - 4), y = lin(0, mx, cl.y + cl.h - 4, cl.y + 4), ticks = niceTicks(0, mx, 4);
      classicAxes(F.svg, cl, { y, yTicks: ticks, yFmt: String, xTicks: ticks.map((t) => ({ x: x(t), label: String(t) })) });
      s('line', { x1: x(0), y1: y(0), x2: x(mx), y2: y(mx), stroke: '#c3c2b7' }, F.svg);
      sets[j].forEach((z, k) => {
        for (const p of z.pts) {
          s('circle', { cx: x(p.base), cy: y(p.pred0), r: 4, fill: z.m.hollow ? '#fcfcfb' : z.m.color, stroke: z.m.hollow ? z.m.color : '#fcfcfb', 'stroke-width': z.m.hollow ? 1.8 : 1, opacity: 0.9, 'data-tip': `<b>${z.m.label}</b> · ${g[1]} · ${p.type || 'lineage not assigned'}<br>origin ${p.origin}<br>actual ${f2(p.base)}, predicted ${f2(p.pred0)}` }, F.svg);
          tab.push([z.m.label, g[1], p.type || '–', p.origin, f2(p.base), f2(p.pred0)]);
        }
        const rho = z.pts.length > 2 ? spearman(z.pts.map((p) => p.base), z.pts.map((p) => p.pred0)) : NaN;
        const origins = new Set(z.pts.map((p) => p.origin)).size;
        const ly = cl.y + cl.h - 12 - (sets[j].length - 1 - k) * 18, lx = cl.x + cl.w - 112;
        s('circle', { cx: lx, cy: ly - 4, r: 4, fill: z.m.hollow ? '#fcfcfb' : z.m.color, stroke: z.m.color, 'stroke-width': 1.8 }, F.svg);
        s('text', { x: lx + 10, y: ly, class: 'axis-label', text: `ρ = ${f2(rho)} · n = ${z.pts.length}`, 'data-tip': `<b>${z.m.label}</b> · ${g[1]}<br>${z.pts.length} forecasts from ${origins} origins` }, F.svg);
      });
    });
    dataTable(el, ['method', 'time points', 'lineage', 'origin', 'actual', 'predicted'], tab);
  }
  // one axis range for both versions of the figure
  const fig2dMax = () => Math.ceil(Math.max(...Object.values(D.fig2d).flatMap((pts) => pts.flatMap((p) => [p.base, p.pred0]))) * 2) / 2;
  register('fig2d', (el) => {
    el.append(h('div', { class: 'viz-title' }, 'Fig. 2d · predicted vs actual Wasserstein distance from the parent passage'));
    el.append(h('div', { class: 'viz-sub' }, 'One dot per forecast: an origin (a lineage\'s last training passage, the paper\'s selection) scored at a daughter passage. ρ: Spearman correlation; n: forecasts. Grey line: predicted = actual.'));
    el.append(methLegend(['paper', 'ak', 'ks']));
    fig2dPanels(el, D.fig2d, ['paper', 'ak', 'ks'], fig2dMax());
  });
  register('fig2d_shared', (el) => {
    el.append(h('div', { class: 'viz-title' }, 'Fig. 2d on the origins both methods keep'));
    el.append(h('div', { class: 'viz-sub' }, 'The same chart, restricted to the origins where both KARST and alfak have a fit with CV score above 0; each method keeps its own selected fit there. ρ: Spearman correlation; n: forecasts. Same axes as above.'));
    el.append(methLegend(['ak', 'ks']));
    fig2dPanels(el, D.fig2d_shared, ['ak', 'ks'], fig2dMax());
  });

  // forecasts against later passages (validation/sparse_joint/salehi_horizon)
  register('horizonGain', (el) => {
    const PAN = [
      { panel: '2 time points', arms: [{ key: 'ks', label: 'KARST (default)', color: COL.ks }, { key: 'free', label: 'KARST, no balance prior', color: '#898781', dash: true },
        { key: 'ak', label: 'alfak dev2 (rerun)', color: COL.ak }] },
      { panel: 'all time points', arms: [{ key: 'anch', label: 'anchored (default)', color: COL.anch }, { key: 'pw', label: 'pairwise', color: COL.pw },
        { key: 'ss', label: 'state space', color: COL.ss }, { key: 'ak', label: 'alfak dev2 (rerun)', color: COL.ak }] },
    ];
    // days ahead of the parent: one PDX passage is 15 days
    const H = ['<=15', '16-30', '31-60', '>60'];
    const HL = { '<=15': '≤ 15', '16-30': '16–30', '31-60': '31–60', '>60': '> 60' };
    el.append(h('div', { class: 'viz-title' }, 'Forecasts scored against the passages that follow'));
    el.append(h('div', { class: 'viz-sub' }, 'Log-likelihood per cell of each later passage under the forecast, minus that under "no change" (the parent\'s frequencies); above 0 = the forecast puts more probability where the cells are. Point and bar: mean over the forecasts every arm made, 95% interval from resampling the six lineage types. Open dots: each lineage type\'s mean.'));
    const seen = new Map();
    PAN.flatMap((p) => p.arms).forEach((a) => { if (!seen.has(a.label)) seen.set(a.label, a); });
    el.append(legendItems([...seen.values()].map((a) => ({ label: a.label, color: a.color, line: true, dash: a.dash ? '5 3' : null }))
      .concat([{ label: 'no change', color: '#0b0b0b', line: true, dash: '5 4' }])));
    const cols = PAN.map((p) => {
      const n = D.hz_gain.filter((r) => r.panel === p.panel && r.arm === p.arms[0].key).reduce((u, r) => u + r.rows, 0);
      return { label: `${p.panel} · ${n} forecasts` };
    });
    const F = facet(el, { rows: [{}], cols, cellH: 250, gapX: 18, yLabel: 'log score per cell over no change', xLabel: 'days ahead of the parent' });
    const dom = [-4.5, 2], tab = [];
    PAN.forEach((p, j) => {
      const cl = F.cell(0, j);
      const x = lin(-0.5, H.length - 0.5, cl.x + 6, cl.x + cl.w - 6), y = lin(dom[0], dom[1], cl.y + cl.h - 4, cl.y + 4);
      const cy = (v) => y(clamp(v, dom[0], dom[1]));
      classicAxes(F.svg, cl, { y, yTicks: [-4, -3, -2, -1, 0, 1, 2], yFmt: (v) => String(v).replace('-', '−'), xTicks: H.map((hh, k) => ({ x: x(k), label: HL[hh] })) });
      hline(F.svg, cl, y(0), '#0b0b0b', '5 4');
      p.arms.forEach((a, q) => {
        const off = (q - (p.arms.length - 1) / 2) * 12;
        const pts = H.map((hh, k) => ({ k, r: D.hz_gain.find((g) => g.panel === p.panel && g.arm === a.key && g.horizon === hh) })).filter((z) => z.r);
        s('path', { d: pts.map((z, i) => (i ? 'L' : 'M') + (x(z.k) + off) + ',' + cy(z.r.gain)).join(''), fill: 'none', stroke: a.color, 'stroke-width': 1.6, 'stroke-dasharray': a.dash ? '5 3' : null, 'stroke-opacity': 0.8 }, F.svg);
        for (const z of pts) {
          const types = D.hz_types.filter((t) => t.panel === p.panel && t.arm === a.key && t.horizon === H[z.k] && t.n >= 5);
          for (const t of types) s('circle', { cx: x(z.k) + off, cy: cy(t.gain), r: 2.4, fill: '#fcfcfb', stroke: a.color, 'stroke-width': 1.1, 'stroke-opacity': 0.8,
            'data-tip': `<b>${a.label}</b> · ${p.panel} · ${HL[H[z.k]]} days ahead<br>${t.type}: ${f2(t.gain)} (${t.n} forecasts)` }, F.svg);
          errBar(F.svg, x(z.k) + off, cy(z.r.low), cy(z.r.high), a.color, 0);
          s('circle', { cx: x(z.k) + off, cy: cy(z.r.gain), r: 4.5, fill: a.color, stroke: '#fcfcfb', 'stroke-width': 1 }, F.svg);
          s('rect', { x: x(z.k) + off - 6, y: Math.min(cy(z.r.high), cy(z.r.gain)) - 5, width: 12, height: Math.abs(cy(z.r.low) - cy(z.r.high)) + 10, class: 'hit',
            'data-tip': `<b>${a.label}</b> · ${p.panel}<br>${HL[H[z.k]]} days ahead: ${f2(z.r.gain)} (${f2(z.r.low)} to ${f2(z.r.high)}), ${z.r.rows} forecasts<br>by lineage type: ${types.map((t) => f2(t.gain)).join(', ')}` }, F.svg);
          tab.push([p.panel, a.label, HL[H[z.k]], f2(z.r.gain), `${f2(z.r.low)} to ${f2(z.r.high)}`, z.r.rows, types.map((t) => `${t.type} ${f2(t.gain)}`).join('; ')]);
        }
      });
    });
    dataTable(el, ['time points', 'arm', 'days ahead', 'mean', '95% interval', 'forecasts', 'by lineage type'], tab);
  });

  // Fig. 2d with the sampling noise held fixed (paper benchmark, analysis/fig2d_noise)
  register('fig2dNoise', (el) => {
    const SETS = [['2 time points', 'every trajectory'], ['2 time points', 'one interval (2 passages)'], ['all time points', '3-10 passages']];
    const ROWS = [{ key: 'noise', label: 'noise alone', color: '#898781' }, { key: 'karst', label: 'KARST (default)', color: COL.ks },
      { key: 'karst_pairwise', label: 'pairwise', color: COL.pw }, { key: 'karst_state_space', label: 'state space', color: COL.ss }, { key: 'alfak', label: 'alfak dev2 (rerun)', color: COL.ak }];
    el.append(h('div', { class: 'viz-title' }, 'Fig. 2d against its own sampling noise'));
    el.append(h('div', { class: 'viz-sub' }, 'Spearman over the forecasts every arm made, without the CV selection. Noise alone: the distance between two random halves of the parent and of the daughter passage against the observed change. Filled: Fig. 2d as is; open: with that noise held fixed (partial Spearman). Bars: 95% intervals from resampling the six lineage types.'));
    el.append(legendItems([{ label: 'Fig. 2d as is', color: '#3d3c38' }, { label: 'noise held fixed (open)', color: '#b9b8b2' }]));
    const cols = SETS.map((st) => ({ label: `${st[0]} · ${st[1].replace('3-10', '3–10')} · ${(D.fig2d_noise.find((r) => r.group === st[0] && r.subset === st[1]) || {}).rows} forecasts` }));
    const F = facet(el, { rows: [{}], cols, cellH: 190, gapX: 14, m: { l: 120 }, xLabel: 'Spearman correlation with the observed change' });
    const tab = [];
    SETS.forEach((st, j) => {
      const cl = F.cell(0, j);
      const x = lin(-0.2, 1, cl.x + 6, cl.x + cl.w - 6), band = cl.h / ROWS.length;
      classicAxes(F.svg, cl, { y: (v) => v, yTicks: [], xTicks: [-0.2, 0, 0.2, 0.4, 0.6, 0.8, 1].map((t) => ({ x: x(t), label: String(t).replace('-', '−') })) });
      vline(F.svg, cl, x(0), '#c3c2b7');
      ROWS.forEach((rw, k) => {
        const yy = cl.y + band * (k + 0.5);
        if (cl.left) s('text', { x: cl.x - 8, y: yy + 4, 'text-anchor': 'end', class: 'tick', text: rw.label }, F.svg);
        ['raw', 'noise held fixed'].forEach((ms, q) => {
          const r = D.fig2d_noise.find((z) => z.group === st[0] && z.subset === st[1] && z.arm === rw.key && z.measure === ms);
          if (!r) return;
          const yq = yy + (q ? 5 : -5);
          s('line', { x1: x(r.lo), x2: x(r.hi), y1: yq, y2: yq, stroke: rw.color, 'stroke-width': 1.4, 'stroke-opacity': 0.7 }, F.svg);
          s('circle', { cx: x(r.rho), cy: yq, r: 4.2, fill: q ? '#fcfcfb' : rw.color, stroke: rw.color, 'stroke-width': 1.8 }, F.svg);
          s('rect', { x: x(r.lo) - 4, y: yq - 6, width: x(r.hi) - x(r.lo) + 8, height: 12, class: 'hit',
            'data-tip': `<b>${rw.label}</b> · ${st[0]}, ${st[1]}<br>${rw.key === 'noise' ? 'noise alone' : ms === 'raw' ? 'Fig. 2d as is' : 'noise held fixed'}: ${f2(r.rho)} (${f2(r.lo)} to ${f2(r.hi)})` }, F.svg);
          tab.push([`${st[0]} · ${st[1]}`, rw.label, rw.key === 'noise' ? 'noise alone' : ms, f2(r.rho), `${f2(r.lo)} to ${f2(r.hi)}`]);
        });
      });
    });
    dataTable(el, ['forecasts', 'arm', 'measure', 'Spearman', '95% interval'], tab);
  });

  // Fig. 2f: rows design, columns metric, bars of all methods per lineage
  register('fig2f', (el) => {
    const metrics = ['cosine', 'euclidean', 'overlap', 'wasserstein'];
    const lineages = ['SA609', 'SA535', 'SA532', 'SA1035', 'p53 k.o'];
    el.append(h('div', { class: 'viz-title' }, 'Fig. 2f · fraction of lineages whose forecast beats the parent passage, at the next measured passage'));
    el.append(h('div', { class: 'viz-sub' }, 'Higher is better. The paper\'s own fits use all time points. p53 w.t has fits only for KARST and is left out, as in the paper.'));
    el.append(legendItems(METH.map((m) => ({ label: m.label, color: m.color, square: true }))));
    const F = facet(el, { rows: TP.map((g) => ({ label: g[1] })), cols: metrics.map((mt) => ({ label: mt })), cellH: 170, gapX: 14, gapY: 12, m: { l: 70 }, xLabel: 'fraction beating baseline' });
    const tab = [];
    TP.forEach((g, i) => metrics.forEach((mt, j) => {
      const cl = F.cell(i, j);
      const x = lin(0, 1, cl.x, cl.x + cl.w - 6), bh = cl.h / lineages.length;
      const meth = METH.filter((m) => m.key !== 'paper' || g[0] === 'all');
      s('line', { x1: cl.x, x2: cl.x, y1: cl.y, y2: cl.y + cl.h, stroke: INK2 }, F.svg);
      s('line', { x1: cl.x, x2: cl.x + cl.w, y1: cl.y + cl.h, y2: cl.y + cl.h, stroke: INK2 }, F.svg);
      for (const t of [0, 0.5, 1]) { s('line', { x1: x(t), x2: x(t), y1: cl.y + cl.h, y2: cl.y + cl.h + 4, stroke: INK2 }, F.svg); if (cl.bottom) s('text', { x: x(t), y: cl.y + cl.h + 17, 'text-anchor': 'middle', class: 'tick', text: String(t) }, F.svg); }
      lineages.forEach((ln, k) => {
        const y0 = cl.y + bh * k;
        if (j === 0) s('text', { x: cl.x - 8, y: y0 + bh / 2 + 4, 'text-anchor': 'end', class: 'tick', text: ln }, F.svg);
        const t = Math.min(9, (bh - 6) / 3);
        meth.forEach((m, q) => {
          const r = D.fig2f.find((z) => z.fit === fitOf(m.key, g[0]) && z.type === ln && z.metric === mt);
          if (!r) return;
          const yy = y0 + (bh - t * meth.length) / 2 + q * t;
          s('rect', { x: x(0), y: yy + 0.5, width: Math.max(1.5, x(r.win) - x(0)), height: t - 1, rx: 1.5, fill: m.hollow ? '#b9b8b2' : m.color, 'data-tip': `<b>${m.label}</b> · ${g[1]}<br>${ln} · ${mt}: ${pc(r.win)} of ${r.n} lineage forecasts beat the baseline` }, F.svg);
          tab.push([m.label, g[1], ln, mt, f3(r.win), r.n]);
        });
      });
    }));
    dataTable(el, ['method', 'time points', 'lineage', 'metric', 'fraction', 'n'], tab);
  });

  // Fig. 3e-f: rows design, columns panel e / f, bars of all methods per predictor
  register('fig3ef', (el) => {
    const preds = [['d1', 'd₁'], ['f', 'f (fitness)']];
    const panels = [['significant', 'e · fraction significant (p = 0.05)'], ['most_significant', 'f · fraction most significant']];
    el.append(legendItems(METH.map((m) => ({ label: m.label, color: m.color, square: true }))));
    const F = facet(el, { rows: TP.map((g) => ({ label: g[1] })), cols: panels.map((p) => ({ label: p[1] })), cellH: 170, gapX: 40, gapY: 12, yLabel: 'fraction of lineages', xLabel: 'variable predicting a novel karyotype' });
    const tab = [];
    TP.forEach((g, i) => panels.forEach((pn, j) => {
      const cl = F.cell(i, j);
      const y = lin(0, 0.8, cl.y + cl.h, cl.y + 4), bw = cl.w / preds.length;
      const meth = METH.filter((m) => m.key !== 'paper' || g[0] === 'all');
      classicAxes(F.svg, cl, { y, yTicks: [0, 0.2, 0.4, 0.6, 0.8], yFmt: (v) => v.toFixed(1), xTicks: preds.map((p, k) => ({ x: cl.x + bw * (k + 0.5), label: p[1] })) });
      preds.forEach((p, k) => meth.forEach((m, q) => {
        const r = D.fig3ef.find((z) => z.fit === fitOf(m.key, g[0]) && z.rule === 'paper');
        if (!r) return;
        const v = r[`${p[0]}_${pn[0]}`];
        const w = Math.min(34, bw * 0.22), x0 = cl.x + bw * (k + 0.5) + (q - meth.length / 2) * (w + 3);
        s('rect', { x: x0, y: y(v), width: w, height: y(0) - y(v), rx: 1.5, fill: m.hollow ? '#b9b8b2' : m.color, 'data-tip': `<b>${m.label}</b> · ${g[1]}<br>${p[1]}: ${pn[1].slice(4)} in ${pc(v)} of ${r.regressions} lineages` }, F.svg);
        tab.push([m.label, g[1], p[0], pn[0], f3(v), r.regressions]);
      }));
    }));
    dataTable(el, ['method', 'time points', 'predictor', 'panel', 'fraction', 'lineages'], tab);
  });

  // Interval length (not a figure of the paper): one panel per design
  register('stability', (el) => {
    const st = ST.stab;
    el.append(h('div', { class: 'viz-title' }, 'Salehi forecasts beating the parent, by passages between the first and last time point fitted'));
    el.append(h('div', { class: 'viz-sub' }, 'Same fits for both methods at each interval; n under each label = fits compared; hollow: fewer than 10 fits. Hover for the paired test. Red dashed line: half.'));
    el.append(h('div', { class: 'controls' }, seg('Distance', [{ value: 'wasserstein', label: 'Wasserstein' }, { value: 'euclidean', label: 'Euclidean' }, { value: 'cosine', label: 'cosine' }, { value: 'overlap', label: 'overlap' }], st.metric, (v) => { st.metric = v; rerender('stability'); })));
    el.append(methLegend(['ak', 'ks']));
    const F = facet(el, { rows: [{}], cols: TP.map((g) => ({ label: g[1] })), cellH: 230, gapX: 16, m: { b: 58 }, yLabel: 'share beating the parent', xLabel: 'passages between the first and last time point' });
    const tab = [];
    TP.forEach((g, j) => {
      const pair = [fitOf('ks', g[0]), fitOf('ak', g[0])];
      const rs = D.sal.by_gap.filter((d) => d.fit === pair[0] && d.reference === pair[1] && d.metric === st.metric).sort((a, b) => a.gap - b.gap);
      const cl = F.cell(0, j);
      const gaps = rs.map((r) => r.gap), bw = cl.w / gaps.length;
      const x = (gp) => cl.x + bw * (gaps.indexOf(gp) + 0.5), y = lin(0, 1, cl.y + cl.h - 3, cl.y + 3);
      classicAxes(F.svg, cl, { y, yTicks: [0, 0.25, 0.5, 0.75, 1], yFmt: pc, xTicks: rs.map((r) => ({ x: x(r.gap), label: `${r.gap}\nn ${r.fits}` })) });
      hline(F.svg, cl, y(0.5), '#d62728', '6 4');
      for (const [mk, col] of [['ak', 'fwin_ref'], ['ks', 'fwin_a2']]) {
        const m = METH.find((q) => q.key === mk);
        s('path', { d: rs.map((r, k) => (k ? 'L' : 'M') + x(r.gap) + ',' + y(r[col])).join(''), fill: 'none', stroke: m.color, 'stroke-width': 2.2 }, F.svg);
        for (const r of rs) pointMark(F.svg, x(r.gap), y(r[col]), null, null, m.color, r.fits < 10,
          `<b>${m.label}</b> · ${g[1]}<br>${r.gap} passage${r.gap > 1 ? 's' : ''} apart, ${r.fits} fits<br>KARST ${pc(r.fwin_a2)}, alfak ${pc(r.fwin_ref)}; p = ${pv(r.p)}`);
      }
      rs.forEach((r) => tab.push([g[1], r.gap, r.fits, f3(r.fwin_a2), f3(r.fwin_ref), pv(r.p)]));
    });
    dataTable(el, ['time points', 'passages apart', 'fits', 'KARST', 'alfak', 'p'], tab);
  });
  // ------------------------------------------------------------------ KARST's own simulation benchmark
  // Wavelengths from the data (smallest first); alfak at three minobs in shades of its blue,
  // KARST last so that it is drawn on top.
  const OWN_W = D.own ? D.own.waves : []; // Ver11: the own-benchmark charts are figures now (D.own absent)
  const OWN_M = [
    { key: 'alfak5', label: 'alfak, minobs 5', color: '#8dbbee' },
    { key: 'alfak10', label: 'alfak, minobs 10', color: '#3f86d9' },
    { key: 'alfak20', label: 'alfak, minobs 20', color: '#174f98' },
    { key: 'default', label: 'KARST', color: COL.ks },
  ];
  const ownOff = (t, step) => (t - (OWN_M.length - 1) / 2) * step;
  // upper end of a log axis: the next power of ten above every value, at least `lo`
  const logTop = (vals, lo) => Math.max(lo, Math.pow(10, Math.ceil(Math.log10(Math.max(...vals.filter(isNum))))));
  // Replicates: the held-out landscapes of a wavelength. Per point: the pooled value (short
  // bar, joined by a line across distances), its 95% bootstrap interval over the landscapes
  // (whisker, from the summary's *_ci) and the middle half of the landscapes, each on its
  // own (shaded box: 25th-75th percentile).
  const landsOf = (rows, key, col, w, d) => rows.filter((r) => r.method === key && r.wavelength_class === w && r.stratum === 'd' + d && isNum(r[col])).map((r) => r[col]).sort((a, b) => a - b);
  const spread = (v) => (v.length ? { n: v.length, q1: quantile(v, 0.25), md: quantile(v, 0.5), q3: quantile(v, 0.75) } : null);
  const ciOf = (ci, key, w, d) => { const c = ci && ci[key] && ci[key][w] ? ci[key][w][d] : null; return c && isNum(c[0]) && isNum(c[1]) ? c : null; };
  const nLand = (rows, w) => new Set(rows.filter((r) => r.wavelength_class === w).map((r) => r.landscape_id)).size;
  function ownByDistance(el, o) {
    el.append(legendItems(OWN_M.map((m) => ({ label: m.label, color: m.color, line: true })).concat([{ label: o.refLabel, color: '#0b0b0b', line: true, dash: '5 4' }])));
    const nl = nLand(o.land, OWN_W[0]);
    el.append(h('div', { class: 'viz-sub' }, `Short bar and line: pooled over the ${nl} held-out landscapes of a λ; whisker: its 95% bootstrap interval (landscapes resampled); shaded box: the middle half of the landscapes, each on its own.`));
    const F = facet(el, { rows: [{}], cols: OWN_W.map((w) => ({ label: 'λ = ' + w.slice(1) })), cellH: 230, gapX: 12, yLabel: o.yLabel, xLabel: 'distance from the nearest observed karyotype' });
    const tab = [];
    const fmtCi = (c) => (c ? `${o.tipFmt(c[0])} to ${o.tipFmt(c[1])}` : '–');
    const fmtSp = (q) => (q ? `${o.tipFmt(q.md)} (${o.tipFmt(q.q1)} to ${o.tipFmt(q.q3)})` : '–');
    OWN_W.forEach((w, j) => {
      const cl = F.cell(0, j);
      const x = lin(0, 4, cl.x + 16, cl.x + cl.w - 16);
      const y = o.log ? logsc(o.domain[0], o.domain[1], cl.y + cl.h - 4, cl.y + 4) : lin(o.domain[0], o.domain[1], cl.y + cl.h - 4, cl.y + 4);
      classicAxes(F.svg, cl, { y, yTicks: o.ticks.filter((t) => t <= o.domain[1]), yFmt: o.fmt, xTicks: [0, 1, 2, 3, 4].map((d) => ({ x: x(d), label: String(d) })) });
      hline(F.svg, cl, y(o.ref), '#0b0b0b', '5 4');
      const cy = (val) => y(clamp(val, o.domain[0], o.domain[1]));
      for (const [t, m] of OWN_M.entries()) {
        const off = ownOff(t, 5);
        const pts = o.data[m.key][w].map((val, d) => ({ d, val })).filter((p) => isNum(p.val));
        s('path', { d: pts.map((p, k) => (k ? 'L' : 'M') + (x(p.d) + off) + ',' + cy(p.val)).join(''), fill: 'none', stroke: m.color, 'stroke-width': 1.6, 'stroke-opacity': 0.85 }, F.svg);
        for (const p of pts) {
          const cx = x(p.d) + off;
          const q = spread(landsOf(o.land, m.key, o.col, w, p.d));
          const c = ciOf(o.ci, m.key, w, p.d);
          if (q) s('rect', { x: cx - 2, y: cy(q.q3), width: 4, height: Math.max(1, cy(q.q1) - cy(q.q3)), fill: m.color, 'fill-opacity': 0.22 }, F.svg);
          if (c) s('line', { x1: cx, x2: cx, y1: cy(c[0]), y2: cy(c[1]), stroke: m.color, 'stroke-width': 1.4 }, F.svg);
          s('line', { x1: cx - 4, x2: cx + 4, y1: cy(p.val), y2: cy(p.val), stroke: m.color, 'stroke-width': 3, 'stroke-linecap': 'round' }, F.svg);
          s('circle', { cx, cy: cy(p.val), r: 6, class: 'hit', 'data-tip': `<b>${m.label}</b> · λ = ${w.slice(1)}, distance ${p.d}<br>${o.tipLabel}, pooled: ${o.tipFmt(p.val)} (95% interval ${fmtCi(c)})<br>landscapes: median ${fmtSp(q)}${q ? `, ${q.n} landscapes` : ''}` }, F.svg);
          tab.push([m.label, w.slice(1), p.d, o.tipFmt(p.val), fmtCi(c), fmtSp(q)]);
        }
      }
    });
    dataTable(el, ['method', 'λ', 'distance', o.tipLabel + ', pooled', '95% interval', 'landscapes: median (middle half)'], tab);
  }
  register('ownError', (el) => {
    el.append(h('div', { class: 'viz-title' }, 'Error of each karyotype\'s fitness, relative to the null predictor'));
    el.append(h('div', { class: 'viz-sub' }, 'RMSE ÷ RMSE of "no fitness differences" (log scale); below 1 = better than predicting no differences. Distance 0 = observed karyotypes. Eight sampling designs averaged. Values above the axis are drawn at its top.'));
    const top = logTop(OWN_M.flatMap((m) => OWN_W.flatMap((w) => D.own.ratio[m.key][w])), 100);
    ownByDistance(el, { data: D.own.ratio, ci: D.own.ratio_ci, land: D.own.ratio_land, col: 'ratio', log: true, domain: [0.3, Math.min(top, 1000)], ticks: [0.5, 1, 2, 5, 10, 20, 50, 100, 200, 500, 1000], fmt: (v) => String(v), ref: 1, refLabel: 'null predictor', yLabel: 'error ÷ null error', tipLabel: 'error ratio', tipFmt: (v) => v.toFixed(2) });
  });
  register('ownDirection', (el) => {
    el.append(h('div', { class: 'viz-title' }, 'Direction accuracy: does gaining one copy raise or lower fitness?'));
    el.append(h('div', { class: 'viz-sub' }, 'Share of neighbouring karyotype pairs (one copy of one chromosome apart) whose fitness change has the right sign; ties count one half. 0.5 = guessing.'));
    ownByDistance(el, { data: D.own.direction, ci: D.own.direction_ci, land: D.own.direction_land, col: 'direction', log: false, domain: [0.2, 1], ticks: [0.2, 0.4, 0.6, 0.8, 1], fmt: (v) => v.toFixed(1), ref: 0.5, refLabel: 'guessing', yLabel: 'share with the right sign', tipLabel: 'direction accuracy', tipFmt: (v) => v.toFixed(2) });
  });
  register('ownDesign', (el) => {
    const lab = { very_sparse_50_50_180d: '50/50\n180 d', sparse_200_200_180d: '200/200\n180 d', sparse_200_200_360d: '200/200\n360 d', typical_500_700_360d: '500/700\n360 d',
      long_500_700_1080d: '500/700\n1080 d', bottleneck_500_700_360d: '500/700\nbottleneck', unbalanced_100_3000_360d: '100/3000\n360 d', unbalanced_3000_100_360d: '3000/100\n360 d' };
    el.append(h('div', { class: 'viz-title' }, 'By sampling design: error at distance 1 (one copy from an observed karyotype), relative to the null'));
    el.append(h('div', { class: 'viz-sub' }, 'One row per wavelength λ. x-axis: cells at the first / second time point and days between them. Short bar: pooled over the held-out landscapes (one dataset each); shaded box: the middle half of the landscapes; thin line: their 10th to 90th percentile. Log scale; failed fits count as the null predictor; values above the axis are drawn at its top. Hover for cells per observed karyotype.'));
    el.append(legendItems(OWN_M.map((m) => ({ label: m.label, color: m.color })).concat([{ label: 'null predictor', color: '#0b0b0b', line: true, dash: '5 4' }])));
    const sc = D.own.designs.default.map((r) => r.scenario);
    const byKey = {};
    for (const q of D.own.design_land) if (isNum(q.ratio)) (byKey[`${q.method}|${q.wavelength_class}|${q.scenario}`] ||= []).push(q.ratio);
    for (const k in byKey) byKey[k].sort((a, b) => a - b);
    const hiv = logTop(Object.values(byKey).map((v) => quantile(v, 0.9)).concat(OWN_M.flatMap((m) => D.own.designs[m.key].flatMap((r) => OWN_W.map((w) => r[w])))), 100);
    const lo = 0.3, hi = Math.min(hiv, 1000);
    const F = facet(el, { rows: OWN_W.map((w) => ({ label: 'λ = ' + w.slice(1) })), cols: [{}], cellH: 130, gapY: 30, m: { b: 40 }, yLabel: 'error ÷ null error' });
    const cellsOf = (s0, w) => { const r = D.own.cells.find((q) => q.scenario === s0); return r ? r[w] : null; };
    const tab = [];
    OWN_W.forEach((w, i) => {
      const cl = F.cell(i, 0);
      const y = logsc(lo, hi, cl.y + cl.h - 4, cl.y + 6), bw = cl.w / sc.length;
      const cy = (v) => y(clamp(v, lo, hi));
      classicAxes(F.svg, cl, { y, yTicks: [0.5, 1, 3, 10, 30, 100, 300, 1000].filter((t) => t <= hi), yFmt: String, xTicks: sc.map((s0, k) => ({ x: cl.x + bw * (k + 0.5), label: i === OWN_W.length - 1 ? lab[s0] : null })) });
      hline(F.svg, cl, y(1), '#0b0b0b', '5 4');
      for (const [t, m] of OWN_M.entries()) {
        const tabRows = D.own.designs[m.key];
        sc.forEach((s0, k) => {
          const r = tabRows.find((q) => q.scenario === s0);
          const v = r ? r[w] : null;
          if (!isNum(v)) return;
          const cx = cl.x + bw * (k + 0.5) + ownOff(t, 11);
          const lv = byKey[`${m.key}|${w}|${s0}`] || [];
          const q = lv.length ? { n: lv.length, p10: quantile(lv, 0.1), q1: quantile(lv, 0.25), md: quantile(lv, 0.5), q3: quantile(lv, 0.75), p90: quantile(lv, 0.9) } : null;
          if (q) {
            s('line', { x1: cx, x2: cx, y1: cy(q.p10), y2: cy(q.p90), stroke: m.color, 'stroke-width': 1, 'stroke-opacity': 0.7 }, F.svg);
            s('rect', { x: cx - 3, y: cy(q.q3), width: 6, height: Math.max(1, cy(q.q1) - cy(q.q3)), fill: m.color, 'fill-opacity': 0.25 }, F.svg);
          }
          s('line', { x1: cx - 4, x2: cx + 4, y1: cy(v), y2: cy(v), stroke: m.color, 'stroke-width': 3, 'stroke-linecap': 'round' }, F.svg);
          const sp = q ? `median ${q.md.toFixed(2)}, middle half ${q.q1.toFixed(2)} to ${q.q3.toFixed(2)}, 10–90% ${q.p10.toFixed(2)} to ${q.p90.toFixed(2)} (${q.n} landscapes)` : '–';
          s('circle', { cx, cy: cy(v), r: 6, class: 'hit', 'data-tip': `<b>${m.label}</b> · λ = ${w.slice(1)}<br>${lab[s0].replace('\n', ', ')}: error ratio ${v.toFixed(2)} pooled<br>landscapes: ${sp}<br>${cellsOf(s0, w)} cells per observed karyotype` }, F.svg);
          tab.push([m.label, w.slice(1), lab[s0].replace('\n', ' '), v.toFixed(2), q ? `${q.md.toFixed(2)} (${q.q1.toFixed(2)} to ${q.q3.toFixed(2)})` : '–']);
        });
      }
    });
    dataTable(el, ['method', 'λ', 'design', 'error ratio, distance 1, pooled', 'landscapes: median (middle half)'], tab);
  });

  // ------------------------------------------------------------------ KARST's methods compared
  register('methods', (el) => {
    const st = ST.meth;
    const series = [
      { key: 'ends', label: 'two time points (first and last)', color: COL.ends },
      { key: 'anch', label: 'anchored (default)', color: COL.anch },
      { key: 'ss', label: 'state space', color: COL.ss },
      { key: 'pw', label: 'pairwise', color: COL.pw },
      { key: 'ak', label: 'alfak, all time points', color: COL.paper, hollow: true },
    ];
    const method = { anch: 'karst', ss: 'karst_state_space', pw: 'karst_pairwise', ak: 'alfak', ends: 'karst' };
    const G = {
      land: { title: 'Landscape accuracy (Pearson r), simulations', y: [0, 1], fmt: (v) => v.toFixed(1), label: 'Pearson r', note: 'median; bars 25–75%',
        cats: [[P.r, 4, 'ABM\nwindow of 4'], [P.r, 8, 'ABM\nwindow of 8'], [P.mr, 4, 'missegregation\nwindow of 4'], [P.mr, 8, 'missegregation\nwindow of 8']] },
      fc: { title: 'Simulated forecasts beating the baseline at passage 10', y: [0, 1], fmt: pc, label: 'share', note: 'bars: 95% interval',
        cats: [[P.fw, 4, 'Wasserstein\nwindow of 4'], [P.fw, 8, 'Wasserstein\nwindow of 8'], [P.fe, 4, 'Euclidean\nwindow of 4'], [P.fe, 8, 'Euclidean\nwindow of 8']] },
      sal: { title: 'Salehi, every trajectory with 3–10 passages', y: [0, 0.8], fmt: pc, label: 'share', note: 'bars: 95% interval; two time points are not paired with these inputs and are not shown',
        cats: [[P.ws, 'all time points (3-10 passages)', 'forecast beats parent\n(Wasserstein)'], [P.eu, 'all time points (3-10 passages)', 'forecast beats parent\n(Euclidean)'], [P.nov, 'all time points (3-10 passages)', 'novel karyotypes:\nfitness predicts']] },
      sw: { title: 'Salehi, clonal sweeps (anchored left a time point out)', y: [0, 0.9], fmt: pc, label: 'share', note: 'bars: 95% interval; 48 forecast pairs and 92 regressions',
        cats: [[P.ws, 'all time points (sweeps)', 'forecast beats parent\n(Wasserstein)'], [P.eu, 'all time points (sweeps)', 'forecast beats parent\n(Euclidean)'], [P.nov, 'all time points (sweeps)', 'novel karyotypes:\nfitness predicts']] },
    }[st.group];
    el.append(h('div', { class: 'viz-title' }, G.title));
    el.append(h('div', { class: 'viz-sub' }, G.note));
    el.append(h('div', { class: 'controls' }, seg('Tests', [{ value: 'land', label: 'simulated landscapes' }, { value: 'fc', label: 'simulated forecasts' }, { value: 'sal', label: 'Salehi' }, { value: 'sw', label: 'Salehi sweeps' }], st.group, (v) => { st.group = v; rerender('methods'); })));
    const cats = G.cats.map((c, i) => ({ key: i, label: c[2], panel: c[0], x: c[1] }));
    const rows = [];
    for (const c of cats) for (const sr of series) {
      let x = c.x;
      if (typeof x === 'number') x = (sr.key === 'ends' ? '2 time points window ' : 'all time points window ') + x;
      else if (sr.key === 'ends') continue;
      const r = accRow(c.panel, x, method[sr.key]);
      if (!r) continue;
      rows.push({ cat: c.key, s: sr.key, v: r.value, lo: r.lo, hi: r.hi, lbl: c.label.replace('\n', ', '), name: sr.label,
        tip: accTip(`${sr.label} · ${c.label.replace('\n', ', ')}`, r, ['ss', 'pw'].includes(sr.key) ? 'anch' : null) });
    }
    const shown = series.filter((sr) => rows.some((r) => r.s === sr.key));
    el.append(legend(shown));
    dotRange(el, { cats, series: shown, rows, y: { domain: G.y, label: G.label, fmt: G.fmt }, height: 300, bottom: 52 });
    dataTable(el, ['test', 'method', 'value', 'low', 'high'], rows.map((r) => [r.lbl, r.name, f3(r.v), f3(r.lo), f3(r.hi)]));
  });

  register('methodTable', (el) => {
    const perf = (src, g, m) => D.perf.find((d) => d.source === src && d.group === g && d.method === m);
    const conv = (src, des, m) => { const r = D.conv.find((d) => d.source === src && d.design === des && d.method === m); return r ? r.convergence : null; };
    const drop = (m) => D.dropped.find((d) => d.source === 'salehi' && d.design === 'all' && d.method === m);
    const rowsDef = [
      ['ends', 'two time points (first and last)', 'karst', '2 time points', 'w8_ends', 'ends', null],
      ['anch', 'anchored (default)', 'karst', 'all time points', 'w8_all', 'all', 'karst'],
      ['ss', 'state space', 'karst_state_space', 'all time points', 'w8_all', 'all', 'karst_state_space'],
      ['pw', 'pairwise', 'karst_pairwise', 'all time points', 'w8_all', 'all', 'karst_pairwise'],
    ];
    const t = h('table', { class: 'small' });
    t.append(h('tr', {}, h('th', {}, 'Method'), h('th', {}, 'time per fit, simulations (median, s)'), h('th', {}, 'time per fit, Salehi (median, s)'), h('th', {}, 'peak memory, simulations (GB)'),
      h('th', {}, 'not accepted, window of 8'), h('th', {}, 'not accepted, Salehi'), h('th', {}, 'Salehi time points left out (trajectories)')));
    for (const [k, label, m, g, des, sdes, dm] of rowsDef) {
      const pa = perf('abm', g, m), ps = perf('salehi', g, m);
      const d = dm ? drop(dm) : null;
      const sw = h('i', { class: 'sw' }); sw.style.background = COL[k];
      t.append(h('tr', {},
        h('td', {}, h('span', { style: 'display:inline-flex;gap:6px;align-items:center' }, sw, label)),
        h('td', {}, pa ? pa.time_median_s.toFixed(0) : '–'), h('td', {}, ps ? ps.time_median_s.toFixed(0) : '–'),
        h('td', {}, pa ? (pa.memory_median_mb / 1024).toFixed(1) : '–'),
        h('td', {}, pc(conv('abm', des, m))), h('td', {}, pc(conv('salehi', sdes, m))),
        h('td', {}, d ? `${d.samples_left_out} (${d.inputs_left_out})` : '–')));
    }
    el.append(h('div', { class: 'viz-title' }, 'Cost and robustness of each method'));
    el.append(h('div', { class: 'viz-sub' }, 'Simulations: windows of 4 and 8 time points (two time points: their first and last); Salehi: 187 multi-passage trajectories (two time points: all 253).'));
    el.append(t);
  });

  // ------------------------------------------------------------------ widgets
  // Two time points as bars of
  // cell shares, then one clone with some of its 44 one-step neighbours.
  register('neighbourhood', (el) => {
    const NAVY = '#0d366b', TINT = ['#0d366b', '#4a76b0', '#a9bfdc'], RARE = '#c3c2b7', EDGE = '#c3c2b7';
    el.append(h('div', { class: 'viz-title' }, 'Two time points, sparse counts (illustration)'));
    el.append(h('div', { class: 'viz-sub' }, 'Each bar is one time point; the width of a block is its share of the cells. Hover any part.'));
    const W = 460, Hh = 330, x0 = 8, bw = W - 2 * x0;
    const svg = s('svg', { width: '100%', viewBox: `0 0 ${W} ${Hh}`, role: 'img', 'aria-label': 'Two time points as bars of major clones and rare karyotypes, and one clone with its one-step neighbours' }, el);
    const bars = [
      { y: 6, label: 'Time point 1 · e.g. surgery', majors: [0.36, 0.2, 0.1] },
      { y: 66, label: 'Time point 2 · e.g. recurrence', majors: [0.24, 0.32, 0.05] },
    ];
    for (const b of bars) {
      s('text', { x: x0, y: b.y + 12, class: 'axis-label', style: 'font-weight:600', text: b.label }, svg);
      let x = x0;
      b.majors.forEach((f, i) => {
        s('rect', { x, y: b.y + 20, width: bw * f - 2, height: 26, rx: 2, fill: TINT[i], 'data-tip': `<b>major clone ${i + 1}</b><br>${Math.round(f * 100)}% of the cells` }, svg);
        x += bw * f;
      });
      const rest = Math.round((1 - b.majors.reduce((a, c) => a + c, 0)) * 100);
      for (; x < x0 + bw - 3; x += 5) s('rect', { x, y: b.y + 20, width: 3, height: 26, fill: RARE, 'data-tip': `<b>a rare karyotype</b><br>mostly 1 cell; together ${rest}% of the cells` }, svg);
    }
    s('text', { x: x0, y: 132, class: 'tick', text: 'major clones' }, svg);
    s('text', { x: x0 + bw, y: 132, 'text-anchor': 'end', class: 'tick', text: 'rare karyotypes, most seen in one cell' }, svg);
    // one clone and eight of its 44 one-step neighbours
    const cx = 92, cy = 232, R = 66;
    const nb = [['3', '+1', 0], ['7', '−1', 2], ['1', '+1', 0], ['10', '+1', 0], ['5', '−1', 0], ['3', '−1', 1], ['8', '+1', 0], ['22', '−1', 0]];
    nb.forEach(([chr, dir, n], i) => {
      const a = (i / nb.length) * 2 * Math.PI - Math.PI / 2;
      const x = cx + R * Math.cos(a), y = cy + R * Math.sin(a);
      s('line', { x1: cx, y1: cy, x2: x, y2: y, stroke: EDGE, 'stroke-width': 1.3 }, svg);
      s('circle', { cx: x, cy: y, r: 11, fill: n ? TINT[2] : '#fcfcfb', stroke: NAVY, 'stroke-width': 1.5, 'stroke-dasharray': n ? null : '3 2.5',
        'data-tip': `<b>chromosome ${chr} ${dir}</b><br>${n ? n + ' cell' + (n > 1 ? 's' : '') + ': seen' : '0 cells: not seen, still in the likelihood'}` }, svg);
    });
    s('circle', { cx, cy, r: 24, fill: NAVY, stroke: '#fcfcfb', 'stroke-width': 2, 'data-tip': '<b>major clone</b><br>hundreds of cells at each time point' }, svg);
    const tx = 190;
    s('text', { x: tx, y: 196, style: 'font-weight:700;font-size:15px;fill:#0b0b0b', text: '44 one-step neighbours per clone' }, svg);
    ['22 chromosomes, one gain or loss each;', '8 are drawn here. Most are never seen,', 'yet their fitness is what we want.'].forEach((t, i) =>
      s('text', { x: tx, y: 220 + i * 19, style: 'font-size:13.5px;fill:#52514e', text: t }, svg));
    el.append(h('div', { class: 'legend' },
      h('span', {}, h('i', { class: 'sw', style: `background:${NAVY}` }), 'major clone'),
      h('span', {}, h('i', { class: 'sw', style: `background:${TINT[2]};border:1.5px solid ${NAVY}` }), 'neighbour, seen'),
      h('span', {}, h('i', { class: 'sw', style: `background:#fcfcfb;border:1.5px dashed ${NAVY}` }), 'neighbour, not seen'),
      h('span', {}, h('i', { class: 'sw', style: `background:${RARE};width:4px` }), 'rare karyotype')));
  });

  register('lattice', (el) => {
    const N = 6;
    const counts = { '2,2': [300, 240], '3,2': [150, 200], '2,3': [30, 40], '1,2': [2, 1], '4,2': [0, 3], '3,3': [1, 2], '2,4': [1, 0], '5,5': [1, 0], '4,4': [0, 1], '1,5': [0, 1], '6,1': [1, 0] };
    const N0 = Object.values(counts).reduce((a, c) => a + c[0], 0), N1 = Object.values(counts).reduce((a, c) => a + c[1], 0);
    const majors = [];
    for (const [k, c] of Object.entries(counts)) {
      const share = Math.max(c[0] / N0, c[1] / N1);
      if (share >= 0.01 && c[0] + c[1] >= 3) majors.push(k.split(',').map(Number));
    }
    const dist = (a, b) => Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]);
    const cls = (x, y) => {
      const k = x + ',' + y, c = counts[k] || [0, 0], seen = c[0] + c[1] > 0;
      const dm = Math.min(...majors.map((m) => dist(m, [x, y])));
      if (dm === 0) return ['major', 'posterior from the fit (major)'];
      if (dm === 1) return [seen ? 'domain-seen' : 'domain-unseen', seen ? 'posterior from the fit' : 'posterior from the fit: its zero counts are evidence'];
      if (seen) return ['outside-seen', 'level of the observed non-majors (left out of the likelihood)'];
      return ['trend', 'trend plus residual'];
    };
    el.append(h('div', { class: 'viz-title' }, 'Two chromosomes, copy numbers 1–6 (illustration)'));
    el.append(h('div', { class: 'viz-sub' }, `Counts at two time points (${N0} and ${N1} cells). Hover a karyotype to see how KARST treats it.`));
    const W = 330, Hh = 326, pad = 46, cs = (W - pad - 10) / N;
    const svg = s('svg', { width: W, height: Hh, viewBox: `0 0 ${W} ${Hh}`, role: 'img' }, el);
    for (let i = 1; i <= N; i++) {
      s('text', { x: pad + (i - 0.5) * cs, y: 10 + N * cs + 18, 'text-anchor': 'middle', class: 'tick', text: i }, svg);
      s('text', { x: pad - 10, y: 10 + (N - i + 0.5) * cs + 4, 'text-anchor': 'end', class: 'tick', text: i }, svg);
    }
    s('text', { x: pad + (N * cs) / 2, y: Hh - 4, 'text-anchor': 'middle', class: 'axis-label', text: 'copies of chromosome A' }, svg);
    s('text', { x: 10, y: 10 + (N * cs) / 2, transform: `rotate(-90 10 ${10 + (N * cs) / 2})`, 'text-anchor': 'middle', class: 'axis-label', text: 'copies of chromosome B' }, svg);
    for (let x = 1; x <= N; x++) for (let y = 1; y <= N; y++) {
      const [k, how] = cls(x, y), c = counts[x + ',' + y] || [0, 0];
      const px = pad + (x - 0.5) * cs, py = 10 + (N - y + 0.5) * cs;
      const tipH = `<b>A = ${x}, B = ${y}</b><br>${c[0]} / ${c[1]} cells<br>${how}`;
      const g = s('g', { 'data-tip': tipH }, svg);
      if (k === 'major') s('circle', { cx: px, cy: py, r: 15, fill: '#0d366b' }, g);
      else if (k === 'domain-seen') { s('circle', { cx: px, cy: py, r: 11, fill: '#fcfcfb', stroke: '#0d366b', 'stroke-width': 2 }, g); s('circle', { cx: px, cy: py, r: 4.5, fill: '#0d366b' }, g); }
      else if (k === 'domain-unseen') s('circle', { cx: px, cy: py, r: 11, fill: '#fcfcfb', stroke: '#0d366b', 'stroke-width': 2 }, g);
      else if (k === 'outside-seen') s('circle', { cx: px, cy: py, r: 7, fill: '#898781' }, g);
      else s('circle', { cx: px, cy: py, r: 3, fill: '#c3c2b7' }, g);
      s('rect', { x: px - cs / 2, y: py - cs / 2, width: cs, height: cs, class: 'hit' }, g);
    }
    el.append(h('div', { class: 'legend' },
      h('span', {}, h('i', { class: 'sw', style: 'background:#0d366b' }), 'major'),
      h('span', {}, h('i', { class: 'sw', style: 'border:2px solid #0d366b;background:#fcfcfb' }), 'domain: one step from a major (seen or not)'),
      h('span', {}, h('i', { class: 'sw', style: 'background:#898781' }), 'seen, outside the domain'),
      h('span', {}, h('i', { class: 'sw', style: 'background:#c3c2b7;width:7px;height:7px' }), 'never seen, outside: trend')));
  });

  register('series', (el) => {
    const m = ST.series;
    const tps = [
      { A: 0.92, o: 0.08 }, { A: 0.55, B: 0.4, o: 0.05 }, { B: 0.93, o: 0.07 }, { B: 0.45, C: 0.5, o: 0.05 }, { C: 0.9, o: 0.1 },
    ];
    const fill = { A: '#c3c2b7', B: '#898781', C: '#52514e', o: '#ece9e1' };
    const W = 560, Hh = 360, x0 = 40, gap = (W - x0 - 30) / 5, bw = 46, top = 30, bh = 150;
    const svg = s('svg', { width: '100%', viewBox: `0 0 ${W} ${Hh}`, role: 'img' }, el);
    const cx = (k) => x0 + gap * (k + 0.5);
    const droppedK = m === 'anchored' ? 2 : -1;
    tps.forEach((t, k) => {
      let yy = top;
      for (const key of ['A', 'B', 'C', 'o']) {
        if (!t[key]) continue;
        const hgt = t[key] * bh;
        s('rect', { x: cx(k) - bw / 2, y: yy, width: bw, height: Math.max(0, hgt - 2), rx: 3, fill: fill[key], opacity: k === droppedK ? 0.35 : 1,
          'data-tip': `<b>t${k}</b><br>${key === 'o' ? 'other karyotypes' : 'clone ' + key}: ${Math.round(t[key] * 100)}%` }, svg);
        if (key !== 'o' && hgt > 18) s('text', { x: cx(k), y: yy + hgt / 2 + 5, 'text-anchor': 'middle', style: `font-size:13px;font-weight:600;fill:${key === 'C' ? '#fff' : '#0b0b0b'}`, text: key }, svg);
        yy += hgt;
      }
      s('text', { x: cx(k), y: top - 10, 'text-anchor': 'middle', style: 'font-size:14px;font-weight:600;fill:#0b0b0b', text: 't' + k }, svg);
    });
    const yb = top + bh + 22;
    const label = (x, y, t, anchor, style) => s('text', { x, y, 'text-anchor': anchor || 'middle', class: 'axis-label', style: style || null, text: t }, svg);
    const arrow = (x1, x2, y, color, dashed) => {
      s('line', { x1, x2: x2 - 6, y1: y, y2: y, stroke: color, 'stroke-width': 2, 'stroke-dasharray': dashed ? '4 3' : null }, svg);
      s('path', { d: `M${x2},${y}l-7,-4v8z`, fill: color }, svg);
    };
    if (m === 'anchored') {
      label(W / 2, yb, 'majors and domain from t0 and t4: clones A and C', 'middle', 'font-weight:600;fill:#0b0b0b');
      [1, 3, 4].forEach((k, i) => {
        const yy = yb + 34 + i * 30;
        arrow(cx(0), cx(k), yy, '#eb6834');
        label(cx(k) - 4, yy - 6, k === 4 ? 't4: every state of the domain' : `t${k}: majors only, weight ω`, 'end');
      });
      label(cx(2), yb + 34 + 3 * 30, '✕ t2 left out: no cell on A or C', 'middle', 'fill:#b3261e;font-weight:600');
      label(W / 2, yb + 34 + 3 * 30 + 24, 'one trajectory from t0 to every later time point');
    } else if (m === 'pairwise') {
      const majors = ['A, B', 'A, B', 'B, C', 'B, C'];
      for (let k = 0; k < 4; k++) {
        const yy = yb + 20 + (k % 2) * 30;
        arrow(cx(k) + 6, cx(k + 1) - 6, yy, '#e87ba4');
        label((cx(k) + cx(k + 1)) / 2, yy - 6, `pair ${k + 1}: majors ${majors[k]}`);
      }
      label(W / 2, yb + 100, 'each pair restarts from its own counts; one shared landscape', 'middle', 'font-weight:600;fill:#0b0b0b');
      label(W / 2, yb + 122, 'every time point used: in between ones count twice (end of a pair, start of the next)');
    } else {
      const yz = yb + 34;
      for (let k = 0; k < 5; k++) {
        s('line', { x1: cx(k), x2: cx(k), y1: top + bh + 2, y2: yz - 14, stroke: '#c3c2b7', 'stroke-dasharray': '3 3' }, svg);
        s('circle', { cx: cx(k), cy: yz, r: 13, fill: '#fcfcfb', stroke: '#6250d6', 'stroke-width': 2 }, svg);
        label(cx(k), yz + 5, 'z' + k, 'middle', 'font-size:12px;fill:#0b0b0b');
        if (k < 4) {
          arrow(cx(k) + 15, cx(k + 1) - 15, yz, '#6250d6');
          label((cx(k) + cx(k + 1)) / 2, yz + 26, '+ drift');
        }
      }
      label(W / 2, yz + 62, 'latent abundance at every time point, observed once', 'middle', 'font-weight:600;fill:#0b0b0b');
      label(W / 2, yz + 84, 'dynamics carry each one to the next; drift is a fifth scale');
    }
  });
  document.querySelectorAll('[data-seg="series"] button').forEach((b) => b.addEventListener('click', () => {
    ST.series = b.dataset.v;
    document.querySelectorAll('[data-seg="series"] button').forEach((x) => x.classList.toggle('on', x.dataset.v === ST.series));
    document.querySelectorAll('.method-panel, .series-chart').forEach((p) => { p.hidden = p.dataset.method !== ST.series; });
    rerender('series');
  }));

  register('windows', (el) => {
    el.append(h('div', { class: 'viz-title' }, 'ABM windows and the two designs'));
    el.append(h('div', { class: 'viz-sub' }, 'Each simulation is sampled at every passage; windows end at the last passage before day 120. Forecasts are scored on the passages after it.'));
    const W = 520, Hh = 210, x0 = 30, n = 12, step = (W - x0 - 90) / (n - 1);
    const svg = s('svg', { width: '100%', viewBox: `0 0 ${W} ${Hh}`, role: 'img' }, el);
    const px = (i) => x0 + i * step;
    s('line', { x1: px(0) - 10, x2: px(n - 1) + 70, y1: 30, y2: 30, stroke: '#c3c2b7' }, svg);
    for (let i = 0; i < n; i++) s('circle', { cx: px(i), cy: 30, r: 4, fill: '#898781' }, svg);
    for (let i = 1; i <= 3; i++) s('circle', { cx: px(n - 1) + i * 20, cy: 30, r: 4, fill: '#fcfcfb', stroke: '#898781', 'stroke-width': 1.5 }, svg);
    s('text', { x: px(n - 1), y: 16, 'text-anchor': 'middle', class: 'tick', text: 'day 120' }, svg);
    s('text', { x: px(n - 1) + 40, y: 52, 'text-anchor': 'middle', class: 'tick', text: 'forecast' }, svg);
    [2, 4, 8].forEach((w, j) => {
      const y = 78 + j * 42;
      const a = n - w;
      s('text', { x: x0 - 6, y: y + 4, 'text-anchor': 'start', class: 'axis-label', text: '' }, svg);
      for (let i = a; i < n; i++) {
        const end = i === a || i === n - 1;
        s('circle', { cx: px(i), cy: y, r: end ? 6 : 4, fill: end ? '#0b0b0b' : '#fcfcfb', stroke: '#0b0b0b', 'stroke-width': 1.5,
          'data-tip': end ? `window of ${w}: used by both designs` : `window of ${w}: used only with all time points` }, svg);
      }
      s('line', { x1: px(a), x2: px(n - 1), y1: y, y2: y, stroke: '#0b0b0b', 'stroke-width': 1, opacity: 0.3 }, svg);
      s('text', { x: px(a) - 12, y: y + 4, 'text-anchor': 'end', class: 'axis-label', text: `window of ${w}` }, svg);
    });
    el.append(h('div', { class: 'legend' }, h('span', {}, h('i', { class: 'sw', style: 'background:#0b0b0b' }), '2 time points: first and last of the window'), h('span', {}, h('i', { class: 'sw', style: 'border:1.5px solid #0b0b0b;background:#fcfcfb' }), 'added with all time points')));
  });

  // ------------------------------------------------------------------ steps, toc, keys
  function initSteps() {
    const panel = document.querySelector('.step-panel');
    const list = document.querySelector('.step-list');
    if (!panel || !list) return;
    const steps = [...panel.querySelectorAll('.step')];
    let cur = 1, tab = 'what';
    for (const st of steps) {
      const b = h('button', { type: 'button', 'data-n': st.dataset.step, role: 'tab' }, h('b', {}, st.dataset.step), st.dataset.name);
      b.addEventListener('click', () => show(+st.dataset.step));
      list.append(b);
      st.prepend(h('div', { class: 'step-title' }, `${st.dataset.step}. ${st.dataset.name}`));
      const names = { what: 'What it does', eq: 'Equations', assume: 'Assumes', why: 'Why · vs alfak' };
      st.querySelectorAll('.tab').forEach((t) => t.setAttribute('data-label', names[t.dataset.tab]));
    }
    panel.querySelectorAll('.tabs button').forEach((b) => b.addEventListener('click', () => { tab = b.dataset.tab; show(cur); }));
    panel.querySelectorAll('.step-nav button').forEach((b) => b.addEventListener('click', () => show(clamp(cur + Number(b.dataset.move), 1, steps.length))));
    function show(n) {
      cur = n;
      for (const st of steps) {
        const on = +st.dataset.step === n;
        st.classList.toggle('on', on);
        st.classList.toggle('all', tab === 'all');
        st.querySelectorAll('.tab').forEach((t) => t.classList.toggle('on', tab === 'all' || t.dataset.tab === tab));
      }
      list.querySelectorAll('button').forEach((b) => b.classList.toggle('on', +b.dataset.n === n));
      panel.querySelectorAll('.tabs button').forEach((b) => b.classList.toggle('on', b.dataset.tab === tab));
    }
    document.querySelectorAll('.flow [data-step], .chart-map [data-step]').forEach((b) => b.addEventListener('click', () => {
      tab = 'what'; show(+b.dataset.step);
      document.getElementById('steps').scrollIntoView({ behavior: 'smooth' });
    }));
    show(1);
  }

  function initToc() {
    const toc = document.getElementById('toc');
    const secs = [...document.querySelectorAll('section.slide')];
    const links = {};
    toc.append(h('div', { style: 'font-weight:700;font-size:0.95rem;margin:0 8px 4px' }, 'KARST vs alfak'));
    for (const sec of secs) {
      if (sec.dataset.part) toc.append(h('div', { class: 'toc-part' }, sec.dataset.part));
      const a = h('a', { href: '#' + sec.id }, sec.dataset.title || sec.id);
      toc.append(a);
      links[sec.id] = a;
    }
    const io = new IntersectionObserver((ents) => {
      for (const e of ents) if (e.isIntersecting) {
        Object.values(links).forEach((l) => l.classList.remove('on'));
        links[e.target.id].classList.add('on');
      }
    }, { rootMargin: '-40% 0px -55% 0px' });
    secs.forEach((sc) => io.observe(sc));
    document.addEventListener('keydown', (e) => {
      if (e.target.closest && e.target.closest('input,select,textarea')) return;
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      const next = ['ArrowRight', 'PageDown'].includes(e.key), prev = ['ArrowLeft', 'PageUp'].includes(e.key);
      if (!next && !prev) return;
      e.preventDefault();
      const y = window.scrollY + 4;
      let i = 0;
      secs.forEach((sc, k) => { if (sc.offsetTop <= y) i = k; });
      let t = i;
      if (next) t = Math.min(secs.length - 1, i + 1);
      else t = window.scrollY > secs[i].offsetTop + 8 ? i : Math.max(0, i - 1);
      window.scrollTo({ top: secs[t].offsetTop, behavior: 'smooth' });
    });
  }

  // ------------------------------------------------------------------ flowcharts: click to enlarge
  function initFlowcharts() {
    const charts = [...document.querySelectorAll('figure.flowchart svg.flowchart-svg')];
    if (!charts.length) return;
    let open = null; // { svg, home, next, opener, zoom }
    const box = h('div', { class: 'fc-zoom', hidden: '', role: 'dialog', 'aria-modal': 'true', 'aria-label': 'Flowchart, enlarged' });
    const bar = h('div', { class: 'fc-bar' });
    const less = h('button', { type: 'button', 'aria-label': 'Smaller' }, '−');
    const more = h('button', { type: 'button', 'aria-label': 'Larger' }, '+');
    const close = h('button', { type: 'button', class: 'fc-close' }, 'Close (Esc)');
    bar.append(less, more, close);
    const stage = h('div', { class: 'fc-stage' });
    box.append(bar, stage);
    document.body.append(box);
    const size = () => {
      const vb = open.svg.viewBox.baseVal;
      open.svg.style.width = Math.round(vb.width * open.zoom) + 'px';
    };
    function show(svg) {
      const vb = svg.viewBox.baseVal;
      // fit the width of the window, at least the size of the page's figure
      const fit = Math.max(1.4, Math.min(3.2, (window.innerWidth - 60) / vb.width));
      open = { svg, home: svg.parentNode, next: svg.nextSibling, opener: document.activeElement, zoom: fit };
      svg.style.maxWidth = 'none';
      stage.append(svg);
      size();
      box.hidden = false;
      document.body.classList.add('fc-open');
      close.focus();
    }
    function hide() {
      if (!open) return;
      const { svg, home, next, opener } = open;
      svg.style.width = ''; svg.style.maxWidth = svg.dataset.maxw;
      home.insertBefore(svg, next);
      box.hidden = true;
      document.body.classList.remove('fc-open');
      open = null;
      if (opener && opener.focus) opener.focus();
    }
    for (const svg of charts) {
      svg.dataset.maxw = svg.style.maxWidth;
      svg.setAttribute('tabindex', '0');
      svg.addEventListener('click', () => { if (!open) show(svg); });
      svg.addEventListener('keydown', (e) => { if ((e.key === 'Enter' || e.key === ' ') && !open) { e.preventDefault(); show(svg); } });
    }
    less.addEventListener('click', () => { open.zoom = Math.max(1, open.zoom / 1.25); size(); });
    more.addEventListener('click', () => { open.zoom = Math.min(6, open.zoom * 1.25); size(); });
    close.addEventListener('click', hide);
    box.addEventListener('click', (e) => { if (e.target === box || e.target === stage) hide(); });
    document.addEventListener('keydown', (e) => {
      if (!open) return;
      if (e.key === 'Escape') { e.preventDefault(); hide(); }
      e.stopPropagation();
    }, true);
  }

  initToc();
  initSteps();
  initFlowcharts();
  renderAll();
  // charts change the layout after load: go to the linked section again
  if (location.hash) {
    const t = document.getElementById(decodeURIComponent(location.hash.slice(1)));
    if (t) { document.documentElement.style.scrollBehavior = 'auto'; t.scrollIntoView(); document.documentElement.style.scrollBehavior = ''; }
  }
  let rt = null;
  let lastW = window.innerWidth;
  window.addEventListener('resize', () => {
    if (Math.abs(window.innerWidth - lastW) < 20) return;
    lastW = window.innerWidth;
    clearTimeout(rt);
    rt = setTimeout(renderAll, 200);
  });
})();

// Ver11: click a figure to see it at full width (Esc or click to close).
(function () {
  'use strict';
  const imgs = [...document.querySelectorAll('figure.fig img')];
  if (!imgs.length) return;
  const box = document.createElement('div');
  box.className = 'img-zoom'; box.hidden = true; box.setAttribute('role', 'dialog'); box.setAttribute('aria-label', 'Figure, enlarged');
  const big = document.createElement('img');
  box.append(big);
  document.body.append(box);
  const hide = () => { box.hidden = true; big.removeAttribute('src'); };
  for (const im of imgs) {
    const show = () => { big.src = im.src; big.alt = im.alt; box.hidden = false; };
    im.addEventListener('click', show);
    im.addEventListener('keydown', (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); show(); } });
  }
  box.addEventListener('click', hide);
  document.addEventListener('keydown', (e) => { if (!box.hidden && e.key === 'Escape') { e.preventDefault(); hide(); } }, true);
})();
