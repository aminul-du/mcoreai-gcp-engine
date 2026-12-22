#!/usr/bin/env python3
"""Emit a SHA-256 inventory of the exact blobs in a Git commit."""

import argparse
import hashlib
import json
import os
import subprocess


def git(*args):
    return subprocess.check_output(["git", *args])


def inventory(revision):
    commit = git("rev-parse", "--verify", "--end-of-options", revision + "^{commit}")
    commit = commit.decode("ascii").strip()
    entries = git("ls-tree", "-rz", "--full-tree", commit)
    files = []
    gitlinks = []
    for entry in entries.split(b"\0")[:-1]:
        metadata, path = entry.split(b"\t", 1)
        mode, kind, object_id = metadata.decode("ascii").split()
        record = {"path": os.fsdecode(path), "mode": mode, "git_object": object_id}
        if kind == "commit":
            gitlinks.append(record)
            continue
        content = git("cat-file", "blob", object_id)
        record["sha256"] = hashlib.sha256(content).hexdigest()
        files.append(record)
    return {"commit": commit, "algorithm": "sha256", "files": files, "gitlinks": gitlinks}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("revision", nargs="?", default="HEAD")
    parser.add_argument("--check", type=argparse.FileType(encoding="utf-8"))
    args = parser.parse_args()
    actual = inventory(args.revision)
    if args.check:
        with args.check as manifest:
            expected = json.load(manifest)
        if actual != expected:
            parser.exit(1, "Integrity manifest differs from the selected Git commit.\n")
        return
    print(json.dumps(actual, indent=2, ensure_ascii=True))


if __name__ == "__main__":
    main()
