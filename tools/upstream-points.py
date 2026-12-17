#!/usr/bin/env python3
# Copyright (c) aZBSD.com, https://azbsd.com; aZsupport.com, https://azsupport.com (BSD-2-Clause)
"""upstream-points.py - move the points of freebsd/upstream.conf to what the reviewed issues name.

An issue of tools/upstream-check.py about a row with a point (the trees of the distributions, dist-git,
Arch, Debian, Ubuntu, Sury, Slackware, SUSE, CVE) names the point to set after its review: the last
record it lists (a commit, the advisories and the version, the time of a record, an entry), in its
mark "<!-- upstream-point: <row> <its point> <the point to set> -->". After the review of such issues
(what our port lacks taken into its patches), this writes those points into the rows, so that the next
check lists only what came after them and closes the issues. A row whose point is no longer the one of
its issue (moved by another review, or a newer check) is left, and said.

Usage: python3 tools/upstream-points.py [--repo OWNER/NAME] [--conf FILE] <issue number> ...
  --repo  the repository of the issues (default: azsupport/php-src)
  --conf  the file to change (default: freebsd/upstream.conf of this checkout)
Prints what it did (moved, already, LEFT, NO ROW, NO POINT); the file is written in place: commit it.
"""

import argparse
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POINT = re.compile(r"<!-- upstream-point: (.+?) -->")


def issue(repo, n):
    p = subprocess.run(["gh", "api", "repos/%s/issues/%s" % (repo, n)], capture_output=True, text=True)
    if p.returncode:
        sys.exit("issue %s: %s" % (n, p.stderr.strip()[-300:]))
    return json.loads(p.stdout)


def main():
    ap = argparse.ArgumentParser(description="Move the points of upstream.conf to those of reviewed issues.")
    ap.add_argument("--repo", default="azsupport/php-src")
    ap.add_argument("--conf", default=os.path.join(ROOT, "freebsd", "upstream.conf"))
    ap.add_argument("issues", nargs="+")
    a = ap.parse_args()
    lines = open(a.conf, encoding="utf-8").read().split("\n")
    changed = 0
    for n in a.issues:
        m = POINT.search(issue(a.repo, n.lstrip("#")).get("body") or "")
        if not m:
            print("NO POINT: #%s (an issue of before 17.12.2026, or of a row without a point: set it by hand)" % n)
            continue
        w = m.group(1).split()
        row, old, new = w[:-2], w[-2], w[-1]
        for i, ln in enumerate(lines):
            toks = ln.split("#", 1)[0].split()
            if toks[:len(row)] != row or len(toks) <= len(row):
                continue
            cur = toks[len(row)]
            if cur == new:
                print("already: #%s %s %s" % (n, " ".join(row), new))
            elif cur == old:
                at = re.match(r"^(\s*%s\s+)%s(?=\s|$)" % (r"\s+".join(map(re.escape, row)), re.escape(old)), ln)
                lines[i] = at.group(1) + new + ln[at.end():]
                changed += 1
                print("moved: #%s %s %s -> %s" % (n, " ".join(row), old, new))
            else:
                print("LEFT: #%s %s is at %s, the issue was of %s (moved by another review? read the issue again "
                      "after the next check)" % (n, " ".join(row), cur, old))
            break
        else:
            print("NO ROW: #%s %s" % (n, " ".join(row)))
    if changed:
        open(a.conf, "w", encoding="utf-8").write("\n".join(lines))
    print("%d row%s moved in %s" % (changed, "" if changed == 1 else "s", a.conf))


if __name__ == "__main__":
    main()
