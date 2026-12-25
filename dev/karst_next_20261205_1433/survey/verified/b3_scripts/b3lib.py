"""B3 verification helpers. Fetches source pages (papers, repository metadata pages) and matches quotes.
Full texts are cached OUTSIDE the study folder (scratch) and deleted at the end of B3: the study folder
must hold no result text of unseen sets. No cell-level file or count matrix is fetched."""
import os, re, sys, json, time, subprocess, hashlib, html, unicodedata, urllib.request, urllib.parse, csv
csv.field_size_limit(10**9)
CACHE = os.environ.get('B3_CACHE', '/private/tmp/claude-107865/s/658345005886/scratchpad/b3_cache')
STUDY = '/Users/4482173/Documents/GitHub/karst/dev/karst_next_20261205_1433'
UA = 'Mozilla/5.0 (compatible; survey-verification/1.0)'
FIELDS = ['system','tissue','technology','cn_resolution','n_timepoints','timepoint_labels','interval_days',
          'interval_passages','interval_divisions_est','doubling_time_hours','cells_per_timepoint_qc','treatment',
          'ploidy_or_wgd','lineage_structure','access','accession','licence','has_processed_cn_matrix','seen_by_karst']
STREAMS = ['organoids','cell_lines','pdx','patients']

def rows(stream, sub='raw'):
    with open(f'{STUDY}/survey/{sub}/{stream}.tsv') as f:
        return list(csv.DictReader(f, delimiter='\t'))

def get(url, tries=3, timeout=60, binary=False):
    """Cached GET. Returns text ('' on failure; failure code cached as .err)."""
    key = hashlib.sha256(url.encode()).hexdigest()[:24]
    p = os.path.join(CACHE, key)
    if os.path.exists(p):
        b = open(p, 'rb').read()
        return b if binary else b.decode('utf-8', 'replace')
    if os.path.exists(p + '.err'):
        return b'' if binary else ''
    err = ''
    for i in range(tries):
        # curl is used because python's urllib fails certificate checks on this machine
        r = subprocess.run(['curl', '-sS', '-L', '--compressed', '-m', str(timeout), '-A', UA, '-o', p + '.tmp', '-w', '%{http_code}', url],
                           capture_output=True, text=True)
        code = r.stdout.strip()[-3:]
        if r.returncode == 0 and code in ('200', '206'):
            os.replace(p + '.tmp', p)
            time.sleep(0.34)
            b = open(p, 'rb').read()
            return b if binary else b.decode('utf-8', 'replace')
        err = f'curl rc={r.returncode} http={code} {r.stderr.strip()[:200]}'
        if os.path.exists(p + '.tmp'): os.remove(p + '.tmp')
        if code.startswith('4') and code != '429':
            break
        time.sleep(2 + 2 * i)
    open(p + '.err', 'w').write(url + '\n' + err + '\n')
    return b'' if binary else ''

def strip_tags(x):
    x = re.sub(r'(?is)<(script|style)[^>]*>.*?</\1>', ' ', x)
    x = re.sub(r'(?s)<[^>]+>', ' ', x)
    return html.unescape(x)

def norm(x):
    x = unicodedata.normalize('NFKC', x)
    x = x.replace('‐', '-').replace('‑', '-').replace('‒', '-').replace('–', '-').replace('—', '-').replace('−', '-')
    x = x.replace('‘', "'").replace('’', "'").replace('“', '"').replace('”', '"')
    x = re.sub(r'\s+', ' ', x)
    return x.strip().lower()

def squash(x):
    """Aggressive normalisation: letters and digits only."""
    return re.sub(r'[^a-z0-9]+', '', norm(x))

def pmc_xml(pmcid):
    pmcid = pmcid.upper()
    t = get(f'https://www.ebi.ac.uk/europepmc/webservices/rest/{pmcid}/fullTextXML')
    if len(t) < 2000:
        t = get(f'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pmc&id={pmcid[3:]}&retmode=xml')
    return t

def pubmed_xml(pmid):
    return get(f'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pubmed&id={pmid}&retmode=xml')

def epmc_core(query):
    return get('https://www.ebi.ac.uk/europepmc/webservices/rest/search?format=json&resultType=core&pageSize=5&query=' + urllib.parse.quote(query))

def source_text(link):
    """Return (kind, raw text) for a link of the sheet, by an API route where one exists."""
    l = link.strip()
    m = re.search(r'(?:pmc\.ncbi\.nlm\.nih\.gov|ncbi\.nlm\.nih\.gov/pmc)/articles/(PMC\d+)', l)
    if m:
        return 'pmc', pmc_xml(m.group(1))
    m = re.search(r'pubmed\.ncbi\.nlm\.nih\.gov/(\d+)', l)
    if m:
        return 'pubmed', pubmed_xml(m.group(1))
    m = re.search(r'europepmc\.org/article/PPR/(PPR\d+)', l)
    if m:
        t = get(f'https://www.ebi.ac.uk/europepmc/webservices/rest/{m.group(1)}/fullTextXML')
        return 'ppr', t + '\n' + epmc_core('EXT_ID:' + m.group(1) + ' AND SRC:PPR')
    m = re.search(r'acc\.cgi\?acc=(GSE\d+)(.*)', l)
    if m:
        if 'targ=gsm' in m.group(2):
            return 'geo_gsm', get(f'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc={m.group(1)}&targ=gsm&form=text&view=brief')
        return 'geo', get(f'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc={m.group(1)}&targ=self&form=text&view=brief') + '\n' + get(f'https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc={m.group(1)}')
    m = re.search(r'ega-archive\.org/studies/(EGAS\d+)(/samples)?', l)
    if m:
        s = m.group(1)
        t = get(f'https://metadata.ega-archive.org/studies/{s}')
        if m.group(2):
            return 'ega_samples', get(f'https://metadata.ega-archive.org/studies/{s}/samples?limit=100000')
        return 'ega', t + '\n' + get(f'https://metadata.ega-archive.org/studies/{s}/datasets') + '\n' + get(f'https://ega-archive.org/studies/{s}')
    m = re.search(r'zenodo\.org/(?:api/)?records/(\d+)', l)
    if m:
        return 'zenodo', get(f'https://zenodo.org/api/records/{m.group(1)}')
    m = re.search(r'doi\.org/10\.5281/zenodo\.(\d+)', l)
    if m:
        return 'zenodo', get(f'https://zenodo.org/api/records/{m.group(1)}')
    m = re.search(r'ena/browser/view/(PRJ[A-Z]+\d+)', l)
    if m:
        return 'ena', get(f'https://www.ebi.ac.uk/ena/browser/api/xml/{m.group(1)}') + '\n' + get(f'https://www.ebi.ac.uk/ena/portal/api/search?result=study&query=study_accession%3D%22{m.group(1)}%22&fields=study_title,study_description,center_name&format=json')
    m = re.search(r'ncbi\.nlm\.nih\.gov/bioproject/(?:PRJNA)?(\d+)', l)
    if m:
        return 'bioproject', get(f'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=bioproject&id={m.group(1)}&retmode=xml')
    m = re.search(r'ncbi\.nlm\.nih\.gov/sra\?term=(PRJNA\d+)', l)
    if m:
        return 'sra', get(f'https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=sra&term={m.group(1)}&retmax=0') 
    return 'direct', get(l)

def found(quote, text_norm, text_sq):
    q = norm(quote)
    if not q:
        return 'empty'
    if q in text_norm:
        return 'exact'
    qs = squash(quote)
    if len(qs) >= 12 and qs in text_sq:
        return 'squash'
    return 'no'
