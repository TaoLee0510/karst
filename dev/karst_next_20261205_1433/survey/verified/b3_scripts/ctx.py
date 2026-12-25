"""Print the sentences of a source that match a regex (design, sample and data-availability look-ups).
usage: ctx.py <link> <regex> [max_hits] [width] [all]
For a JATS full text only methods-like and data-availability sections are searched unless 'all' is given
('all' is for seen sets only): the rule for unseen sets forbids reading results."""
import sys
from b3lib import *
link, rx = sys.argv[1], sys.argv[2]
mx = int(sys.argv[3]) if len(sys.argv) > 3 else 8
w = int(sys.argv[4]) if len(sys.argv) > 4 else 420
ALL = len(sys.argv) > 5 and sys.argv[5] == 'all'
OK = re.compile(r'method|material|experimental|procedure|availab|data and|accession|star|study design|patients? (and|sample|cohort)|sample (collect|prep|acqui)|cell (culture|line)|sequencing|library|xenograft|organoid (culture|generation)|treatment|ethic|key resources|quantification|deposit', re.I)
BAD = re.compile(r'^(results?|discussion|introduction|abstract|summary|conclusion|background|highlights|in brief)', re.I)
k, t = source_text(link)
if len(t) < 200: print('NOFETCH', k, len(t)); sys.exit()
hits = 0
if k in ('pmc', 'ppr') and '<sec' in t:
    body = t
    # top-level state: track nesting of <sec> and the title of the top-level section
    toks = re.split(r'(<sec[ >][^>]*>|<sec>|</sec>|<title>.*?</title>|<back>|<ack>|<ref-list>|<fig[ >]|</fig>|<abstract[ >]|<abstract>|</abstract>)', body, flags=re.S)
    depth = 0; top = 'front'; cur = 'front'; want_title = False; allowed = False; infig = False; inabs = False; inback = False
    for p in toks:
        if p is None or p == '': continue
        if p.startswith('<sec'):
            depth += 1; want_title = True
            if depth == 1 and re.search(r'sec-type="(methods|materials|data-availability|supplementary-material)', p): allowed = True; top = 'methods(sec-type)'
            elif depth == 1: allowed = False; top = '?'
            continue
        if p == '</sec>':
            depth -= 1
            if depth == 0: allowed = False; top = 'between'
            continue
        if p.startswith('<fig'): infig = True; continue
        if p == '</fig>': infig = False; continue
        if p.startswith('<abstract'): inabs = True; continue
        if p == '</abstract>': inabs = False; continue
        if p == '<back>': inback = True; depth = 0; top = 'back'; allowed = True; continue
        if p == '<ref-list>': allowed = False; top = 'refs'; continue
        if p.startswith('<title>'):
            ti = norm(strip_tags(p))[:70]; cur = ti
            if want_title and depth == 1:
                top = ti
                if not (allowed and top == 'methods(sec-type)'):
                    allowed = bool(OK.search(ti)) and not BAD.search(ti)
            want_title = False; continue
        want_title = False
        if not ALL and (not allowed or infig or inabs): continue
        txt = re.sub(r'\s+', ' ', strip_tags(p))
        for m in re.finditer(rx, txt, flags=re.I):
            a = max(0, m.start() - w // 2); b = min(len(txt), m.end() + w // 2)
            print(f'[{top} > {cur}] ...{txt[a:b]}...'); hits += 1
            if hits >= mx: sys.exit()
else:
    txt = re.sub(r'\s+', ' ', strip_tags(t))
    for m in re.finditer(rx, txt, flags=re.I):
        a = max(0, m.start() - w // 2); b = min(len(txt), m.end() + w // 2)
        print(f'[{k}] ...{txt[a:b]}...'); hits += 1
        if hits >= mx: break
if not hits: print('NO HIT', k, len(t), '(methods-like sections only)' if not ALL else '')
