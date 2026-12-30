// Assembles doc/report/Comp/karst_comparison_VerN.html, N = OUT_NAME below (the KARST vs alfak
// comparison report) from the files of doc/report/Comp. Adapted from Ver11's
// code/build/build.js. It does no analysis: every number comes from
// results/facts/*.json, every figure from figures/, every page table from
// tables/, all written by the scripts in code/ (or copied unchanged from Ver11
// by code/00_copy_ver11.R).
//
//   node code/build/build.js            (from doc/report/Comp)
//   node code/build/build.js --replace  (rebuild a version that has not been delivered)
//
// Page sources (src/): skeleton_head.html, sections/*.html in file-name order,
// skeleton_tail.html, style.css, app.js (Ver10's widgets of Parts 1-2).
// Placeholders:
//   {{key}}                                   a fact (unique across results/facts/*.json)
//   <figure class="fig .." data-fig="s/n">    figures/s/n.png, embedded as a data URI; the
//                                             figure must have been written by a script
//                                             (logs/figures/s__n.txt) and be newer than it
//   <!--TABLE:s/n-->                          tables/s/n.tsv as an HTML table
//   <tex>..</tex>, <texd>..</texd>            KaTeX (doc/report/vendor)
//   <!--FLOWCHART:name:label-->               Comp/flowcharts/name.pdf (the 16:9 redraws) as inline SVG
//   <!--LOGO:file:alt-->, <!--FAVICON:file--> doc/logo/file
// The build stops on a missing fact, figure, table or provenance, and on any
// external reference left in the page.
'use strict';
const fs = require('fs');
const path = require('path');

const V11 = path.resolve(__dirname, '..', '..');   // the Comp folder (name kept from Ver11's build)
const REPORT = path.resolve(V11, '..');
const REPO = path.resolve(REPORT, '..', '..');
// BUILD_ONLY=a.html,b.html BUILD_OUT=/tmp/x.html: a preview of some section files (for checking pages; never the report).
const preview = Boolean(process.env.BUILD_OUT);
// Ver1-Ver5 are delivered and kept (their sources: versions/Ver1-Ver5); this folder builds Ver6.
const OUT_NAME = 'karst_comparison_Ver6.html';
const out = preview ? process.env.BUILD_OUT : path.join(V11, OUT_NAME);
const replace = process.argv.includes('--replace') || preview;
if (fs.existsSync(out) && !replace) throw new Error(`${OUT_NAME} exists; pass --replace to rebuild an undelivered version`);
// A delivered page (its sha256 recorded under versions/VerN/) is never overwritten, even with --replace.
const versionsDir = path.join(V11, 'versions');
if (!preview && fs.existsSync(versionsDir)) {
  for (const v of fs.readdirSync(versionsDir)) {
    const d = path.join(versionsDir, v);
    if (!fs.statSync(d).isDirectory()) continue;
    for (const f of fs.readdirSync(d).filter((x) => x.endsWith('.sha256'))) {
      if (fs.readFileSync(path.join(d, f), 'utf8').split('\n').some((l) => l.trim().endsWith(' ' + OUT_NAME))) {
        throw new Error(`${OUT_NAME} is a delivered version (versions/${v}/${f}); change OUT_NAME for a new version`);
      }
    }
  }
}
const katexDir = path.join(REPORT, 'vendor', 'node_modules', 'katex');
if (!fs.existsSync(katexDir)) throw new Error('KaTeX is missing: run "npm ci --prefix vendor" in doc/report');
const katex = require(katexDir);
const read = (...p) => fs.readFileSync(path.join(V11, ...p), 'utf8');

// ---------------------------------------------------------------- page text
const sectionDir = path.join(V11, 'src', 'sections');
const only = process.env.BUILD_ONLY ? process.env.BUILD_ONLY.split(',') : null;
const sections = fs.readdirSync(sectionDir).filter((f) => f.endsWith('.html') && (!only || only.includes(f))).sort();
let html = read('src', 'skeleton_head.html') + '\n' +
  sections.map((f) => `<!-- ===== ${f} ===== -->\n` + fs.readFileSync(path.join(sectionDir, f), 'utf8')).join('\n') +
  '\n' + read('src', 'skeleton_tail.html');

// ---------------------------------------------------------------- facts
const facts = {};
const factDir = path.join(V11, 'results', 'facts');
for (const f of fs.readdirSync(factDir).filter((x) => x.endsWith('.json')).sort()) {
  const j = JSON.parse(fs.readFileSync(path.join(factDir, f), 'utf8'));
  for (const [k, v] of Object.entries(j)) {
    const val = Array.isArray(v) ? v.join(' ') : String(v);
    if (k in facts && facts[k].value !== val) throw new Error(`fact ${k} differs between ${facts[k].file} and ${f}`);
    facts[k] = { value: val, file: f };
  }
}
const missing = new Set();
const used = new Set();
html = html.replace(/\{\{([A-Za-z0-9_]+)\}\}/g, (_, k) => {
  if (!(k in facts)) { missing.add(k); return '??'; }
  used.add(k);
  return facts[k].value;
});
if (missing.size) throw new Error('missing facts: ' + [...missing].join(', '));

// ---------------------------------------------------------------- figures
const figs = [];
html = html.replace(/<figure class="fig([^"]*)" data-fig="([A-Za-z0-9_/.-]+)"([^>]*)>([\s\S]*?)<\/figure>/g, (_, cls, key, rest, inner) => {
  const [section, name] = key.split('/');
  const png = path.join(V11, 'figures', section, name + '.png');
  const pdf = path.join(V11, 'figures', section, name + '.pdf');
  if (!fs.existsSync(png) || !fs.existsSync(pdf)) throw new Error(`figure ${key}: PNG or PDF missing`);
  const logf = path.join(V11, 'logs', 'figures', `${section}__${name}.txt`);
  if (!fs.existsSync(logf)) throw new Error(`figure ${key}: no provenance (logs/figures); rerun its script`);
  const script = fs.readFileSync(logf, 'utf8').split('\n')[0].trim();
  const scriptPath = path.join(V11, script);
  if (!fs.existsSync(scriptPath)) throw new Error(`figure ${key}: its script ${script} does not exist`);
  if (fs.statSync(png).mtimeMs + 1000 < fs.statSync(scriptPath).mtimeMs) throw new Error(`figure ${key} is older than ${script}: rerun it`);
  figs.push({ key, script });
  const cap = inner.replace(/<figcaption>([\s\S]*?)<\/figcaption>/, (m, c) =>
    `<figcaption>${c} <span class="fig-src">Figure files: <code>figures/${section}/${name}.pdf</code> and <code>.png</code>; script <code>${script}</code>.</span></figcaption>`);
  const uri = 'data:image/png;base64,' + fs.readFileSync(png).toString('base64');
  return `<figure class="fig${cls}" data-fig="${key}"${rest}><img src="${uri}" alt="${key}" tabindex="0">${cap}</figure>`;
});
if (/data-fig="[^"]*"[^>]*>(?!<img)/.test(html)) throw new Error('a figure placeholder was not replaced');

// ---------------------------------------------------------------- tables
const escHtml = (t) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const tables = [];
html = html.replace(/<!--TABLE:([A-Za-z0-9_/.-]+)-->/g, (_, key) => {
  const f = path.join(V11, 'tables', key + '.tsv');
  if (!fs.existsSync(f)) throw new Error(`table ${key}: tables/${key}.tsv missing`);
  const lines = fs.readFileSync(f, 'utf8').replace(/\n+$/, '').split('\n').map((l) => l.split('\t'));
  tables.push(key);
  const head = '<tr>' + lines[0].map((c) => `<th>${escHtml(c)}</th>`).join('') + '</tr>';
  const body = lines.slice(1).map((r) => '<tr>' + r.map((c) => `<td>${escHtml(c)}</td>`).join('') + '</tr>').join('\n');
  return `<div class="table-scroll"><table class="cmp small data-table" data-table="${key}"><thead>${head}</thead><tbody>\n${body}\n</tbody></table></div>`;
});

// ---------------------------------------------------------------- flowcharts, logo
const { embedFlowcharts } = require(path.join(__dirname, 'flowcharts.js'));
const fc = embedFlowcharts(html);
html = fc.html;
const logoDir = path.join(REPO, 'doc', 'logo');
const mime = { svg: 'image/svg+xml', png: 'image/png' };
const logos = new Set();
const dataUri = (name) => {
  const f = path.join(logoDir, name);
  const type = mime[path.extname(name).slice(1)];
  if (!type || !fs.existsSync(f)) throw new Error(`logo ${name} missing`);
  logos.add(name);
  return { type, uri: `data:${type};base64,${fs.readFileSync(f).toString('base64')}` };
};
html = html.replace(/<!--FAVICON:([A-Za-z0-9_.-]+)-->/g, (_, n) => { const d = dataUri(n); return `<link rel="icon" type="${d.type}" href="${d.uri}">`; });
html = html.replace(/<!--LOGO:([A-Za-z0-9_.-]+):([^>]*?)-->/g, (_, n, alt) =>
  `<img src="${dataUri(n).uri}" alt="${alt.trim().replace(/&/g, '&amp;').replace(/"/g, '&quot;')}">`);

// ---------------------------------------------------------------- formulas
const decode = (t) => t.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
html = html.replace(/<(texd?)>([\s\S]*?)<\/\1>/g, (_, tag, tex) =>
  katex.renderToString(decode(tex.trim()), { displayMode: tag === 'texd', throwOnError: true, strict: 'ignore' }));
let kcss = fs.readFileSync(path.join(katexDir, 'dist', 'katex.min.css'), 'utf8');
kcss = kcss.replace(/src:url\(fonts\/([^)]+?)\.woff2\) format\("woff2"\)(?:,url\([^)]+\) format\("[^"]+"\))*/g, (_, name) => {
  const b64 = fs.readFileSync(path.join(katexDir, 'dist', 'fonts', name + '.woff2')).toString('base64');
  return `src:url(data:font/woff2;base64,${b64}) format("woff2")`;
});

// ---------------------------------------------------------------- style, data, script
const css = read('src', 'style.css');
const js = read('src', 'app.js');
const D = { labels: JSON.parse(fs.readFileSync(path.join(V11, 'results', 'carried', 'labels.json'), 'utf8')) };
const unknown = [...new Set((js.match(/\bD\.([A-Za-z0-9_]+)/g) || []).map((m) => m.slice(2)))].filter((k) => !(k in D));
// Ver10's app.js reads its chart tables only inside widgets that Ver11 no longer has; check that none is on the page.
const present = new Set([...html.matchAll(/data-(?:viz|widget)="([A-Za-z0-9_]+)"/g)].map((m) => m[1]));
for (const w of present) if (!['neighbourhood', 'lattice', 'series', 'windows'].includes(w)) throw new Error(`widget ${w} needs Ver10 chart data`);
const json = JSON.stringify(D).replace(/</g, '\\u003c');
html = html.replace('<!--STYLE-->', () => `<style>\n${kcss}\n</style>\n<style>\n${css}\n</style>`);
html = html.replace('<!--DATA-->', () => `<script type="application/json" id="data">${json}</script>`);
html = html.replace('<!--SCRIPT-->', () => `<script>\n${js}\n</script>`);

// ---------------------------------------------------------------- checks
const external = html.match(/(?:src|href)\s*=\s*["']?(?:https?:)?\/\/[^"' >]+/gi) || [];
const cssUrls = html.match(/url\((?!data:|#)[^)]*\)/g) || [];
if (external.length || cssUrls.length) throw new Error('external references: ' + external.concat(cssUrls).join(', '));
if (/\{\{|<\/?texd?>|<!--(STYLE|DATA|SCRIPT|TABLE|FLOWCHART|LOGO|FAVICON)/.test(html)) throw new Error('unreplaced placeholder');
fs.writeFileSync(out, html);
if (preview) { console.log(`preview ${out}: ${sections.join(', ')}`); process.exit(0); }

// ---------------------------------------------------------------- record what was embedded
fs.mkdirSync(path.join(V11, 'logo'), { recursive: true });
for (const n of logos) fs.copyFileSync(path.join(logoDir, n), path.join(V11, 'logo', n));
const unusedFacts = Object.keys(facts).filter((k) => !used.has(k));
fs.writeFileSync(path.join(V11, 'logs', 'build_manifest.json'), JSON.stringify({
  built: new Date().toISOString(), page: path.relative(REPO, out), bytes: Buffer.byteLength(html),
  sections, figures: figs, tables, facts_used: used.size, facts_unused: unusedFacts.length, flowcharts: fc.charts, logos: [...logos],
}, null, 2));
console.log(`wrote ${path.relative(REPO, out)}: ${(Buffer.byteLength(html) / 1e6).toFixed(1)} MB, ${sections.length} section files, ` +
  `${figs.length} figures, ${tables.length} tables, ${used.size} facts (${unusedFacts.length} unused)`);
