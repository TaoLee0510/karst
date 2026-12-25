"""design_text(xml): the methods-like and data-availability parts of a JATS full text, as (top title, sub title, text).
Results, discussion, abstract and figure legends are left out (rule for unseen sets)."""
from b3lib import *
OK = re.compile(r'method|material|experimental|procedure|availab|data and|accession|star|study design|patients? (and|sample|cohort)|sample (collect|prep|acqui)|cell (culture|line)|sequencing|library|xenograft|organoid (culture|generation)|ethic|key resources|quantification|deposit|resource', re.I)
BAD = re.compile(r'^(results?|discussion|introduction|abstract|summary|conclusion|background|highlights|in brief)', re.I)
def design_text(t, everything=False):
    out = []
    toks = re.split(r'(<sec[ >][^>]*>|<sec>|</sec>|<title>.*?</title>|<back>|<ref-list[ >]|<ref-list>|<fig[ >]|</fig>|<abstract[ >]|<abstract>|</abstract>|<notes[ >][^>]*>|</notes>)', t, flags=re.S)
    depth = 0; top = 'front'; cur = 'front'; want = False; allowed = False; infig = False; inabs = False; innotes = False
    for p in toks:
        if not p: continue
        if p.startswith('<sec'):
            depth += 1; want = True
            if depth == 1:
                allowed = bool(re.search(r'sec-type="(methods|materials|data-availability|supplementary-material)', p)); top = 'methods(sec-type)' if allowed else '?'
            continue
        if p == '</sec>':
            depth -= 1
            if depth <= 0: depth = 0; allowed = False; top = 'between'
            continue
        if p.startswith('<notes'): innotes = True; continue
        if p == '</notes>': innotes = False; continue
        if p.startswith('<fig'): infig = True; continue
        if p == '</fig>': infig = False; continue
        if p.startswith('<abstract'): inabs = True; continue
        if p == '</abstract>': inabs = False; continue
        if p == '<back>': depth = 0; top = 'back'; allowed = True; continue
        if p.startswith('<ref-list'): allowed = False; top = 'refs'; continue
        if p.startswith('<title>'):
            ti = norm(strip_tags(p))[:70]; cur = ti
            if want and depth == 1:
                if top != 'methods(sec-type)': allowed = bool(OK.search(ti)) and not BAD.search(ti)
                top = ti
            want = False; continue
        want = False
        if not everything and (infig or inabs or not (allowed or innotes)): continue
        txt = re.sub(r'\s+', ' ', strip_tags(p)).strip()
        if txt: out.append((top, cur, txt))
    return out
def sentences(txt):
    return re.split(r'(?<=[.;])\s+(?=[A-Z(\[])', txt)
