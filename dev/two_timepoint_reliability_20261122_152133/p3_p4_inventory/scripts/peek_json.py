"""Print selected fields of downloaded metadata JSON files (data only).

Usage: python3 -I peek_json.py <kind> <path> [<path> ...]
kind: epmc | zenodo | ghtree | ghrepo
"""
import json
import sys


def epmc(d):
    for r in d.get("resultList", {}).get("result", []):
        keys = ["id", "source", "pmid", "pmcid", "doi", "title", "journalTitle", "pubYear",
                "isOpenAccess", "inEPMC", "inPMC", "hasSuppl", "hasData", "license"]
        print({k: r.get(k) for k in keys})
        ft = r.get("fullTextUrlList", {}).get("fullTextUrl", [])
        for u in ft:
            print("   fulltext:", u.get("availability"), u.get("documentStyle"), u.get("url"))
        dl = r.get("dataLinksTagsList")
        if dl:
            print("   datalinks:", dl)


def zenodo(d):
    md = d.get("metadata", {})
    print("title:", md.get("title"))
    print("doi:", d.get("doi"), "conceptdoi:", d.get("conceptdoi"), "version:", md.get("version"))
    print("created:", d.get("created"), "updated:", d.get("updated"), "access:", md.get("access_right"))
    print("license:", md.get("license"))
    print("related:", md.get("related_identifiers"))
    print("description:", (md.get("description") or "")[:3000])
    for f in d.get("files", []):
        print("file:", f.get("key"), f.get("size"), f.get("checksum"), f.get("links", {}).get("self"))


def ghtree(d):
    print("truncated:", d.get("truncated"))
    for t in d.get("tree", []):
        print(t.get("type"), t.get("size"), t.get("path"))


def ghrepo(d):
    for k in ["full_name", "description", "default_branch", "pushed_at", "updated_at", "created_at",
              "license", "size", "html_url"]:
        print(k, ":", d.get(k))


def main():
    kind = sys.argv[1]
    fn = {"epmc": epmc, "zenodo": zenodo, "ghtree": ghtree, "ghrepo": ghrepo}[kind]
    for p in sys.argv[2:]:
        print("==", p)
        with open(p, encoding="utf-8") as fh:
            fn(json.load(fh))


if __name__ == "__main__":
    main()
