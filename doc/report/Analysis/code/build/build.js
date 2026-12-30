// Builds the KARST explainer from its source (doc/report/Analysis/src/*.src.md):
//   English:   doc/karst_analysis_explained.md and .html
//   bilingual: doc/report/Analysis/karst_analysis_explained_Ver1.md and .html
//   node code/build/build.js            (from doc/report/Analysis)
// Source conventions:
//   :::zh ... :::                 a Chinese paragraph (bilingual version only, before its English one)
//   English || 中文               in the title and headings ("中文 / English" when bilingual)
//   English \|\| 中文             in a table cell ("中文<br>English" when bilingual)
//   <!--FIG:name:English || 中文-->  a figure: figures/name.svg (written here from flowcharts/*.pdf or by 05_figures.R)
//   {{key}}                       a number from results/numbers.json (04_numbers.R)
// The HTML files are single files: figures, formulas (KaTeX) and fonts are embedded.
// The build stops on a missing number or figure, on Chinese in the English files,
// and on any external reference in the HTML.
'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const { execFileSync } = require('child_process');

const ANALYSIS = path.resolve(__dirname, '..', '..');
const REPORT = path.resolve(ANALYSIS, '..');
const REPO = path.resolve(REPORT, '..', '..');
const FIGS = path.join(ANALYSIS, 'figures');
const FLOW = path.join(ANALYSIS, 'flowcharts');   // copies of Comp/flowcharts with this document's notation
const katexDir = path.join(REPORT, 'vendor', 'node_modules', 'katex');
const katex = require(katexDir);
const CJK = /[　-〿㐀-䶿一-鿿＀-￯]/;

// OUT_DIR and NUMBERS_FILE: a trial build elsewhere (never the delivered files).
const trial = process.env.OUT_DIR;
const out = {
  en: { md: trial ? path.join(trial, 'en.md') : path.join(REPO, 'doc', 'karst_analysis_explained.md'),
        html: trial ? path.join(trial, 'en.html') : path.join(REPO, 'doc', 'karst_analysis_explained.html'),
        figPrefix: 'report/Analysis/figures/' },
  bi: { md: trial ? path.join(trial, 'bi.md') : path.join(ANALYSIS, 'karst_analysis_explained_Ver1.md'),
        html: trial ? path.join(trial, 'bi.html') : path.join(ANALYSIS, 'karst_analysis_explained_Ver1.html'),
        figPrefix: 'figures/' },
};

// ------------------------------------------------------------ source and numbers
const srcDir = path.join(ANALYSIS, 'src');
const source = fs.readdirSync(srcDir).filter((f) => f.endsWith('.src.md')).sort()
  .map((f) => fs.readFileSync(path.join(srcDir, f), 'utf8')).join('\n');
const numbers = JSON.parse(fs.readFileSync(process.env.NUMBERS_FILE || path.join(ANALYSIS, 'results', 'numbers.json'), 'utf8'));
const missing = new Set();
const filled = source.replace(/\{\{([A-Za-z0-9_]+)\}\}/g, (_, k) => {
  if (!(k in numbers)) { missing.add(k); return `{{${k}}}`; }
  // a negative number takes a minus sign, not a hyphen
  return String(numbers[k]).replace(/(^|[\s|*(])-(?=\d)/g, '$1\u2212');
});
if (missing.size) throw new Error('numbers missing from results/numbers.json: ' + [...missing].join(', '));

// ------------------------------------------------------------ figures
function flowchartSvg(name) {
  const pdf = path.join(FLOW, `${name}.pdf`);
  if (!fs.existsSync(pdf)) return null;
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'karst-flow-'));
  try {
    const svgPath = path.join(tmp, `${name}.svg`);
    execFileSync('pdftocairo', ['-svg', pdf, svgPath], { stdio: ['ignore', 'ignore', 'pipe'] });
    return fs.readFileSync(svgPath, 'utf8');
  } finally { fs.rmSync(tmp, { recursive: true, force: true }); }
}
// ids prefixed by the figure's name (charts share glyph ids), coordinates rounded to 0.01
function cleanSvg(svg, name) {
  svg = svg.replace(/<\?xml[^>]*\?>\s*/, '');
  const pre = name.replace(/[^A-Za-z0-9]/g, '-') + '-';
  const ids = new Set([...svg.matchAll(/\bid="([^"]+)"/g)].map((m) => m[1]));
  svg = svg.replace(/\bid="([^"]+)"/g, (_, id) => `id="${pre}${id}"`);
  svg = svg.replace(/((?:xlink:)?href)="#([^"]+)"/g, (m, a, id) => (ids.has(id) ? `${a}="#${pre}${id}"` : m));
  svg = svg.replace(/url\(#([^)]+)\)/g, (m, id) => (ids.has(id) ? `url(#${pre}${id})` : m));
  svg = svg.replace(/-?\d+\.\d{3,}/g, (n) => String(Math.round(parseFloat(n) * 100) / 100));
  if (/<image\b/.test(svg)) throw new Error(`${name}: the figure contains a raster image`);
  return svg.trim();
}
const figNames = [...new Set([...filled.matchAll(/<!--FIG:([A-Za-z0-9_]+):/g)].map((m) => m[1]))];
const figSvg = {};
for (const name of figNames) {
  let svg = flowchartSvg(name);
  const file = path.join(FIGS, `${name}.svg`);
  if (svg === null) {
    if (!fs.existsSync(file)) throw new Error(`figure ${name}: neither Comp/flowcharts/${name}.pdf nor figures/${name}.svg`);
    svg = fs.readFileSync(file, 'utf8');
    figSvg[name] = cleanSvg(svg, name);
  } else {
    figSvg[name] = cleanSvg(svg, name);
    fs.writeFileSync(file, figSvg[name] + '\n');     // the md files show these
  }
}

// ------------------------------------------------------------ the two markdown versions
function variant(text, lang) {
  const lines = text.split('\n');
  const outLines = [];
  let inZh = false;
  for (const line of lines) {
    if (line.trim() === ':::zh') { inZh = true; continue; }
    if (inZh && line.trim() === ':::') { inZh = false; continue; }
    if (inZh) { if (lang === 'bi') outLines.push(line); continue; }
    outLines.push(line);
  }
  if (inZh) throw new Error('an unclosed :::zh block');
  let s = outLines.join('\n');
  // title and headings
  s = s.replace(/^(title: ")(.*?) \|\| (.*?)(")$/m, (_, a, en, zh, z) => a + (lang === 'bi' ? `${zh} / ${en}` : en) + z);
  s = s.replace(/^(#{1,6} )(.*?) \|\| (.*)$/gm, (_, h, en, zh) => {
    if (lang !== 'bi') return h + en;
    const num = en.match(/^(\d+(?:\.\d+)*|[A-Z]+\.\d+|[A-Z]\.)\s+/);   // "0.1 ", "II.1 ", "A. ": shown once
    return h + (num && zh.startsWith(num[1]) ? `${zh} / ${en.slice(num[0].length)}` : `${zh} / ${en}`);
  });
  // table cells
  s = s.replace(/^\|.*\|$/gm, (row) => row.replace(/([^|]*?) \\\|\\\| ([^|]*?)(?= \|)/g, (_, en, zh) =>
    ' ' + (lang === 'bi' ? `${zh.trim()}<br>${en.trim()}` : en.trim())));
  // figures
  s = s.replace(/<!--FIG:([A-Za-z0-9_]+):(.*?) \|\| (.*?)-->/g, (_, name, en, zh) => {
    const cap = (lang === 'bi' ? `${zh} / ${en}` : en).replace(/[[\]]/g, '');
    return `![${cap}](${out[lang].figPrefix}${name}.svg)`;
  });
  if (/\\\|\\\||(^|[^\\])\|\| /m.test(s.replace(/\$[^$]*\$/g, ''))) throw new Error(`${lang}: a "||" was not resolved`);
  if (/:::|\{\{/.test(s)) throw new Error(`${lang}: an unresolved block or number`);
  return s.replace(/\n{3,}/g, '\n\n');
}
const md = { en: variant(filled, 'en'), bi: variant(filled, 'bi') };
if (CJK.test(md.en)) {
  const bad = md.en.split('\n').filter((l) => CJK.test(l)).slice(0, 5);
  throw new Error('Chinese in the English version:\n' + bad.join('\n'));
}
const stamp = new Date().toISOString().slice(0, 10);
const headerNote = {
  en: `<!-- Generated by doc/report/Analysis/code/build/build.js on ${stamp} from doc/report/Analysis/src; edit the source, not this file. -->\n`,
  bi: `<!-- Generated by code/build/build.js on ${stamp} from src/; edit the source, not this file. -->\n`,
};
for (const lang of ['en', 'bi']) fs.writeFileSync(out[lang].md, md[lang].replace(/^(---\n[\s\S]*?\n---\n)/, `$1${headerNote[lang]}`));

// ------------------------------------------------------------ HTML
let kcss = fs.readFileSync(path.join(katexDir, 'dist', 'katex.min.css'), 'utf8');
kcss = kcss.replace(/src:url\(fonts\/([^)]+?)\.woff2\) format\("woff2"\)(?:,url\([^)]+\) format\("[^"]+"\))*/g, (_, name) => {
  const b64 = fs.readFileSync(path.join(katexDir, 'dist', 'fonts', name + '.woff2')).toString('base64');
  return `src:url(data:font/woff2;base64,${b64}) format("woff2")`;
});
const css = fs.readFileSync(path.join(__dirname, 'style.css'), 'utf8') + '\n' + kcss;
const decode = (t) => t.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, '&');
const meta = {
  en: `KARST ${numbers.karst_version} (commit ${numbers.commit}) · built ${stamp} · every number computed with this version on the example data`,
  bi: `KARST ${numbers.karst_version}（提交 ${numbers.commit}）· 生成于 ${stamp} · 所有数字均由该版本在例子数据上算出<br>KARST ${numbers.karst_version} (commit ${numbers.commit}) · built ${stamp} · every number computed with this version on the example data`,
};
for (const lang of ['en', 'bi']) {
  const tmpMd = path.join(os.tmpdir(), `karst-explained-${lang}.md`);
  fs.writeFileSync(tmpMd, md[lang]);
  let html = execFileSync('pandoc', [tmpMd, '-f', 'markdown', '-t', 'html5', '-s', '--wrap=none', '--math-method=mathjax', '--toc', '--toc-depth=2',
    '--template', path.join(__dirname, 'template.html'),
    '-V', `lang=${lang === 'bi' ? 'zh' : 'en'}`, '-V', `meta=${meta[lang]}`,
    '-V', `toctitle=${lang === 'bi' ? '目录 / Contents' : 'Contents'}`], { encoding: 'utf8', maxBuffer: 1 << 28 });
  fs.rmSync(tmpMd);
  html = html.replace(/<span\s+class="math (inline|display)">\\[([]([\s\S]*?)\\[)\]]<\/span>/g, (_, kind, tex) =>
    katex.renderToString(decode(tex), { displayMode: kind === 'display', throwOnError: true, strict: 'ignore' }));
  if (/<span\s+class="math (inline|display)"/.test(html)) throw new Error(`${lang}: math left unrendered`);
  html = html.replace(/<img src="([^"]+?)\/?([A-Za-z0-9_]+)\.svg"[^>]*>/g, (m, dir, name) => {
    if (!figSvg[name]) throw new Error(`${lang}: no figure ${name}`);
    return figSvg[name];
  });
  if (lang === 'bi') html = html.replace(/<(p|li)>([\s\S]*?)<\/\1>/g, (m, tag, inner) =>
    (CJK.test(inner.replace(/<[^>]+>/g, '')) ? `<${tag} class="zh">${inner}</${tag}>` : m));
  html = html.replace('/*CSS*/', css);
  const external = html.match(/(?:src|href)\s*=\s*["']?(?!#|data:)[^"' >]+/gi) || [];
  const cssUrls = (html.match(/url\((?!data:|#)[^)]+\)/g) || []);
  if (external.length || cssUrls.length) throw new Error(`${lang}: external references: ` + external.concat(cssUrls).join(', '));
  if (lang === 'en' && CJK.test(html.replace(/<style>[\s\S]*?<\/style>/, ''))) throw new Error('en: Chinese in the HTML');
  fs.writeFileSync(out[lang].html, html);
  console.log(`${lang}: ${path.relative(REPO, out[lang].md)}, ${path.relative(REPO, out[lang].html)} (${Math.round(html.length / 1024)} kB)`);
}
