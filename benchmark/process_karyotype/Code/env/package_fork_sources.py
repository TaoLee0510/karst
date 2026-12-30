#!/usr/bin/env python3
"""Archive tracked and new files in the private fork working trees."""

import argparse
import hashlib
from pathlib import Path
import subprocess
import tarfile


def git(folder, *args):
    return subprocess.check_output(["git", "-C", str(folder), *args])


def archive_sources(folder, destination):
    private_origin = f"https://github.com/TaoLee0510/{folder.name}.git"
    if git(folder, "remote", "get-url", "origin").decode().strip() != private_origin:
        raise ValueError(f"Unexpected origin for {folder.name}")

    members = git(folder, "ls-files", "-z", "--cached", "--others", "--exclude-standard")
    with tarfile.open(destination, "w:gz") as output:
        for member in sorted(set(members.split(b"\0"))):
            if not member:
                continue
            relative = Path(member.decode())
            source = folder / relative
            if source.exists() or source.is_symlink():
                output.add(source, arcname=Path(folder.name) / relative, recursive=False)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("build_id")
    args = parser.parse_args()
    if not args.build_id.replace("-", "").replace("_", "").isalnum():
        parser.error("Build ID may contain only letters, numbers, underscores, and hyphens")
    forks = args.project / "env/forks"
    destination = args.project / "Data/software/fork" / args.build_id
    destination.mkdir(parents=True)
    hashes = []
    sources = ["project\tbase_commit\tworking_tree_modified"]
    for name in ("CLONES-karyotype", "ProCESS-karyotype"):
        repo = forks / name
        archive = destination / f"{name}.tar.gz"
        archive_sources(repo, archive)
        with archive.open("rb") as source:
            hashes.append(f"{hashlib.file_digest(source, 'sha256').hexdigest()}  {archive.name}")
        head = git(repo, "rev-parse", "HEAD").decode().strip()
        dirty = bool(git(repo, "status", "--short"))
        sources.append(f"{name}\t{head}\t{str(dirty).lower()}")
    (destination / "SHA256SUMS").write_text("\n".join(hashes) + "\n")
    (destination / "sources.tsv").write_text("\n".join(sources) + "\n")
    print(destination)


if __name__ == "__main__":
    main()
