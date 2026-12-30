// Assembles the single-file report karst_report_VerN.html.
// - {{fact}}            -> value from data/data.json (the build fails if one is missing)
// - <tex>..</tex>       -> KaTeX, inline
// - <texd>..</texd>     -> KaTeX, display
// - <!--FLOWCHART:name:label--> -> doc/flowcharts/name.pdf as inline SVG (build/flowcharts.js)
// - <!--LOGO:file:alt-->, <!--FAVICON:file--> -> doc/logo/file as a data URI
// - style.css, KaTeX css with its woff2 fonts as data URIs, the data and app.js are inlined
// A version is never overwritten: each build writes the next VerN and keeps a copy of
// the sources that built it in versions/VerN/ (both git-ignored).
//
//   node build/build.js Ver1              (from doc/report)
//   node build/build.js Ver1 --replace    (rebuild a version that has not been delivered)
'use strict';
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const katexDir = path.join(root, 'vendor', 'node_modules', 'katex');
if (!fs.existsSync(katexDir)) throw new Error('KaTeX is missing: run "npm ci --prefix vendor" in doc/report');
const katex = require(katexDir);
const read = (...p) => fs.readFileSync(path.join(root, ...p), 'utf8');

const ver = process.argv[2];
const replace = process.argv.includes('--replace');
if (!ver || !/^Ver\d+$/.test(ver)) throw new Error('give a version, e.g. node build/build.js Ver1');
const out = path.join(root, `karst_report_${ver}.html`);
if (fs.existsSync(out) && !replace) throw new Error(`${path.basename(out)} exists; build the next version (or pass --replace)`);

const data = JSON.parse(read('data', 'data.json'));
let html = read('src', 'index.html');

// facts
const missing = new Set();
const used = new Set();
html = html.replace(/\{\{([A-Za-z0-9_]+)\}\}/g, (_, k) => {
  if (!(k in data.facts)) { missing.add(k); return '??'; }
  used.add(k);
  return String(data.facts[k]);
});
if (missing.size) throw new Error('missing facts: ' + [...missing].join(', '));

// flowcharts of doc/flowcharts, inline SVG
const { embedFlowcharts, flowDir } = require('./flowcharts');
const fc = embedFlowcharts(html);
html = fc.html;

// KARST logo (doc/logo) as data URIs: <!--FAVICON:file--> and <!--LOGO:file:alt text-->
const logoDir = path.resolve(root, '..', 'logo');
const mime = { svg: 'image/svg+xml', png: 'image/png' };
const logos = new Set();
const dataUri = (name) => {
  const f = path.join(logoDir, name);
  const type = mime[path.extname(name).slice(1)];
  if (!type) throw new Error(`logo ${name}: not an .svg or .png`);
  if (!fs.existsSync(f)) throw new Error(`missing logo ${f}: see doc/logo/README.md`);
  logos.add(name);
  return { type, uri: `data:${type};base64,${fs.readFileSync(f).toString('base64')}` };
};
html = html.replace(/<!--FAVICON:([A-Za-z0-9_.-]+)-->/g, (_, n) => {
  const d = dataUri(n);
  return `<link rel="icon" type="${d.type}" href="${d.uri}">`;
});
html = html.replace(/<!--LOGO:([A-Za-z0-9_.-]+):([^>]*?)-->/g, (_, n, alt) =>
  `<img src="${dataUri(n).uri}" alt="${alt.trim().replace(/&/g, '&amp;').replace(/"/g, '&quot;')}">`);
if (/<!--(LOGO|FAVICON)/.test(html)) throw new Error('a LOGO or FAVICON placeholder was not replaced');

// formulas
const decode = (t) => t.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
let nTex = 0;
html = html.replace(/<(texd?)>([\s\S]*?)<\/\1>/g, (_, tag, tex) => {
  nTex++;
  return katex.renderToString(decode(tex.trim()), { displayMode: tag === 'texd', throwOnError: true, strict: 'ignore' });
});

// KaTeX css with fonts inlined (woff2 only)
let kcss = fs.readFileSync(path.join(katexDir, 'dist', 'katex.min.css'), 'utf8');
kcss = kcss.replace(/src:url\(fonts\/([^)]+?)\.woff2\) format\("woff2"\)(?:,url\([^)]+\) format\("[^"]+"\))*/g, (_, name) => {
  const b64 = fs.readFileSync(path.join(katexDir, 'dist', 'fonts', name + '.woff2')).toString('base64');
  return `src:url(data:font/woff2;base64,${b64}) format("woff2")`;
});
if (/url\(fonts\//.test(kcss)) throw new Error('a KaTeX font was not inlined');

const css = read('src', 'style.css');
const js = read('src', 'app.js');
// embed only the tables the page's script reads (D.<name>); the facts are already in the text
const tables = Object.keys(data).filter((k) => k !== 'facts' && new RegExp(`\\bD\\.${k}\\b`).test(js));
const unknown = [...new Set((js.match(/\bD\.([A-Za-z0-9_]+)/g) || []).map((m) => m.slice(2)))].filter((k) => !(k in data));
if (unknown.length) throw new Error('app.js reads tables that data.json lacks: ' + unknown.join(', '));
const embedded = Object.fromEntries(tables.map((k) => [k, data[k]]));
const json = JSON.stringify(embedded).replace(/</g, '\\u003c');

html = html.replace('<!--STYLE-->', () => `<style>\n${kcss}\n</style>\n<style>\n${css}\n</style>`);
html = html.replace('<!--DATA-->', () => `<script type="application/json" id="data">${json}</script>`);
html = html.replace('<!--SCRIPT-->', () => `<script>\n${js}\n</script>`);

// checks: nothing external, nothing left over
const external = html.match(/(?:src|href)\s*=\s*["']?(?:https?:)?\/\/[^"' >]+/gi) || [];
const cssUrls = html.match(/url\((?!data:|#)[^)]*\)/g) || [];
if (external.length || cssUrls.length) throw new Error('external references: ' + external.concat(cssUrls).join(', '));
if (/\{\{|<\/?texd?>|<!--(STYLE|DATA|SCRIPT)-->/.test(html)) throw new Error('unreplaced placeholder');

fs.writeFileSync(out, html);
// keep the sources of this version
const snap = path.join(root, 'versions', ver);
fs.rmSync(snap, { recursive: true, force: true });
for (const dir of ['src', 'build']) fs.cpSync(path.join(root, dir), path.join(snap, dir), { recursive: true });
fs.copyFileSync(path.join(root, 'data', 'data.json'), path.join(snap, 'data.json'));
// and the flowcharts it embedded (sources and PDFs)
if (fc.charts.length) {
  fs.mkdirSync(path.join(snap, 'flowcharts'), { recursive: true });
  for (const f of fs.readdirSync(flowDir).filter((f) => /\.(tex|pdf|sh)$/.test(f))) {
    fs.copyFileSync(path.join(flowDir, f), path.join(snap, 'flowcharts', f));
  }
}
// and the logo files it embedded
if (logos.size) {
  fs.mkdirSync(path.join(snap, 'logo'), { recursive: true });
  for (const n of logos) fs.copyFileSync(path.join(logoDir, n), path.join(snap, 'logo', n));
}
console.log(`logo: ${[...logos].join(', ') || 'none'}`);
console.log(`flowcharts: ${fc.charts.map((c) => `${c.name} ${c.kb} KB`).join(', ') || 'none'}`);

console.log(`tables: ${tables.join(', ')}`);
console.log(`formulas: ${nTex}  facts: ${used.size} used of ${Object.keys(data.facts).length}  size: ${(fs.statSync(out).size / 1024).toFixed(0)} KB`);
console.log(out);
