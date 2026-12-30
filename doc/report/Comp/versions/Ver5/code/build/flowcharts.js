// Comp report: the 16:9 redraws of the KARST flowcharts (Comp/flowcharts/*.pdf,
// TikZ; the originals in doc/flowcharts are unchanged) as inline SVG. Copied
// from doc/report/build/flowcharts.js with the folder changed. build.js replaces each
//   <!--FLOWCHART:<name>:<text for screen readers>-->
// in the page with the chart <name> (Comp/flowcharts/<name>.pdf).
// - The PDF must be newer than its .tex and flowstyle.tex; otherwise the build stops
//   (rebuild the PDFs with Comp/flowcharts/build.sh, which needs pdflatex).
// - pdftocairo (poppler) converts it; the text becomes glyph outlines, so the chart
//   looks exactly as in the method document.
// - Each chart's ids get the chart's name as prefix (the charts share glyph ids), and
//   coordinates are rounded to 0.01 pt (a fifth of the size, no visible change).
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');

const flowDir = path.resolve(__dirname, '..', '..', 'flowcharts');
const PX_PER_PT = 1.7; // largest display width: 1.7 px per pt keeps the \small text near 15 px

function convert(name) {
  const pdf = path.join(flowDir, `${name}.pdf`);
  if (!fs.existsSync(pdf)) throw new Error(`missing flowchart ${pdf}`);
  const built = fs.statSync(pdf).mtimeMs;
  for (const src of [`${name}.tex`, 'flowstyle.tex']) {
    const f = path.join(flowDir, src);
    if (fs.existsSync(f) && fs.statSync(f).mtimeMs > built + 1000) {
      throw new Error(`Comp/flowcharts/${name}.pdf is older than ${src}: run Comp/flowcharts/build.sh`);
    }
  }
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'karst-flow-'));
  const out = path.join(tmp, `${name}.svg`);
  try {
    execFileSync('pdftocairo', ['-svg', pdf, out], { stdio: ['ignore', 'ignore', 'pipe'] });
    return fs.readFileSync(out, 'utf8');
  } catch (e) {
    throw new Error(`pdftocairo failed on ${pdf} (install poppler): ${e.message}`);
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
}

function clean(svg, name, label) {
  svg = svg.replace(/<\?xml[^>]*\?>\s*/, '');
  const pre = name.replace(/[^A-Za-z0-9]/g, '-') + '-';
  const ids = new Set([...svg.matchAll(/\bid="([^"]+)"/g)].map((m) => m[1]));
  svg = svg.replace(/\bid="([^"]+)"/g, (_, id) => `id="${pre}${id}"`);
  svg = svg.replace(/((?:xlink:)?href)="#([^"]+)"/g, (m, a, id) => (ids.has(id) ? `${a}="#${pre}${id}"` : m));
  svg = svg.replace(/url\(#([^)]+)\)/g, (m, id) => (ids.has(id) ? `url(#${pre}${id})` : m));
  svg = svg.replace(/-?\d+\.\d{3,}/g, (n) => String(Math.round(parseFloat(n) * 100) / 100));
  const head = svg.match(/<svg\b[^>]*>/);
  if (!head) throw new Error(`${name}: no <svg> element`);
  const vb = head[0].match(/viewBox="([^"]+)"/);
  if (!vb) throw new Error(`${name}: no viewBox`);
  const [, , w, h] = vb[1].trim().split(/[\s,]+/).map(Number);
  const esc = (t) => t.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;');
  const open = `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="${vb[1]}"`
    + ` class="flowchart-svg" data-chart="${name}" role="img" aria-label="${esc(label)}"`
    + ` style="max-width:${Math.round(w * PX_PER_PT)}px;aspect-ratio:${w.toFixed(2)} / ${h.toFixed(2)}">`;
  svg = svg.replace(head[0], open);
  if (/<image\b/.test(svg)) throw new Error(`${name}: the chart contains a raster image`);
  return { svg: svg.trim(), width: w, height: h };
}

// Replace every placeholder in html; returns { html, charts: [{ name, kb }] }.
function embedFlowcharts(html) {
  const charts = [];
  html = html.replace(/<!--FLOWCHART:([A-Za-z0-9_]+):([^>]*?)-->/g, (_, name, label) => {
    const c = clean(convert(name), name, label.trim());
    charts.push({ name, kb: Math.round(c.svg.length / 1024) });
    return c.svg;
  });
  if (/<!--FLOWCHART/.test(html)) throw new Error('a FLOWCHART placeholder was not replaced (form: <!--FLOWCHART:name:label-->)');
  return { html, charts };
}

module.exports = { embedFlowcharts, flowDir };
