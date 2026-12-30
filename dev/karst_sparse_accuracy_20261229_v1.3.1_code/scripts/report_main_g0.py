#!/usr/bin/env python3
"""report_main_g0.py TABLES_DIR REPORT.md -- fills the tables between the marks <!-- main:NAME --> and <!-- /main --> of the G0 report from the exported tables. Computes nothing."""
import csv, re, sys
d, out = sys.argv[1:3]
read = lambda n: list(csv.DictReader(open(f"{d}/{n}.tsv"), delimiter="\t"))
land, gain = read("more_landscape"), read("baseline_gain")
GROUP = [("A", "Own landscapes with a driver event"), ("B", "Coupled landscapes, no event"), ("C1", "One smooth random field"), ("C2", "Patchy mixture of three fields"), ("TRJ patchy", "Trajectory set, patchy"), ("TRJ structured", "Trajectory set, structured")]
RATE = [("r1", "5e-5"), ("lit1", "1.1e-4"), ("lit2", "4.9e-4"), ("lit3", "2.2e-3"), ("lit1 to lit3", "all above 5e-5")]
def cell(rows, **k):
    r = [x for x in rows if all(x[a] == b for a, b in k.items())]
    if len(r) > 1: r = r[:1] if len({x["estimate"] for x in r}) == 1 else sys.exit(f"two values for {k}")
    if not r or r[0]["estimate"] in ("", "NA"): return "–"
    r = r[0]; f = lambda v: re.sub(r"^-(0\.0+)$", r"\1", f"{float(v):.2f}")
    return f(r["estimate"]) + (f" [{f(r['ci_low'])}, {f(r['ci_high'])}]" if r["ci_low"] not in ("", "NA") else "") + f" ({r['n_family']})"
def table(head, body):
    return "\n".join(["| " + " | ".join(head) + " |", "|" + "---|" * len(head)] + ["| " + " | ".join(r) + " |" for r in body])
def grid(f):
    for g, name in GROUP:
        for q, rate in RATE:
            if g == "B" and q == "lit1 to lit3": continue
            r = f(g, q)
            if any(x != "–" for x in r): yield [name, rate] + r
arm = lambda q: "D" if q == "r1" else "O"
A = lambda g, q, b, m, p="all steps": cell(land, group=g, rate_id=q, beta_input=b, view="U0 native", part=p, measure=m)
IN, OUT = "inside the fitted domain", "outside the fitted domain"
def G(g, q, b, m, against="NC"): return cell(gain, group=g, rate_id=q, beta_input=b, method=m, against=against, horizon="mean of 11, 26, 70")
blocks = {
 "steps": table(["Landscapes", "True rate", "Error inside the fitted domain, default rate", "same, true rate", "Error outside, default rate", "same, true rate", "Balanced accuracy, all steps, default rate", "same, true rate", "Large steps with the wrong direction, default rate", "same, true rate"],
   grid(lambda g, q: [A(g, q, b, m, p) for m, p in (("ratio", IN), ("ratio", OUT), ("BA", "all steps"), ("wrong large", "all steps")) for b in (("D", "O") if q != "r1" else ("D", "D"))])),
 "forecast": table(["Landscapes", "True rate", "KARST, package forecast", "KARST, repaired map", "Equal rates on the repaired map", "alfak-dev", "alfak-main", "True landscape (true rate)"],
   grid(lambda g, q: [G(g, q, "D", m) for m in ("K0", "R2", "Nmatch", "AD", "AM")] + [G(g, q, arm(q), "T")])) }
s = open(out).read()
for n, t in blocks.items():
    s, k = re.subn(rf"(<!-- main:{n} -->\n).*?(<!-- /main -->)", lambda m: m.group(1) + t + "\n" + m.group(2), s, flags=re.S)
    if k != 1: sys.exit(f"mark {n} found {k} times")
open(out, "w").write(s)
