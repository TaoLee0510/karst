#!/usr/bin/env python3
"""Exact, unique string replacements in files.

usage: rep.py <root> <spec.py>
The spec defines EDITS = [(relative_path, old, new), ...]. Every `old` must
occur exactly once in its file at the time it is applied; otherwise nothing is
written and the script fails.
"""
import sys, os, runpy
root, spec = sys.argv[1], sys.argv[2]
edits = runpy.run_path(spec)["EDITS"]
texts = {}
for i, (rel, old, new) in enumerate(edits):
    path = os.path.join(root, rel)
    if path not in texts:
        with open(path, encoding="utf-8") as f:
            texts[path] = f.read()
    n = texts[path].count(old)
    if n != 1:
        sys.exit(f"edit {i} in {rel}: `old` occurs {n} times (need 1):\n{old[:300]}")
    if old == new:
        sys.exit(f"edit {i} in {rel}: old == new")
    texts[path] = texts[path].replace(old, new)
for path, text in texts.items():
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
print(f"{len(edits)} edits in {len(texts)} files")
