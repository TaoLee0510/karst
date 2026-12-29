#!/usr/bin/env python3
# Expected values of the hand example in design/D_UA_STAGE2A2_r4.md, part 10 (line UA, stage 2A-2).
# Written by the main session from the spec alone. It uses no code of the stage: only the Python standard library.
#   python3 -I R/tests/ua_2a2_hand_example.py OUT.tsv
# Columns: branch, arm, quantity, item, value. Distances are exact optimal transport costs; the package 'transport' rounds masses, so compare them within 1e-6, all other values within 1e-12.
import sys
from math import sqrt

F, BIRTH, STEPS, DT, FLOOR = 0.80, 1.0, 110, 0.1, 0.009
#        copies   last first  mean  v     shell sd_model          draw  cal   rate   dist  true
NODES = {
    "A": ((2, 2), 50, 40, 1.00, 0.82, 0, 0.03,             0.03, 0.06,  0.00, 0, 0.20),
    "B": ((3, 2), 30, 10, 1.20, 0.80, 1, sqrt(0.01449375), 0.12, 0.30,  0.10, 1, 0.60),
    "C": ((2, 1), 20, 30, 0.70, 0.78, 1, 0.25,             0.25, 0.40, -0.15, 1, 0.05),
    "D": ((3, 3),  0,  0, 1.40, 0.80, 1, 0.05,             0.05, 0.20,  0.25, 2, 0.05),
    "E": ((4, 2), 25, 20, 0.90, 0.76, 2, 0.15,             0.15, 0.35,  0.05, 0, 0.10),
}
NODE_G = (0.60, 0.80, 1, sqrt(0.00309375))     # shrinkage only: mean, v, shell, sd_model; no training cell
BRANCH = {"1": "ABCD", "2": "ABCDE"}
SETTINGS = {"X-z": (2, True, False), "X-z.c1": (1, True, False), "X-z.c4": (4, True, False), "X-z.sm": (2, False, False), "X-z.tier": (2, True, True)}

rows = []
def put(branch, arm, quantity, item, value):
    rows.append((branch, arm, quantity, item, repr(float(value))))

def shrink(f, v, shell, sd, cells, m, c, with_floor, tier):
    d = f - m
    s2 = sd ** 2 + ((FLOOR * BIRTH * (1 + shell) / v) ** 2 if with_floor else 0.0)
    if tier and not cells:
        c = 4
    w = 0.0 if d == 0 else max(0.0, 1 - c * s2 / d ** 2)
    wd = w * d
    if tier and not cells:
        wd = max(wd, -max(2 * sqrt(s2), 0.05))
    return d, sqrt(s2), w, m + wd

def grow(start, values):
    x = dict(start)
    for _ in range(STEPS):
        x = {k: x[k] + min(DT * max(values[k], 0.0), 1.0) * x[k] for k in x}
    t = sum(x.values())
    return {k: x[k] / t for k in x}

def w1(p, q):
    # exact transport by successive shortest paths (Bellman-Ford) on the positive and negative parts of p - q
    ks = sorted(set(p) | set(q))
    diff = {k: p.get(k, 0.0) - q.get(k, 0.0) for k in ks}
    src = {k: diff[k] for k in ks if diff[k] > 1e-15}
    snk = {k: -diff[k] for k in ks if diff[k] < -1e-15}
    cost = lambda a, b: sqrt(sum((i - j) ** 2 for i, j in zip(NODES[a][0], NODES[b][0])))
    flow = {(a, b): 0.0 for a in src for b in snk}
    total = 0.0
    while sum(src.values()) > 1e-13 and snk:
        dist = {("s", a): 0.0 for a in src if src[a] > 1e-15}
        prev = {}
        for _ in range(2 * (len(src) + len(snk)) + 2):
            for a in src:
                for b in snk:
                    if ("s", a) in dist and dist[("s", a)] + cost(a, b) < dist.get(("t", b), 1e99) - 1e-13:
                        dist[("t", b)] = dist[("s", a)] + cost(a, b); prev[("t", b)] = ("s", a)
                    if flow[(a, b)] > 1e-15 and ("t", b) in dist and dist[("t", b)] - cost(a, b) < dist.get(("s", a), 1e99) - 1e-13:
                        dist[("s", a)] = dist[("t", b)] - cost(a, b); prev[("s", a)] = ("t", b)
        ends = [b for b in snk if snk[b] > 1e-15 and ("t", b) in dist]
        if not ends:
            break
        end = min(ends, key=lambda b: dist[("t", b)])
        path, node = [], ("t", end)
        while node in prev:
            path.append((prev[node], node)); node = prev[node]
        amount = min([src[node[1]], snk[end]] + [flow[(b[1], a[1])] for a, b in path if a[0] == "t"])
        for a, b in path:
            if a[0] == "s": flow[(a[1], b[1])] += amount
            else: flow[(b[1], a[1])] -= amount
        src[node[1]] -= amount; snk[end] -= amount
        total += amount * dist[("t", end)]
    return total

cells_all = sum(NODES[k][1] for k in NODES)
x_all = {k: NODES[k][1] / cells_all for k in NODES}
truth = {k: NODES[k][11] for k in NODES}

for br, keys in BRANCH.items():
    cells = {k: NODES[k][1] for k in keys}
    first = {k: NODES[k][2] for k in keys}
    f = {k: NODES[k][3] for k in keys}
    n = sum(cells.values())
    m = sum(cells[k] * f[k] for k in keys) / n
    x0 = {k: cells[k] / n for k in keys}
    put(br, "-", "m", "-", m)
    values, weight = {"X": f}, {}
    for arm, (c, fl, tier) in SETTINGS.items():
        values[arm], weight[arm] = {}, {}
        for k in keys:
            d, s, w, val = shrink(f[k], NODES[k][4], NODES[k][5], NODES[k][6], cells[k] + first[k], m, c, fl, tier)
            values[arm][k], weight[arm][k] = val, w
            put(br, arm, "delta", k, d); put(br, arm, "s", k, s); put(br, arm, "w", k, w); put(br, arm, "value", k, val)
        if br == "1":
            d, s, w, val = shrink(NODE_G[0], NODE_G[1], NODE_G[2], NODE_G[3], 0, m, c, fl, tier)
            put(br, arm, "delta", "G", d); put(br, arm, "s", "G", s); put(br, arm, "w", "G", w); put(br, arm, "value", "G", val)
    share = {arm: grow(x0, values[arm]) for arm in ["X"] + list(SETTINGS)}
    for arm, col, z in (("X-p", 7, False), ("X-zp", 7, True), ("X-p.cal", 8, False)):
        one = []
        for sign in (1, -1):
            if z: val = {k: values["X-z"][k] + sqrt(weight["X-z"][k]) * sign * NODES[k][col] for k in keys}
            else: val = {k: f[k] + sign * NODES[k][col] for k in keys}
            one.append(grow(x0, val))
        share[arm] = {k: (one[0][k] + one[1][k]) / 2 for k in keys}
    for arm, q in share.items():
        for k in keys: put(br, arm, "share_day11", k, q[k])
        put(br, arm, "D_all", "-", w1(x_all, q)); put(br, arm, "D_own", "-", w1(x0, q)); put(br, arm, "W1_to_truth", "-", w1(q, truth))
    put(br, "-", "D_true", "-", w1(x_all, truth)); put(br, "-", "D_true_own", "-", w1(x0, truth)); put(br, "-", "D_still", "-", w1(x_all, x0))
    # F-a: nodes of the branch's map, reference = distance 0 with at least 5 cells over both time points, 5-node minimum set to 1
    ref = {k: (cells[k] + first[k] if NODES[k][10] == 0 and cells[k] + first[k] >= 5 else 0) for k in keys}
    tot = sum(ref.values())
    centre = lambda r: {k: r[k] - sum(ref[j] * r[j] for j in keys) / tot for k in keys}
    t = centre({k: NODES[k][9] for k in keys})
    err = {}
    for arm in ["X"] + list(SETTINGS):
        p = centre({k: NODES[k][4] * values[arm][k] - F for k in keys})
        for dist in (0, 1, 2):
            use = [k for k in keys if NODES[k][10] == dist]
            err[(arm, dist)] = sqrt(sum((p[k] - t[k]) ** 2 for k in use) / len(use))
            put(br, arm, "rmse", dist, err[(arm, dist)])
            if arm != "X" and err[("X", dist)] > 0: put(br, arm, "ratio", dist, err[(arm, dist)] / err[("X", dist)])

out = "branch\tarm\tquantity\titem\tvalue\n" + "".join("\t".join(map(str, r)) + "\n" for r in rows)
if len(sys.argv) == 2:
    with open(sys.argv[1], "x", encoding="ascii") as h: h.write(out)
    print(len(rows), "values written")
else:
    sys.stdout.write(out)
