"""Turn a downloaded JATS/PMC XML article into plain text (data only).

Usage:
  python3 -I jats_text.py text <xml> <out.txt>   # sections, paragraphs, captions
  python3 -I jats_text.py supp <xml>             # supplementary material list
  python3 -I jats_text.py grep <xml> <word> [<word> ...]  # paragraphs containing any word
"""
import re
import sys
import xml.etree.ElementTree as ET


def local(tag):
    return tag.rsplit("}", 1)[-1] if isinstance(tag, str) else ""


def text_of(el):
    return re.sub(r"\s+", " ", "".join(el.itertext())).strip()


def walk(el, out, depth=0):
    name = local(el.tag)
    if name in ("sec", "app", "ack", "ref-list", "back", "body", "abstract", "fn-group"):
        title = None
        for ch in el:
            if local(ch.tag) == "title":
                title = text_of(ch)
                break
        if title:
            out.append("\n" + "#" * min(depth + 1, 6) + " " + title)
        for ch in el:
            if local(ch.tag) == "title":
                continue
            walk(ch, out, depth + 1)
        return
    if name == "p":
        out.append(text_of(el))
        return
    if name in ("fig", "table-wrap", "supplementary-material"):
        label = ""
        for ch in el:
            if local(ch.tag) == "label":
                label = text_of(ch)
        out.append("[" + name + " " + label + "] " + text_of(el)[:4000])
        return
    if name == "ref":
        return
    for ch in el:
        walk(ch, out, depth)


def load(path):
    with open(path, "rb") as fh:
        data = fh.read()
    # drop the DOCTYPE so no external DTD is consulted
    data = re.sub(rb"<!DOCTYPE[^>]*>", b"", data, count=1)
    return ET.fromstring(data)


def main():
    mode, path = sys.argv[1], sys.argv[2]
    root = load(path)
    if mode == "text":
        out = []
        for el in root.iter():
            if local(el.tag) == "article-title":
                out.append("TITLE: " + text_of(el))
                break
        walk(root, out)
        with open(sys.argv[3], "w", encoding="utf-8") as fh:
            fh.write("\n".join(out))
        print("wrote", sys.argv[3], len(out), "blocks")
    elif mode == "supp":
        for el in root.iter():
            if local(el.tag) == "supplementary-material":
                hrefs = [v for ch in el.iter() for k, v in ch.attrib.items() if k.endswith("href")]
                print("SUPP", el.attrib.get("id"), hrefs, "|", text_of(el)[:400])
    elif mode == "grep":
        words = [w.lower() for w in sys.argv[3:]]
        for el in root.iter():
            if local(el.tag) in ("p", "caption", "title"):
                t = text_of(el)
                if any(w in t.lower() for w in words):
                    print("-", t[:2500])
                    print()


if __name__ == "__main__":
    main()
