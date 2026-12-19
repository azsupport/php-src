#!/usr/bin/env python3
"""upstream-check.py - what the upstreams of this fork published since we looked.

Releases. For every PECL extension of azsupport/ports (the Makefile.pecl of its main port
for each version of PHP, <category>/phpXY-<name>; --ports: until 07.12.2026 the fork bundled
them into ext/ by freebsd/pecl.conf): the release tags of its repository and its PECL releases; for curl (freebsd/curl.conf) the tags of
github.com/curl/curl; for the libraries of the bundled curl
(freebsd/curl-deps.conf) the tags of their repositories; for PCRE2
(freebsd/pcre.conf) the tags of github.com/PCRE2Project/pcre2 (PCRE 8.45 of 5.6
is the last PCRE1 release). A
stable release newer than ours
is reported for the targets whose PHP version it supports (package.xml of the
tag, else the PECL dependencies). A "pin" line in freebsd/upstream.conf keeps
an extension to one series. Pre-releases count only where our version
is one (gmagick, memcache 3.0.8).

FreeBSD ports. For every "port" line in freebsd/upstream.conf and for
lang/<port> of freebsd/targets.conf (at its portrev): the freebsd-ports commits
after the reviewed revision that change files/ (the patches) or the Makefile
beyond its version lines, or that move the port away. For curl and the libraries
of freebsd/curl-deps.conf also the distinfo of their port: a release file there
that differs from the bundled one (the port took a new release, the public
suffix list a new date) - not while the bundle is ahead of the port (a release
taken before its port for a security fix). A "port" line with the 5th column
"version" names a port of azsupport/ports that is a copy of the official one at its
version (www/apache24, devel/git): the official port at a newer version than ours
opens an issue too (the commits of a new release change only the version lines and
distinfo, which the check of the patches passes over).

Releases of upstreams that no port or bundle follows for us (aZ, 20.11.2026: a new
line of Manticore Search, which has no FreeBSD port, came out unnoticed): the
"release" lines of freebsd/upstream.conf, the tags of a git repository, the names
of a download listing, the tags of an image of Docker Hub or the text of a page (text:<url>); an issue for a newer
final release of the line of ours, and,
for the newest row of an upstream, one for a newer line.

Commits of upstreams: the "github" lines, the commits of a branch after the one reviewed (the fixes
of a port of ours ahead of its FreeBSD port); a commit a tag of the upstream points to is marked with
the tag, and the title of the issue names those tags (aZ, 08.12.2026: the releases v2.4.0 to v2.4.2
of curl-impersonate were only "12 commits after 4fd3c5b995a8"). A tag here is no release check: an
upstream whose releases we take has a "release" line.

The rule (04.11.2026): a new release is taken when its FreeBSD port has it;
before the port only when it fixes a vulnerability that touches us, or a bug we
have. So a release issue says what the release notes name (CVE and GHSA ids, on
GitHub) and what the commit messages since the tag of the version built name (any
git repository), and it stays open as a note until the port has the version.

The libraries of /usr/local/azbsd built from ports (static in /usr/local/azbsd/static,
shared in /usr/local/azbsd/lib), and the packages built against them (FFmpeg,
ImageMagick): the ports of azsupport/ports build them (since 08.11.2026), each from
a conf file of its own there (PORTS_CONF: azbsd/azbsd/files/deps.conf,
multimedia/ffmpeg/files/ffmpeg.conf, graphics/imagemagick7/files/imagemagick.conf),
which this check reads from a checkout of azsupport/ports (--ports, default
ports/ of this checkout: the workflow checks it out there):
their upstream releases ("upstream" lines: tags or a directory listing) newer than
the version built (taken before the port only for a security fix: "take" lines);
the commits to their ports after the ports commit of the conf file; and a port
that has caught up with a take line, which can go then.

Other distributions (aZ, 11.11.2026: the FreeBSD tree lacked fixes that they
carry), each row of freebsd/upstream.conf with its point, the last record reviewed (a
commit, the advisories and a version, an entry, the time of a record; a day until
17.12.2026, read as the last record before it: point_of):
"gentoo", "openbsd", "nixos", "macports", "homebrew", "alpine", "void" and
"pkgsrc" lines (TREES), and "tree" lines that name any repository and branch on
GitHub (OpenEmbedded, Buildroot, Wolfi, Photon OS, OpenWrt): the commits that landed
on the branch after that commit and change a directory or a file (their patches),
read with git, not with the API of GitHub (check_trees: one fetch of a few weeks of
commits per branch, then the trees of the commits compared; a merge lands the
commits of its pull request, whatever their dates); "slackware" lines, the entries
of the ChangeLog.txt of slackware64-current and slackware64-15.0 that name a
package (from a mirror whose CHECKSUMS.md5 the key of Slackware signed); "remi"
lines, the commits of a branch of Remi Collet's git server after a commit (the
sources of his RPMs); "arch" lines, the commits of the packaging repository of an
Arch Linux package (gitlab.archlinux.org), the AUR by "github" lines (its GitHub
mirror, a branch per package); "pull" lines, a pull request of an upstream on GitHub
whose commits a port of ours carries as patches (the open pull requests of nginx in
www/nginx): its head another commit than the one taken, or the pull request
merged or closed; "suse" lines, the entries of the .changes of a
package of the Open Build Service (openSUSE, and the maintenance projects of SUSE
Linux Enterprise that backport to old versions); "debian" lines, the advisories of
Debian (DSA, DLA) and of Freexian's Extended LTS (ELA) for a source package and,
with "uploads", its uploads to unstable; "sury" and "ubuntu" lines, the uploads
of a package to the PPA of Ondrej Sury or to Ubuntu, with their changelog (the
fixes of the PHP branches out of upstream support); for a "cve" line the CVEs that
name a library without an upstream (t1lib), published after its date: those of the
CVE List of the CVE Program (CVEProject/cvelistV5 on GitHub), with NVD for what the
CVE List does not give.
The RPM distributions (aZ, 12.11.2026): "fedora", "centos-stream" and
"almalinux" lines, the commits of the dist-git repository of a package (Fedora
with EPEL; CentOS Stream: the sources of RHEL 9 and 10; AlmaLinux: those of RHEL
8 to 10 with the module streams and Alma's own backports) that the heads of the point
of the line do not reach, on every branch or on those its fifth column (a regular
expression) names: the backports these distributions carry, often to old versions. The
line "fedora <package> <point> <ours> [<branches>]"; a clone of the repository without
its file contents, the commits after the point with their branches.
UPSTREAM_EXTRA_ROWS (lines of upstream.conf, separated by newlines or ";") is
read after freebsd/upstream.conf: a test of rows, with --dry-run; --only runs some
of the checks (a closed source leaves the issues of the others alone).

What a PHP waits for (aZ, 07.12.2026: PHP 8.6 is published without the ionCube Loader,
swoole and OpenSwoole, and each comes when upstream has a release for 8.6). "support" rows, an extension of
the PECL ports and a PHP that has no port of it: an issue when the newest final
release of the extension, of any line, is for that PHP: its package.xml or composer.json
gives a range with an upper bound that reaches it, or, with no upper bound, the CI of
its repository at the tag tests that PHP (.github/workflows). "archive" rows, an archive
whose name stays while its content changes with each release (the loaders of ionCube for
FreeBSD): an issue when one of its members matches the pattern of the row. "files" rows, the
files of a directory that carry no version (the dictionaries of the lemmatizers of Manticore
Search): an issue when its index has a file dated after the date of the row or one of a new
name, or a file of the distinfo of the port has another size or SHA-256 there.

Default versions. The "default" rows of freebsd/upstream.conf: PYTHON_DEFAULT and
PERL5_DEFAULT of Mk/bsd.default-versions.mk of freebsd-ports main against the
recorded values (aZ, 11.11.2026: our python312 and perl5 of azsupport/ports under
FreeBSD's names, so that the py312-* and p5-* packages of the FreeBSD repository
work with them): a switch of the ports tree opens an issue, as the packages built
after it take the new version, which no port of ours is.

PHP branches. For the targets that follow the php-src release tags: the end of
security support of the branch (php.net/releases/branches.php), from 60 days
before it on: the branch stays on the last release, and the fixes after it come
as the patches of its numbered series (freebsd/patches/<target>/backport-NNN-*.patch),
each with its origin, with whether Remi Collet's php-src-security has a
PHP-X.Y-security-backports branch, one of their sources (a row of
freebsd/remi.conf, which ends the notice). For the rows of freebsd/remi.conf
(5.6, 7.4 and 8.1 since 16.12.2026): the commits of Remi's branch after the one
the series was reviewed up to, to review into patches; his branch is a source of
patches, not the base of ours.

Every finding is one issue with the labels "upstream" and "release", "ports" or "eol",
marked in its body, so the next runs update that issue instead of opening
another one. An open issue whose finding is gone (the PECL port has the version,
the reviewed revision moved on) is closed; a closed one stays closed, so
closing an issue is how to say "not wanted". Nothing is applied.

The sources of the release, github, port and cve rows are polled 13 at a time (aZ, 19.12.2026: one at a time
they took long; POLL_WORKERS, --workers); each check then goes through its rows in their order, so what it
prints and finds is as when they were read one by one, and a source that fails fails alone.

Usage: python3 tools/upstream-check.py [--dry-run] [--repo OWNER/NAME]
                                       [--workdir DIR] [--days N] [--ports DIR]
                                       [--only CHECK,...] [--workers N]
  --dry-run   print the findings, do not read or change issues
  --only      only these checks (releases, bundles, ports, eol, trees, github, pulls,
              git, upstreams, defaults, debian, launchpad, cves, distgit, slackware,
              remi, arch, suse, support, archives, files); the issues of the others
              stay as they are
  --repo      repository of the issues (default: $GITHUB_REPOSITORY)
  --workdir   where the git clones go (default: a temporary directory)
  --days      freebsd-ports history to fetch (default 180); a reviewed revision
              older than that is reported, with all commits of these days
  --ports     a checkout of azsupport/ports, for the conf files of the bundles
              (default: ports/ of this checkout); without them azbsd, FFmpeg and
              ImageMagick are not checked, and their issues stay as they are
  --workers   sources polled at a time (default 13; 1: one by one)
"""

import argparse
import atexit
import concurrent.futures
import datetime
import email.utils
import glob
import hashlib
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PORTS_URL = "https://github.com/freebsd/freebsd-ports"
PECL_REST = "https://pecl.php.net/rest/r"
PHP_BRANCHES = "https://www.php.net/releases/branches.php"
REMI_SECURITY = "https://github.com/remicollet/php-src-security"
EOL_NOTICE_DAYS = 60
MARK = "<!-- upstream-check: %s -->"
# the row of a finding of a point, its point in upstream.conf and the point to set after the review: what
# tools/upstream-points.py <issues> writes into the row
POINT_MARK = "<!-- upstream-point: %s %s %s -->"
# the last line of the body of an issue: the copyright of aZsupport.com. GitHub draws an issue
# with a break on the page for each line break of the text: each paragraph is one line
FOOTER = "© [aZBSD.com](https://azbsd.com), [aZsupport.com](https://azsupport.com)"
# The stages before a release; "pre" with the date of a snapshot of the master of an upstream
# before its release (libgd 2.4.0pre20261007, as OpenBSD names it), before an alpha
STAGE = {"pre": -1, "alpha": 0, "a": 0, "beta": 1, "b": 1, "rc": 2}
# Makefile lines of a port that only follow a new release (or a new PHP flavor).
VERSION_LINE = re.compile(
    r"^[-+]\s*(#.*)?$|^[-+]\s*(PORTVERSION|DISTVERSION|DISTVERSIONPREFIX|"
    r"DISTVERSIONSUFFIX|PORTREVISION|PORTEPOCH|MAINTAINER|WWW|COMMENT|"
    r"GH_TAGNAME|IGNORE_WITH_PHP)\s*[?:+]?=")
BODY_LIMIT = 60000


def log(msg):
    out = getattr(_POLL, "out", None)
    if out is not None:
        out.append(msg)  # a worker of prefetch(): printed by prefetched(), in the order of the rows
        return
    print(msg, file=sys.stderr)


def warn(msg):
    # An annotation on the run page when this runs in GitHub Actions.
    log(("::warning::" if os.environ.get("GITHUB_ACTIONS") else "warning: ") + msg)


def run(cmd, cwd=None, data=None, check=True):
    p = subprocess.run(cmd, cwd=cwd, input=data, capture_output=True, text=True)
    if check and p.returncode:
        raise RuntimeError("%s: %s" % (" ".join(cmd[:4]), p.stderr.strip()[-400:]))
    return p.stdout


def ok(cmd, cwd=None):
    return subprocess.run(cmd, cwd=cwd, capture_output=True).returncode == 0


# The sources of the rows of upstream.conf (release, github, port and cve rows; aZ, 19.12.2026 17:43: «надо
# сделать чтобы скрипт работал в 13 потоках одновременно, а то долго он будет все иначе опрашивать») are polled
# POLL_WORKERS at a time (--workers): prefetch() reads them all at once before the loop of a check, the loop
# takes each result or error in the order of the rows (prefetched()), so the findings, the warnings and the
# log come out as when they were read one by one, and a source that fails or does not answer fails alone,
# with its own timeouts. What a worker logs or warns is kept and printed by prefetched(), in the order of the
# rows. The trees of the other distributions (a worker a repository: its branches share its clones) and the
# packages of SUSE are read the same way since 19.12.2026 (the lead, 19:10), the API of the Open Build Service
# HOST_LIMIT requests at a time.
POLL_WORKERS = 13
_PREFETCHED = {}
_POLL = threading.local()


def prefetch(fn, calls, keep=True, count=False):
    """fn(*args) for each args of calls (unique, in order), POLL_WORKERS at a time; with keep, each result or
    exception is kept for prefetched(fn, *args), the first one, with what the call logged; without, what the calls
    fetch stays where fn keeps it (the objects of a clone, a cache of the module) and the results are dropped.
    count: the requests of http_bytes() count towards a host being down for the run (HOST_FAILS), as the rows do;
    else the row that reads a source again counts it."""
    calls = list(dict.fromkeys(calls))

    def one(args):
        _POLL.ahead, _POLL.out = not count, []
        try:
            return True, fn(*args), _POLL.out
        except Exception as e:  # noqa: BLE001 - raised again where the check reads it
            return False, e, _POLL.out
        finally:
            _POLL.ahead, _POLL.out = False, None

    if not calls:
        return
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, min(POLL_WORKERS, len(calls)))) as pool:
        for args, res in zip(calls, pool.map(one, calls)):
            if keep:
                _PREFETCHED[(fn.__name__, args)] = res


def prefetched(fn, *args):
    """The result of fn(*args) that prefetch() kept (its exception raised again), once, after what it logged;
    fn(*args) when there is none (not prefetched, or asked again: as the loop of the check asked before the
    pool)."""
    res = _PREFETCHED.pop((fn.__name__, args), None)
    if res is None:
        return fn(*args)
    done, value, out = res
    for msg in out:
        log(msg)
    if not done:
        raise value
    return value


# GitHub turns "#<n>", "GH-<n>", "<owner>/<repo>#<n>" and the URL of an issue or a pull request
# in the text of an issue into a reference, and the issue or pull request it names shows "azsupport
# mentioned this" on its page: in this fork a number that no issue of the fork has is that of
# php/php-src, so the "(#1282)" of an upstream commit subject quoted here names php/php-src#1282
# (15.12.2026). A "@<name>" notifies that account. unlink_refs makes the text of an issue say the same
# without that: "GH 1282", "# 1282", "nginx/nginx GH 1943", the URL through redirect.github.com
# (GitHub's way to link without a backlink), "`@name`"; code spans and code blocks (diffs) stay as
# they are, GitHub links nothing there.
_GH_URL = re.compile(r"^(https?://)(?:www\.)?github\.com/(?=[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9_.-]+/"
                     r"(?:issues|pull|pulls|discussions)/\d)")
_REF = re.compile(r"(?P<url>https?://[^\s<>\"`()]+)"
                  r"|(?P<repo>[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9_.-]+)#(?=\d)"
                  r"|(?<![A-Za-z0-9])(?P<gh>[Gg][Hh])-(?=\d)"
                  r"|(?<!&)(?P<hash>#)(?=\d)"
                  r"|(?<![\w@./+`-])@(?P<at>[A-Za-z0-9][A-Za-z0-9-]{0,38})(?![\w@-])")
_CODE = re.compile(r"^(```|~~~)[^\n]*\n.*?^\1[ \t]*$|(`+)(?!`).+?(?<!`)\2(?!`)", re.M | re.S)


def unlink_refs(text, markdown=True):
    """text (an issue: markdown; a title: markdown=False) without references and mentions."""
    code = [(m.start(), m.end()) for m in _CODE.finditer(text)] if markdown else []

    def one(m):
        if any(a <= m.start() < b for a, b in code):
            return m.group(0)
        if m.group("url"):
            return _GH_URL.sub(r"\1redirect.github.com/", m.group(0))
        if m.group("repo"):
            return m.group("repo") + " GH "
        if m.group("gh"):
            return m.group("gh") + " "
        if m.group("hash"):
            # "# 5" at the start of a line of markdown would be a heading: "\# 5" there
            return "\\# " if markdown and (m.start() == 0 or text[m.start() - 1] == "\n") else "# "
        return "`@%s`" % m.group("at") if markdown else m.group(0)

    return _REF.sub(one, text)


def conf_file(name):
    """The path of a conf file: freebsd/<name>, or that of a bundle in the checkout of
    azsupport/ports (PORTS_CONF)."""
    if name in PORTS_CONF:
        return os.path.join(PORTS_DIR, PORTS_CONF[name])
    return os.path.join(ROOT, "freebsd", name)


def conf_ref(name):
    """How an issue names a conf file: `freebsd/<name>`, or `<path>` of azsupport/ports."""
    if name in PORTS_CONF:
        return "`%s` of azsupport/ports" % PORTS_CONF[name]
    return "`freebsd/%s`" % name


def conf(name):
    """Rows of a conf file (conf_file), without comments and blank lines; for
    upstream.conf also those of UPSTREAM_EXTRA_ROWS (a test of new rows)."""
    with open(conf_file(name)) as f:
        lines = list(f)
    if name == "upstream.conf" and os.environ.get("UPSTREAM_EXTRA_ROWS"):
        lines += re.split(r"[\n;]", os.environ["UPSTREAM_EXTRA_ROWS"])
    rows = (line.split("#", 1)[0].split() for line in lines)
    return [r for r in rows if r]


def pecl_ports():
    """The PECL extensions of azsupport/ports (PORTS_DIR): the main port of an extension for a
    version of PHP, <category>/phpXY-<name> with Makefile.pecl (its first lines name=value:
    AZBSD_PECL_NAME, AZSUPPORT_PECL_NAME in the ports of before 13.12.2026, DISTVERSION,
    GH_ACCOUNT, GH_PROJECT, GH_TAGNAME), as rows
    (X.Y, name, version, url, tag or commit, origin). None there (a checkout of the ports
    before the PECL ports): no rows, and the checks leave their issues as they are."""
    rows = []
    for mk in sorted(glob.glob(os.path.join(PORTS_DIR, "*", "php[0-9][0-9]-*", "Makefile.pecl"))):
        vals = {}
        with open(mk) as f:
            for line in f:
                m = re.match(r"^([A-Z_]+)=\s*(\S+)\s*$", line)
                if m and m.group(1) not in vals:
                    vals[m.group(1)] = m.group(2)
        if "AZBSD_PECL_NAME" not in vals and "AZSUPPORT_PECL_NAME" in vals:
            vals["AZBSD_PECL_NAME"] = vals["AZSUPPORT_PECL_NAME"]
        d = os.path.dirname(mk)
        origin = os.path.relpath(d, PORTS_DIR)
        m = re.match(r"^php(\d)(\d)-", os.path.basename(d))
        need = ("AZBSD_PECL_NAME", "DISTVERSION", "GH_ACCOUNT", "GH_PROJECT", "GH_TAGNAME")
        if not m or not all(k in vals for k in need):
            warn("%s: no %s in its Makefile.pecl" % (origin, ", ".join(k for k in need if k not in vals)))
            continue
        rows.append(("%s.%s" % (m.group(1), m.group(2)), vals["AZBSD_PECL_NAME"], vals["DISTVERSION"],
                     "https://github.com/%s/%s" % (vals["GH_ACCOUNT"], vals["GH_PROJECT"]), vals["GH_TAGNAME"], origin))
    if not rows:
        warn("no PECL port (*/phpXY-*/Makefile.pecl) in %s: the PECL extensions are not checked" % PORTS_DIR)
    return rows


def security_ids(text):
    """The CVE and GHSA ids named in text, sorted: CVE-2026-1234, GHSA-abcd-efgh-ijkl."""
    return sorted(set(i.upper() if i[:3].upper() == "CVE" else "GHSA" + i[4:].lower()
                      for i in re.findall(r"CVE-\d{4}-\d{4,}|GHSA(?:-[0-9a-z]{4}){3}", text, re.I)))


GIT_TIMEOUT = 300


def commit_ids(url, old, new):
    """The CVE and GHSA ids named in the messages of the commits of tag new that tag old
    has not (git log old..new) and the number of those commits. Only the commit objects
    of both tags are fetched (--filter=tree:0), into a temporary repository: the whole
    history of FFmpeg is 37 MB and 4 s so. Not a shallow fetch: --shallow-exclude and
    --shallow-since cut a merge with a parent outside the range off from its other parent
    (lz4 v1.10.0..v1.11.0 gave 1 commit of 862). RuntimeError when they cannot be read."""
    env = dict(os.environ, GIT_TERMINAL_PROMPT="0")
    with tempfile.TemporaryDirectory(prefix="upstream-commits-") as d:
        def git(*args):
            try:
                p = subprocess.run(["git", "-C", d] + list(args), capture_output=True, text=True,
                                   env=env, timeout=GIT_TIMEOUT)
            except subprocess.TimeoutExpired:
                raise RuntimeError("git %s: no answer in %d s" % (args[0], GIT_TIMEOUT))
            if p.returncode:
                raise RuntimeError("git %s: %s" % (args[0], p.stderr.strip()[-300:]))
            return p.stdout
        git("init", "-q", "--bare")
        git("remote", "add", "origin", url)
        ref_old, ref_new = "refs/tags/%s" % old, "refs/tags/%s" % new
        git("fetch", "-q", "--no-tags", "--filter=tree:0", "origin",
            "+%s:%s" % (ref_old, ref_old), "+%s:%s" % (ref_new, ref_new))
        out = git("log", "--format=%B%x00", "%s..%s" % (ref_old, ref_new))
    msgs = [m for m in out.split("\0") if m.strip()]
    return security_ids(out), len(msgs)


def notes_line(url, tag, old=None):
    """What a release says about security, for a release issue. The release notes of
    tag (GitHub releases only: the API, with GH_TOKEN where there is one): the CVE and
    GHSA ids they name, or that they name none. With the tag old of the version built,
    also the ids the commits since old name (any git repository, commit_ids); a line
    when they cannot be read. None for a directory listing or without a tag."""
    if not tag or (url or "").endswith("/"):
        return None
    commits = None
    if old:
        try:
            ids, count = commit_ids(url, old, tag)
            if ids:
                commits = ("Commits since `%s` (%d): they name **%s**: if one of them touches us, take the "
                           "release before the port." % (old, count, ", ".join(ids)))
        except Exception as e:
            warn("%s: the commits %s..%s could not be read: %s" % (url, old, tag, e))
            commits = ("Commits since `%s`: could not be read (%s); look at the changes for CVE and GHSA ids."
                       % (old, str(e).splitlines()[-1][:200] if str(e) else type(e).__name__))
    else:
        log("%s: no tag of the version built, the commits before %s are not read" % (url, tag))
    m = re.match(r"https://github\.com/([^/]+)/([^/]+?)(?:\.git)?/?$", url or "")
    if not m:
        return commits
    api = "https://api.github.com/repos/%s/%s/releases/tags/%s" % (m.group(1), m.group(2), tag)
    headers = {"User-Agent": "upstream-check (azsupport/php-src)", "Accept": "application/vnd.github+json"}
    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    if token:
        headers["Authorization"] = "Bearer " + token
    try:
        with urllib.request.urlopen(urllib.request.Request(api, headers=headers), timeout=30) as r:
            body = json.loads(r.read().decode("utf-8", "replace")).get("body") or ""
    except Exception:
        notes = "Release notes: no GitHub release for the tag `%s` (or it could not be read); look at the changes." % tag
    else:
        ids = security_ids(body)
        if ids:
            notes = "Release notes: they name **%s**. If one of them touches us, take the release before the port." % ", ".join(ids)
        elif re.search(r"secur|vulnerab", body, re.I):
            notes = "Release notes: they speak of security without a CVE id: read them; if it touches us, take the release before the port."
        elif commits:
            notes = "Release notes: no CVE or GHSA id."
        else:
            notes = "Release notes: no CVE or GHSA id, nothing on security: wait for the port."
    return "\n\n".join(n for n in (notes, commits) if n)


def http(url):
    req = urllib.request.Request(url, headers={"User-Agent": "upstream-check (azsupport/php-src)"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read().decode("utf-8", "replace")


def vkey(v):
    """Sort key of 6.3.0, 4.0.5.2, 8.2, 2.0.6RC1, 3.2.17RC1, 2.0.1b, 2.4.0pre20261007; None for
    anything else."""
    m = re.fullmatch(r"(\d+(?:\.\d+){0,3})(?:[-.]?(alpha|beta|pre|rc|a|b)\.?(\d*))?", v or "", re.I)
    if not m:
        return None
    nums = [int(x) for x in m.group(1).split(".")]
    nums += [0] * (4 - len(nums))
    stage = STAGE[m.group(2).lower()] if m.group(2) else 3
    return tuple(nums) + (stage, int(m.group(3) or 0))


# Tag prefixes that name a project, and the project. Such a tag is a release only
# in the repository of that project: c-ares keeps the tags curl-7_14_0 ... curl-7_19_4
# of the curl releases it once came with.
PROJECT_PREFIXES = {
    "curl-": "curl", "cares-": "c-ares", "c-ares-": "c-ares", "pcre2-": "pcre2",
    "libidn2-": "libidn2", "libpsl-": "libpsl", "nghttp2-": "nghttp2",
    "libunistring-": "libunistring", "memcache-": "memcache", "libssh2-": "libssh2",
}


def tag_version(tag, name=None):
    """Version of a release tag: 6.3.0, v3.4.0, release-2.0.1, RELEASE_3_0_6, memcache-3.0.8,
    curl-8_23_0, pcre2-10.49, cares-1_34_4, libidn2-2.3.8, libpsl-0.21.5. With the name of
    the project (as in the conf files), a tag with the prefix of another project is none."""
    for prefix in sorted(PROJECT_PREFIXES, key=len, reverse=True):
        if tag.startswith(prefix):
            if name and PROJECT_PREFIXES[prefix] != name:
                return None
            tag = tag[len(prefix):]
            if re.fullmatch(r"\d+(_\d+)+", tag):
                tag = tag.replace("_", ".")
            break
    if tag.startswith("RELEASE_"):
        tag = tag[len("RELEASE_"):].replace("_", ".")
    v = re.sub(r"^(v|release-)", "", tag)
    return v if vkey(v) else None


# What is built from FreeBSD ports, each from a conf file of its own: (conf file,
# name, where it goes, the workflow that builds it, the steps after a take line).
# The builds are the ports of azsupport/ports, with their conf files and patches there.
PORTS_CONF = {
    "deps.conf": "azbsd/azbsd/files/deps.conf",
    "ffmpeg.conf": "multimedia/ffmpeg/files/ffmpeg.conf",
    "imagemagick.conf": "graphics/imagemagick7/files/imagemagick.conf",
}
# deps.conf of a checkout of the ports of before 13.12.2026 (the port azsupport/azsupport)
PORTS_CONF_BEFORE = "azsupport/azsupport/files/deps.conf"
# imagemagick.conf of a checkout of the ports of before 17.12.2026, when the ports of azsupport/ports took
# names in lower case (graphics/ImageMagick7 before)
PORTS_IM_CONF_BEFORE = "graphics/ImageMagick7/files/imagemagick.conf"
# the checkout of azsupport/ports (main() sets it from --ports)
PORTS_DIR = os.path.join(ROOT, "ports")
# where the reviewed revision of the ports of a bundle is kept
KEPT_BUNDLE = "the ports commit of %s of azsupport/ports"
PORTS_BUILD = "build.yml of azsupport/ports"
PORTS_STEPS = ("run %s on main with `publish` (https://github.com/azsupport/ports/actions/workflows/build.yml: "
               "it builds and tests the packages and publishes the release `azbsd-<major>-amd64v<N>` "
               "when everything passed).")
BUNDLES = [(c, n, w, PORTS_BUILD, PORTS_STEPS % PORTS_BUILD) for c, n, w in (
    ("deps.conf", "phpdeps", "the packages azbsd (/usr/local/azbsd) and curl"),
    ("ffmpeg.conf", "ffmpeg", "the package ffmpeg"),
    ("imagemagick.conf", "imagemagick", "the packages imagemagick6 and imagemagick7"),
)]
# Slave ports whose patches and build are in their master port.
MASTER_PORTS = {"multimedia/libx264": "multimedia/x264"}


def deps_rows(kind, cfile="deps.conf"):
    """The rows of a conf file of a bundle (deps.conf, ffmpeg.conf, imagemagick.conf of
    azsupport/ports) of one kind ("ports", "lib", "take", "upstream"), without it."""
    if not os.path.exists(conf_file(cfile)):
        return []
    return [r[1:] for r in conf(cfile) if r[0] == kind]


def deps_ports(cfile):
    """{name: port} of the lib lines, the im lines (an ImageMagick of
    imagemagick.conf) and the program lines (FFmpeg of ffmpeg.conf) of a conf file."""
    return {r[0]: r[1] for r in deps_rows("lib", cfile) + deps_rows("im", cfile) + deps_rows("program", cfile)
            if len(r) > 1}


def ports_conf(cfile="deps.conf"):
    """The conf file that has the ports commit of cfile: its own ports line, else
    deps.conf (ffmpeg.conf and imagemagick.conf build with the commit of the libraries)."""
    return cfile if deps_rows("ports", cfile) else "deps.conf"


def deps_ports_commit(cfile="deps.conf"):
    rows = deps_rows("ports", ports_conf(cfile))
    return rows[0][0] if rows else None


def bundle_key(bundle):
    """The part of the issue keys for a bundle: "deps" for phpdeps (the keys of before)."""
    return "deps" if bundle == "phpdeps" else bundle


def norm_version(v):
    """79-1, 2-15-0, 76_1: the digits joined with dots."""
    return re.sub(r"(?<=\d)[-_](?=\d)", ".", v)


def docker_tags(image):
    """The tags of an image of Docker Hub (<namespace>/<image>; an official image: library/<image>),
    from the public API of Docker Hub, page by page, without a token."""
    url = "https://hub.docker.com/v2/repositories/%s/tags?page_size=100" % image
    names = []
    for _ in range(100):  # at most 10 000 tags
        data = json.loads(http(url))
        names += [t["name"] for t in data.get("results") or [] if t.get("name")]
        url = data.get("next")
        if not url or not url.startswith("https://hub.docker.com/"):
            break
    return names


def pypi_versions(project):
    """The releases of a project of PyPI, from its JSON API (https://pypi.org/pypi/<project>/json): the versions
    that have files, not all of them yanked (a release pulled back). 19.12.2026: the Python ports whose
    repositories have no tags of their releases (PySocks 1.7.1, pyspf after 2.0.12) or no repository on GitHub
    (authres, spf-engine of Launchpad)."""
    data = json.loads(http("https://pypi.org/pypi/%s/json" % urllib.parse.quote(project, safe="")))
    return [v for v, files in sorted((data.get("releases") or {}).items())
            if files and not all(f.get("yanked") for f in files)]


def deps_versions(source, pattern, series):
    """The final releases of a library of phpdeps or FFmpeg: the tags of a git repository, the
    names in a directory listing (a source ending in "/"), the tags of an image of Docker Hub
    (docker://<namespace>/<image>) or what the pattern finds in the text of a page
    (text:<url>, its tags dropped, its spaces one: the news of ionCube, "Loader 15.5.1 Release";
    08.12.2026, it has no listing of its loaders and no repository) or the releases of a project
    of PyPI (pypi:<project>, pypi_versions), that match the pattern (group 1 the version, or a
    group "patch", a patch level of the series; a group "level", a patch level after the version:
    sudo 1.9.17p2 as 1.9.17.2)."""
    rx = re.compile(pattern) if pattern else None
    if source.startswith("docker://"):
        names = docker_tags(source[len("docker://"):])
    elif source.startswith("pypi:"):
        names = pypi_versions(source[len("pypi:"):])
    elif source.startswith("text:"):
        if not rx:
            raise RuntimeError("a text: source needs a pattern")
        text = " ".join(re.sub(r"<[^>]*>", " ", http(source[len("text:"):])).split())
        names = [m.group(0) for m in rx.finditer(text)]
    elif source.endswith("/"):
        names = [n.rstrip("/").rsplit("/", 1)[-1] for n in re.findall(r'href="([^"?#]+)"', http(source))]
    else:
        names = [l.split("refs/tags/", 1)[-1] for l in run(["git", "ls-remote", "--tags", "--refs", source]).splitlines()]
    found = {}
    for name in names:
        if rx:
            m = rx.fullmatch(name)
            if not m:
                continue
            if "patch" in rx.groupindex:
                if not series:
                    continue
                v = "%s.%d" % (series, int(m.group("patch")))
            else:
                v = norm_version(m.group(1))
                if "level" in rx.groupindex and m.group("level"):
                    v = "%s.%s" % (v, m.group("level"))
        else:
            v = tag_version(name)
            if not v:
                continue
        k = vkey(v)
        if not k or k[4] != 3:
            continue  # not a final release
        if series and not (v == series or v.startswith(series + ".")):
            continue
        found.setdefault(v, name)
    return found


def check_deps_releases():
    """New upstream releases of the libraries built from ports (phpdeps, FFmpeg)."""
    findings, checked = [], set()
    for cfile, bundle, prefix, _workflow, steps in BUNDLES:
        more, chk = check_bundle_releases(cfile, bundle, prefix, steps)
        findings += more
        checked |= chk
    return findings, checked


def check_bundle_releases(cfile, bundle, prefix, steps):
    findings, checked = [], set()
    kb = bundle_key(bundle)
    ports = deps_ports(cfile)
    takes = {r[0]: r[1] for r in deps_rows("take", cfile)}
    for row in deps_rows("upstream", cfile):
        name, built, source = row[0], row[1], row[2]
        pattern = row[3] if len(row) > 3 else None
        series = row[4] if len(row) > 4 else None
        try:
            found = deps_versions(source, pattern, series)
        except Exception as e:
            warn("%s %s: no releases from %s: %s" % (bundle, name, source, e))
            continue
        checked.add("release:%s:%s:" % (kb, name))
        if not found:
            warn("%s %s: nothing in %s matches %s" % (bundle, name, source, pattern))
            continue
        if name in takes and takes[name] != built and not (series and "patch" in (pattern or "")):
            warn("%s %s: the upstream line says %s, the take line %s" % (bundle, name, built, takes[name]))
        newest = max(found, key=vkey)
        if not vkey(norm_version(built)) or vkey(newest) <= vkey(norm_version(built)):
            continue
        port = ports.get(name, "?")
        where = "listing" if source.endswith("/") else "tag `%s`" % found[newest]
        notes = notes_line(source, found[newest], found.get(norm_version(built)))
        lines = [
            "**%s %s** is out (%s of %s)." % (name, newest, where, source),
            "",
            "Built now in `%s`: %s (`%s`, %s)%s." % (
                prefix, built, port, conf_ref(cfile), ", the release of its take line" if name in takes else ", the version of the port"),
            "",
        ] + ([notes, ""] if notes else []) + [
            "By the rule it comes with the port `%s`: when the port has it, move the ports commit of "
            "%s and the version of the upstream line, then %s This issue closes then. Before the "
            "port only when it fixes a vulnerability that touches us or a bug we have: then a take line in "
            "%s (the release file, its SHA-256 checked against a second source such as a signature "
            "or the checksums of another distribution, the source directory inside it: the workflow take-sources.yml "
            "of azsupport/ports), the patches of the port checked against it (its deps-take-check.yml; ones brought "
            "up to %s into `azbsd/azbsd/files/deps/%s-%s/`), and the same steps." % (
                port, conf_ref(ports_conf(cfile)), steps, conf_ref(cfile), newest, name, newest),
        ]
        findings.append({
            "key": "release:%s:%s:%s" % (kb, name, newest),
            "kind": "release",
            "title": "%s: %s %s is out (built: %s)" % (bundle, name, newest, built),
            "body": "\n".join(lines),
        })
    return findings, checked


def check_takes(git):
    """A port of phpdeps or FFmpeg that has caught up with the release of its take line."""
    findings, checked = [], set()
    for cfile, bundle, _prefix, _workflow, steps in BUNDLES:
        kt = "take:" if bundle == "phpdeps" else "take:%s:" % bundle
        ports = deps_ports(cfile)
        rows = deps_rows("take", cfile)
        # A library whose take line went: nothing to find for it any more, so that
        # the issue of that line closes.
        taken = {r[0] for r in rows}
        for name in ports:
            if name not in taken:
                checked.add("%s%s:" % (kt, name))
        for row in rows:
            name, ver = row[0], row[1]
            port = ports.get(name)
            if not port or port == "bundle":
                continue
            pv = port_version(git, port)
            if not pv:
                continue
            checked.add("%s%s:" % (kt, name))
            if vkey(norm_version(pv)) and vkey(ver) and vkey(norm_version(pv)) >= vkey(ver):
                findings.append({
                    "key": "%s%s:%s" % (kt, name, ver),
                    "kind": "ports",
                    "title": "%s: %s has %s now, the take line of %s %s can go" % (bundle, port, pv, name, ver),
                    "body": "freebsd-ports `%s` (main) has version %s; %s takes %s %s before it "
                            "(take line). To go back to the port: move the ports commit of %s to one "
                            "with that version, delete the take line (and `azbsd/azbsd/files/deps/%s-%s/` of "
                            "azsupport/ports, if there is one and no other conf file takes it), set the upstream "
                            "line to the version of the port, then %s The next check closes this issue." % (
                                port, pv, conf_ref(cfile), name, ver, conf_ref(ports_conf(cfile)), name, ver, steps),
                })
    return findings, checked


def curl_deps():
    """Rows of freebsd/curl-deps.conf: name version port repository distfile sha256 url."""
    if not os.path.exists(os.path.join(ROOT, "freebsd", "curl-deps.conf")):
        return []
    return [r for r in conf("curl-deps.conf") if len(r) >= 7]


def php_fits(target, rng):
    """Whether PHP <target> (X.Y) is in rng = (min, max); None when rng is unknown."""
    if not rng:
        return None
    lo, hi = (vkey(x) if x else None for x in rng)
    first, last = vkey(target + ".0"), vkey(target + ".999")
    return not (lo and lo > last) and not (hi and hi < first)


def composer_range(constraint):
    """(min, max) of a composer "php" constraint such as ">=7.4", "^7.4 || ^8.0",
    ">= 7.2, < 8.5"; max only when every alternative has an upper bound."""
    lows, highs = [], []
    for op, ver in re.findall(r"(>=|<=|>|<|\^|~|==|=)?\s*v?(\d+(?:\.\d+){0,2})", constraint):
        if op in ("<", "<="):
            nums = [int(x) for x in ver.split(".")]
            if op == "<=":
                nums += [999] * (3 - len(nums))
            else:
                while len(nums) > 1 and nums[-1] == 0:
                    nums.pop()
                nums[-1] -= 1
                nums += [999] * (3 - len(nums))
            highs.append(".".join(str(n) for n in nums))
        else:
            lows.append(ver)
    alternatives = constraint.count("||") + 1
    hi = max(highs, key=vkey) if highs and len(highs) >= alternatives else None
    return (min(lows, key=vkey) if lows else None, hi)


def range_text(rng):
    if not rng:
        return "unknown (no package.xml or composer.json at the tag, not on PECL)"
    lo, hi = rng
    return "%s%s" % (lo or "?", " to " + hi if hi else " and later")


class Upstream:
    """Releases of one extension, from the tags of its repository and from PECL."""

    def __init__(self, name, url, workdir):
        self.name, self.url = name, url
        self.git = os.path.join(workdir, "ext-" + name)
        self.tags, self.pecl, self.ranges = {}, {}, {}
        self.sources = 0
        try:
            for line in run(["git", "ls-remote", "--tags", "--refs", url]).splitlines():
                tag = line.split("refs/tags/", 1)[-1]
                v = tag_version(tag, name)
                if v:
                    self.tags.setdefault(v, tag)
            self.sources += 1
        except RuntimeError as e:
            warn("%s: no tags from %s: %s" % (name, url, e))
        try:
            if name in ("curl", "pcre2") or name in {r[0] for r in curl_deps()}:
                raise RuntimeError("not a PECL package")
            xml = http("%s/%s/allreleases.xml" % (PECL_REST, name.lower()))
            for v, s in re.findall(r"<r>\s*<v>([^<]+)</v>\s*<s>([^<]+)</s>", xml):
                if vkey(v):
                    self.pecl[v.strip()] = s.strip()
            self.sources += 1
        except Exception as e:
            log("%s: no PECL releases: %s" % (name, e))

    def stable(self, v):
        """A final release: no alpha, beta or RC in its name, and stable on PECL where
        PECL has it (PECL lists igbinary 3.2.17RC1 as stable, memcache 3.0.8 as beta)."""
        return vkey(v)[4] == 3 and self.pecl.get(v, "stable") == "stable"

    def versions(self):
        return set(self.tags) | set(self.pecl)

    def php_range(self, v):
        if v not in self.ranges:
            self.ranges[v] = self._from_tag(v) or self._from_pecl(v)
        return self.ranges[v]

    def tag_commit(self, v):
        """(tag, commit) of release v; GH_TAGNAME of the Makefile.pecl of the port takes the tag, the
        commit where the release has no tag."""
        tag = self.tags.get(v)
        if not tag:
            return None, None
        try:
            out = run(["git", "ls-remote", self.url, "refs/tags/%s" % tag, "refs/tags/%s^{}" % tag])
        except RuntimeError:
            return tag, None
        refs = {}
        for line in out.splitlines():
            if "\t" in line:
                sha, ref = line.split("\t", 1)
                refs[ref] = sha
        return tag, refs.get("refs/tags/%s^{}" % tag) or refs.get("refs/tags/%s" % tag)

    def _from_tag(self, v):
        tag = self.tags.get(v)
        if not tag:
            return None
        if not os.path.isdir(self.git):
            run(["git", "init", "-q", "--bare", self.git])
            run(["git", "remote", "add", "origin", self.url], cwd=self.git)
        try:
            run(["git", "fetch", "-q", "--depth", "1", "--filter=blob:none", "origin",
                 "+refs/tags/%s:refs/tags/%s" % (tag, tag)], cwd=self.git)
        except RuntimeError:
            return None
        xml = run(["git", "show", "refs/tags/%s:package.xml" % tag], cwd=self.git, check=False)
        m = re.search(r"<required>.*?<php>(.*?)</php>", xml, re.S)
        if m:
            lo = re.search(r"<min>\s*([^<\s]+)", m.group(1))
            hi = re.search(r"<max>\s*([^<\s]+)", m.group(1))
            return (lo.group(1) if lo else None, hi.group(1) if hi else None)
        # Extensions that left PECL for PIE keep only composer.json.
        try:
            req = json.loads(run(["git", "show", "refs/tags/%s:composer.json" % tag],
                                 cwd=self.git, check=False) or "{}").get("require", {}).get("php")
        except ValueError:
            req = None
        return composer_range(req) if req else None

    def _from_pecl(self, v):
        if v not in self.pecl:
            return None
        try:
            txt = http("%s/%s/deps.%s.txt" % (PECL_REST, self.name.lower(), v))
        except Exception:
            return None
        m = re.search(r's:3:"php";a:\d+:\{(.*?)\}', txt)
        if not m:
            return None
        lo = re.search(r's:3:"min";s:\d+:"([^"]*)"', m.group(1))
        hi = re.search(r's:3:"max";s:\d+:"([^"]*)"', m.group(1))
        return (lo.group(1) if lo else None, hi.group(1) if hi else None)


def newest_fitting(up, target, cur, pin):
    """The newest release after cur for PHP <target>, None if there is none.

    Only the newest release of each X.Y series is looked at, newest series first:
    that keeps the PHP checks to one per series."""
    pre = not up.stable(cur) if cur in up.pecl else vkey(cur)[4] < 3
    cands = [v for v in up.versions() if vkey(v) > vkey(cur) and (pre or up.stable(v))]
    if pin:
        cands = [v for v in cands if v == pin or v.startswith(pin + ".")]
    seen = set()
    for v in sorted(cands, key=vkey, reverse=True):
        series = vkey(v)[:2]
        if series in seen:
            continue
        seen.add(series)
        if php_fits(target, up.php_range(v)) is not False:
            return v
    return None


def check_releases(workdir, pins):
    rows = {}
    for target, name, version, url, _tag, _origin in pecl_ports():
        rows.setdefault(name, []).append((target, version, url))
    if os.path.exists(os.path.join(ROOT, "freebsd", "curl.conf")):
        for target, version, _url, _sha in conf("curl.conf"):
            rows.setdefault("curl", []).append((target, version, "https://github.com/curl/curl"))
    if os.path.exists(os.path.join(ROOT, "freebsd", "pcre.conf")):
        for target, version, _url, _sha in conf("pcre.conf"):
            if not version.startswith("8."):
                rows.setdefault("pcre2", []).append((target, version, "https://github.com/PCRE2Project/pcre2"))
    libs = {}
    for name, version, port, repo, _df, _sha, _url in curl_deps():
        if repo != "-":
            rows.setdefault(name, []).append(("all", version, repo))
            libs[name] = port
    findings, checked = [], set()
    for name, entries in rows.items():
        up = Upstream(name, entries[0][2], workdir)
        if not up.sources:
            continue
        checked.add("release:%s:" % name)
        news = {}
        for target, cur, _url in entries:
            if name in libs:
                v = newest_lib(up, cur)
            else:
                v = newest_fitting(up, target, cur, pins.get(name))
            if v:
                news.setdefault(v, []).append((target, cur))
        for v, hits in sorted(news.items(), key=lambda x: vkey(x[0])):
            if name in libs:
                findings.append(lib_finding(up, v, hits[0][1], libs[name]))
            else:
                findings.append(release_finding(up, v, hits, pins.get(name)))
    return findings, checked


def newest_lib(up, cur):
    """The newest final release after cur (the libraries of the bundled curl)."""
    cands = [v for v in up.tags if vkey(v) and vkey(cur) and vkey(v) > vkey(cur) and vkey(v)[4] == 3]
    return max(cands, key=vkey) if cands else None


def lib_finding(up, v, cur, port):
    tag = up.tags.get(v)
    links = []
    if tag and "github.com/" in up.url:
        base = up.url[:-4] if up.url.endswith(".git") else up.url
        links.append("[tag `%s`](%s/releases/tag/%s)" % (tag, base, tag))
        if cur in up.tags:
            links.append("[changes since %s](%s/compare/%s...%s)" % (cur, base, up.tags[cur], tag))
    notes = notes_line(up.url, tag, up.tags.get(cur))
    lines = [
        "**%s %s** is out: %s." % (up.name, v, ", ".join(links) or up.url),
        "",
        "Bundled now: %s, in `freebsd/curl-deps.conf`: a library of the bundled curl "
        "(`--with-curl=bundled` of every branch, and `/usr/local/phpdeps`)." % cur,
        "",
    ] + ([notes, ""] if notes else []) + [
        "By the rule it comes with the port `%s` (this check reports when its distinfo has a release file "
        "the bundle has not): then in `freebsd/curl-deps.conf` set version `%s`, the release file and the "
        "SHA-256 of the distinfo of the port, carry over `freebsd/curl/%s-<old version>.patch` if there is "
        "one, check that `freebsd/curl/build-libcurl.sh` still builds it (its file lists, configure options), "
        "then run the build test. Before the port only when it fixes a vulnerability that touches us or a bug "
        "we have (the SHA-256 then checked against a second source: a signature, the checksums of the release "
        "or of another distribution). Not wanted: close this issue." % (port, v, up.name),
    ]
    return {
        "key": "release:%s:%s" % (up.name, v),
        "kind": "release",
        "title": "%s %s is out (bundled with curl: %s)" % (up.name, v, cur),
        "body": "\n".join(lines),
    }


def release_finding(up, v, hits, pin):
    tag, commit = up.tag_commit(v)
    rng = up.php_range(v)
    current = sorted({c for _t, c in hits}, key=vkey)
    targets = " ".join(t for t, _c in hits)
    links = []
    if tag:
        links.append("[tag `%s`](%s/releases/tag/%s)" % (tag, up.url, tag))
        for c in current:
            if c in up.tags:
                links.append("[changes since %s](%s/compare/%s...%s)" % (c, up.url, up.tags[c], tag))
    if v in up.pecl:
        links.append("[PECL](https://pecl.php.net/package/%s/%s)" % (up.name, v))
    lines = [
        "**%s %s** is out (%s): %s." % (up.name, v, up.pecl.get(v, "stable"), ", ".join(links) or up.url),
        "",
        "PHP: %s%s." % (range_text(rng), "; pinned series %s" % pin if pin else ""),
        "",
        "| Target | Bundled now |",
        "|---|---|",
    ]
    lines += ["| %s | %s |" % (t, c) for t, c in hits]
    oldest = next((up.tags[c] for c in current if c in up.tags), None)
    notes = notes_line(up.url, tag, oldest)
    if notes:
        lines += ["", notes]
    if up.name == "pcre2":
        lines[2] = "Bundled in place of the PCRE2 of php-src (freebsd/pcre.conf)."
        lines += [
            "",
            "By the rule it comes with `devel/pcre2` (before the port only when it fixes a vulnerability that "
            "touches us or a bug we have): in `freebsd/pcre.conf` set version `%s`, the release tarball and its "
            "SHA-256 (that of the distinfo of the port); run "
            "`freebsd/pcre/import-pcre2.sh <tree> <unpacked release>` on a tree of each target, build it "
            "and run `ext/pcre/tests` (new messages of the library may need "
            "`freebsd/pcre/tests-<target>.patch`), then the build test. Not wanted: close this issue." % v,
        ]
        return {
            "key": "release:pcre2:%s" % v,
            "kind": "release",
            "title": "PCRE2 %s is out (bundled: %s for %s)" % (v, ", ".join(current), targets),
            "body": "\n".join(lines),
        }
    if up.name == "curl":
        lines[2] = "It needs OpenSSL 3.0 or later, as the bundled curl does now."
        lines += [
            "",
            "By the rule it comes with `ftp/curl` (before the port only when it fixes a vulnerability that "
            "touches us or a bug we have; curl names the CVEs it fixes): in "
            "`freebsd/curl.conf` set version `%s`, the release tarball and its SHA-256, and bring "
            "`freebsd/curl/curl-<old version>.patch` up to date from `ftp/curl/files/patch-configure`; "
            "check that `freebsd/curl/build-libcurl.sh` passes no option the new configure has dropped, "
            "then run the build test. Not wanted: close this issue." % v,
        ]
        return {
            "key": "release:curl:%s" % v,
            "kind": "release",
            "title": "curl %s is out (bundled: %s for %s)" % (v, ", ".join(current), targets),
            "body": "\n".join(lines),
        }
    lines += [
        "",
        "To take it: in the PECL ports of azsupport/ports for %s (`<category>/phpXY-%s/Makefile.pecl`) "
        "set DISTVERSION `%s` and GH_TAGNAME (the tag, or the commit `%s` where the release has no tag), "
        "make distinfo again (`make makesum`, or the workflow distinfo.yml there), carry over the patches of "
        "`files/` if they are still needed, then build them; only these ports build again (the builds of PHP "
        "with %s inside it take the same by `tools/pecl.sh`). Not wanted (a series we stay on, a PHP we leave "
        "behind): close this issue, the check does not reopen it." % (
            targets, up.name, v, commit or "<the tag's commit>", up.name),
    ]
    return {
        "key": "release:%s:%s" % (up.name, v),
        "kind": "release",
        "title": "%s %s is out (ours: %s for %s)" % (up.name, v, ", ".join(current), targets),
        "body": "\n".join(lines),
    }


def ports_followed():
    """(ports dir, reviewed revision, where the revision is kept)."""
    # a 4th column names the port of azsupport/ports that builds it (devel/t1lib)
    ports = [(r[1], r[2], "freebsd/upstream.conf" + (" (for `%s` of azsupport/ports)" % r[3] if len(r) > 3 else ""))
             for r in conf("upstream.conf") if r[0] == "port"]
    listed = {p for p, _r, _k in ports}
    for cfile, _bundle, _prefix, _workflow, _steps in BUNDLES:
        commit = deps_ports_commit(cfile)
        if not commit:
            continue
        for name, port in deps_ports(cfile).items():
            for p in (port, MASTER_PORTS.get(port)):
                if p and p != "bundle" and p not in listed:
                    listed.add(p)
                    ports.append((p, commit, KEPT_BUNDLE % PORTS_CONF[ports_conf(cfile)]))
    seen = set()
    for target, _url, _ref, port, portrev in conf("targets.conf"):
        if port not in seen:
            seen.add(port)
            ports.append(("lang/" + port, portrev, "portrev in freebsd/targets.conf"))
    return ports


def check_ports(workdir, days):
    git = os.path.join(workdir, "freebsd-ports")
    if not os.path.isdir(git):
        run(["git", "init", "-q", "--bare", git])
        run(["git", "remote", "add", "origin", PORTS_URL], cwd=git)
    since = (datetime.date.today() - datetime.timedelta(days=days)).isoformat()
    try:
        run(["git", "fetch", "-q", "--filter=blob:none", "--shallow-since=" + since,
             "origin", "+main:refs/heads/main"], cwd=git)
    except RuntimeError as e:
        warn("freebsd-ports: %s" % e)
        return [], set()
    findings, checked = [], set()
    copies = port_copies()
    followed = ports_followed()
    # the clone has no file contents: each file a port's check reads is fetched then, POLL_WORKERS ports at a
    # time; what the end of the check reads (check_distinfo, check_takes) is fetched with them
    calls = [(git, port, rev, port in copies) for port, rev, _kept in followed]
    prefetch(port_poll, calls)
    files = [(git, "%s/%s" % (port, name)) for _n, _v, port, _d, _s, _w in bundled_dists()
             for name in ("distinfo", "Makefile")]
    for cfile, _bundle, _prefix, _workflow, _steps in BUNDLES:
        ports = deps_ports(cfile)
        files += [(git, "%s/Makefile" % ports[r[0]]) for r in deps_rows("take", cfile)
                  if ports.get(r[0]) not in (None, "bundle")]
    prefetch(git_file, files, keep=False)
    for (port, rev, kept), args in zip(followed, calls):
        exists, base, commits, moved = prefetched(port_poll, *args)
        if not exists and port.startswith("lang/"):
            continue  # an old PHP whose port is gone long ago: nothing to follow
        checked.add("ports:%s:" % port)
        if not base:
            warn("%s: reviewed revision %s is not in the last %d days of freebsd-ports" % (port, rev, days))
        if commits or not exists:
            findings.append(port_finding(git, port, rev, kept, commits, moved, base))
        if exists and port in copies:
            f = check_port_version(git, port, copies.pop(port))
            if f is not None:
                checked.add("portver:%s:" % port)
                if f:
                    findings.append(f)
    more, chk = check_distinfo(git)
    more2, chk2 = check_takes(git)
    return findings + more + more2, checked | chk | chk2


def port_commits(git, port, rev):
    """What check_ports reads of a followed port in the clone of freebsd-ports: (whether the port is on main, the
    reviewed revision there or "", the commits after it that change its patches or its build (newest first),
    its line of MOVED when it is gone). An old PHP whose port is gone: (False, "", [], None)."""
    exists = ok(["git", "cat-file", "-e", "main:" + port], cwd=git)
    if not exists and port.startswith("lang/"):
        return exists, "", [], None
    base = run(["git", "rev-parse", "--verify", "-q", rev + "^{commit}"], cwd=git, check=False).strip()
    log_range = "%s..main" % base if base else "main"
    out = run(["git", "log", "--format=%H%x09%cs%x09%s", log_range, "--", port], cwd=git)
    commits = []
    for line in out.splitlines():
        sha, date, subject = line.split("\t", 2)
        names = run(["git", "show", "--format=", "--name-status", sha, "--", port], cwd=git)
        files = [l.split("\t")[-1] for l in names.splitlines() if "\t" in l]
        patches = [f for f in files if "/files/" in f]
        make = []
        if port + "/Makefile" in files:
            diff = run(["git", "show", "--format=", sha, "--", port + "/Makefile"], cwd=git)
            make = [l for l in diff.splitlines()
                    if l[:1] in "+-" and not l.startswith(("+++", "---")) and not VERSION_LINE.match(l)]
        removed = any(l[:1] in "DR" for l in names.splitlines())
        if patches or make or removed:
            commits.append((sha, date, subject, files, patches, make))
    moved = None
    if not exists:
        for line in run(["git", "show", "main:MOVED"], cwd=git).splitlines():
            if line.startswith(port + "|"):
                moved = line.split("|")
    return exists, base, commits, moved


def port_poll(git, port, rev, copy):
    """port_commits() of a port, and what port_finding() and check_port_version() read of it next fetched into
    the clone (copy: a port row with "version"), for the pool of check_ports."""
    exists, base, commits, moved = port_commits(git, port, rev)
    for sha, _date, _subject, _files, patches, make in commits:
        if patches or make:
            run(finding_diff(sha, port, patches, make), cwd=git, check=False)
    if exists and copy:
        make_version(lambda path: git_file(git, path), port)
    return exists, base, commits, moved


def git_file(git, path):
    """A file of main of the clone of freebsd-ports, "" when there is none."""
    return run(["git", "show", "main:" + path], cwd=git, check=False) or ""


def finding_diff(sha, port, patches, make):
    """The command of the diff of a commit that port_finding() shows: its patches, and the Makefile."""
    return ["git", "show", "--format=", sha, "--", *(patches or []), *([port + "/Makefile"] if make else [])]


def github_json(path):
    """GET of the REST API of GitHub (with the token of the workflow when there is one)."""
    headers = {"User-Agent": "upstream-check (azsupport/php-src)", "Accept": "application/vnd.github+json"}
    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    if token:
        headers["Authorization"] = "Bearer " + token
    req = urllib.request.Request("https://api.github.com/" + path, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode("utf-8", "replace"))


# The trees of other distributions on GitHub (aZ, 11.11.2026: the FreeBSD tree lacked
# fixes they carry; the reviews of 12.11.2026): the kind of row, (repository, name,
# default branch, whether "<dir>@<branch>" names another branch: not for Homebrew,
# whose formulae have "@" in their names, php@8.1.rb). A row "<kind> <dir>[@<branch>]
# <date> <ours>"; the row "tree <owner>/<repo>@<branch> <path> <date> <ours>" names the
# repository itself.
TREES = {
    "gentoo": ("gentoo/gentoo", "Gentoo", "master", True),
    "openbsd": ("openbsd/ports", "OpenBSD", "master", True),
    "nixos": ("NixOS/nixpkgs", "NixOS", "master", True),
    "macports": ("macports/macports-ports", "MacPorts", "master", True),
    "homebrew": ("Homebrew/homebrew-core", "Homebrew", "main", False),
    "alpine": ("alpinelinux/aports", "Alpine", "master", True),
    "void": ("void-linux/void-packages", "Void Linux", "master", True),
    "pkgsrc": ("NetBSD/pkgsrc", "pkgsrc", "trunk", True),
}
TREE_MARGIN = 60   # days of history before the oldest date of a branch fetched (commits only):
                   # a merge whose pull request is older is a shallow border that cuts the
                   # first-parent chain of the branch, the more often the closer the day
TREE_RUN = 20      # first-parent commits dated on or before the date that end the walk back
TREE_REPAIR = 100  # fetches that mend the first-parent chain cut by such a border, per branch
TREE_LIST = 40     # commits listed in an issue at most
TREE_BATCH = 2000  # commits per fetch of their trees
GIT_ENV = dict(os.environ, GIT_TERMINAL_PROMPT="0", GIT_ASKPASS="/bin/false")
# reading a clone without file contents needs none: fail rather than fetch them one by one
GIT_LOCAL_ENV = dict(GIT_ENV, GIT_NO_LAZY_FETCH="1")


def ours(what):
    """What of ours a row of upstream.conf is for (its last column): a port of
    azsupport/ports, a library of azbsd ("azbsd/azbsd:<library>"; "azsupport/azsupport:<library>"
    before 13.12.2026), the PECL ports ("pecl")
    or a branch of this fork ("freebsd/<version>")."""
    if what == "pecl":
        return "the PECL ports of azsupport/ports (`<category>/phpXY-<name>`)"
    if what.startswith("freebsd/"):
        return "`%s` of this fork" % what
    if what.startswith(("azbsd/azbsd:", "azsupport/azsupport:")):
        return "the library %s of azbsd (`azbsd/azbsd` of azsupport/ports)" % what.split(":", 1)[1]
    return "`%s` of azsupport/ports" % what


def tree_rows():
    """The rows of upstream.conf read from a git tree on GitHub: dicts with the kind of
    row, repo, name, branch, path, point (a commit, or a day: point_of), what (<ours>), label
    (<dir>[@<branch>], or <repo>@<branch>:<path> for a "tree" row) and row (how upstream.conf
    names it)."""
    rows = []
    for r in conf("upstream.conf"):
        if r[0] in TREES and len(r) >= 4:
            repo, name, default, at = TREES[r[0]]
            path, _, branch = r[1].partition("@") if at else (r[1], "", "")
            rows.append({"kind": r[0], "repo": repo, "name": name, "branch": branch or default,
                         "path": path.strip("/"), "point": r[2], "what": r[3], "label": r[1],
                         "row": "%s %s" % (r[0], r[1])})
        elif r[0] == "tree" and len(r) >= 5:
            repo, _, branch = r[1].partition("@")
            if not branch or repo.count("/") != 1:
                warn("upstream.conf: tree %s %s: not <owner>/<repo>@<branch>" % (r[1], r[2]))
                continue
            rows.append({"kind": "tree", "repo": repo, "name": r[1], "branch": branch,
                         "path": r[2].strip("/"), "point": r[3], "what": r[4], "label": "%s:%s" % (r[1], r[2]),
                         "row": "tree %s %s" % (r[1], r[2])})
    return rows


def day_end(day):
    """The Unix time of the end of a day (YYYY-MM-DD) in UTC."""
    d = datetime.datetime.strptime(day, "%Y-%m-%d").replace(tzinfo=datetime.timezone.utc)
    return int(d.timestamp()) + 86399


# The point of a row of the other distributions (aZ, 17.12.2026 00:34, on the question of
# docs/distro-patches-issues-261208.md of azsupport/azsupport: «как экономнее и лучше тебе
# понятно»): the last record reviewed, not a day - a commit of a git tree, an advisory or a
# version of an archive, an entry, or the time of a record where the source dates its records
# itself; the next check lists what came after it. A day ("after" the end of it, the points
# until 17.12.2026) lost the records of the day that came after its review (python312 of
# openSUSE, 25.11.2026). A day is still read, as the last record before its start (the records
# of the day are listed again: rather twice than lost), and such a row is printed with the
# point of its day, "point" lines at the end of the log, for its conversion.
DAY = re.compile(r"\d{4}-\d{2}-\d{2}")
TIME_POINT = re.compile(r"(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2})(\.\d{1,9})?Z")
POINTS = []        # (row, its day, the point of the day) of the rows still dated


def is_day(p):
    return bool(DAY.fullmatch(p or ""))


def day_start(day):
    """The Unix time of the start of a day (YYYY-MM-DD) in UTC."""
    return day_end(day) - 86399


def point_of(row, point, eff):
    """The point a row is read from: eff, the point of the day, for a row still dated (recorded
    for its conversion; none found: the day), its own point otherwise."""
    if not is_day(point):
        return point
    if eff:
        POINTS.append((row, point, eff))
    return eff or point


def norm_time(text):
    """A time of a source (2026-12-11T09:41:32.123456+00:00, 2026-12-11T15:03:22.123Z,
    2026-12-11T15:15:10, a day) as a point of time: its digits, in UTC, ending in Z."""
    t = (text or "").strip()
    if is_day(t):
        return t + "T00:00:00Z"
    if TIME_POINT.fullmatch(t):
        return t
    try:
        d = datetime.datetime.fromisoformat(t.replace("Z", "+00:00"))
    except ValueError:
        return ""
    if d.tzinfo is None:
        d = d.replace(tzinfo=datetime.timezone.utc)
    d = d.astimezone(datetime.timezone.utc)
    return d.strftime("%Y-%m-%dT%H:%M:%S") + (".%06d" % d.microsecond if d.microsecond else "") + "Z"


def time_key(point):
    """A sort key of a point of time (norm_time) or a day (its start); None for anything else."""
    m = TIME_POINT.fullmatch(norm_time(point))
    if not m:
        return None
    return (m.group(1), int(((m.group(2) or ".")[1:] + "000000000")[:9]))


def commit_object(body):
    """(parents, committer time, message) of the bytes of a commit object."""
    head, _, msg = body.partition(b"\n\n")
    parents, ctime = [], 0
    for line in head.split(b"\n"):
        if line.startswith(b"parent "):
            parents.append(line[7:].decode())
        elif line.startswith(b"committer "):
            try:
                ctime = int(line.rsplit(b" ", 2)[1])
            except (IndexError, ValueError):
                pass
    return parents, ctime, msg.decode("utf-8", "replace")


class GitTree:
    """Branches of a GitHub repository read with git: their history as commits only
    (--filter=tree:0) of the days the rows need (--shallow-since), read without the grafts
    of its shallow borders; and, in a second clone, the trees (no file contents) of the
    commits compared, each fetched alone (--depth=1). A commit "landed" on a branch when
    the first-parent chain of the branch took it: as a commit of its own, or brought by
    a merge (the merge is made when it lands; the commits of a pull request keep their own,
    older dates). A merge whose other parent is older than the days fetched is a shallow
    border of the history, and the server sends nothing behind it: such a cut of the
    first-parent chain is mended by fetching its first parent with the same days."""

    def __init__(self, workdir, repo):
        self.repo = repo
        self.url = "https://github.com/%s.git" % repo
        base = os.path.join(workdir, "trees", repo.replace("/", "__"))
        self.git, self.trees = base + ".git", base + ".trees.git"
        for d in (self.git, self.trees):
            if not os.path.isdir(d):
                os.makedirs(os.path.dirname(d), exist_ok=True)
                self.cmd(["init", "-q", "--bare", d], cwd=None)
        self.info, self.have_trees, self.since = {}, set(), {}

    def cmd(self, args, cwd="", data=None, timeout=GIT_TIMEOUT):
        """git <args> in the clone of the commits (cwd: another one, None: none); its
        output, RuntimeError on failure. Only fetch may fetch objects."""
        try:
            p = subprocess.run(["git"] + args, cwd=self.git if cwd == "" else cwd, input=data, capture_output=True,
                               env=GIT_ENV if args[0] == "fetch" else GIT_LOCAL_ENV, timeout=timeout)
        except subprocess.TimeoutExpired:
            raise RuntimeError("git %s: no answer in %d s" % (args[0], timeout))
        if p.returncode:
            raise RuntimeError("git %s: %s" % (args[0], p.stderr.decode("utf-8", "replace").strip()[-300:]))
        return p.stdout

    def fetch_history(self, ref, since):
        """The commits of ref dated on or after the day since (commits only); ref alone
        when it is older (nothing selected: "error processing shallow info")."""
        try:
            self.cmd(["fetch", "-q", "--no-tags", "--filter=tree:0", "--shallow-since=" + since, self.url, ref])
        except RuntimeError as e:
            if "shallow" not in str(e).lower():
                raise
            self.cmd(["fetch", "-q", "--no-tags", "--filter=tree:0", "--depth=1", self.url, ref])

    def fetch(self, branch, since):
        self.since[branch] = since
        self.fetch_history("+refs/heads/%s:refs/heads/%s" % (branch, branch), since)

    def commits(self):
        """{sha: (parents, committer time, message)} of every commit of the clone, as
        their objects have them (a shallow border keeps its parents here)."""
        out = self.cmd(["cat-file", "--batch-all-objects", "--unordered",
                        "--batch-check=%(objectname) %(objecttype)"]).decode()
        shas = [l.split()[0] for l in out.splitlines() if l.endswith(" commit") and l.split()[0] not in self.info]
        data = self.cmd(["cat-file", "--batch"], data=("\n".join(shas) + "\n").encode()) if shas else b""
        i = 0
        while i < len(data):
            nl = data.index(b"\n", i)
            head = data[i:nl].split()
            size = int(head[2])
            self.info[head[0].decode()] = commit_object(data[nl + 1:nl + 1 + size])
            i = nl + 1 + size + 1
        return self.info

    def point_times(self, points):
        """{commit: committer time} of the points of rows that are full commit ids (40 hex
        digits; an abbreviated one is looked for in the history fetched), fetched alone, commits
        only, into a clone of their own; None for one the server has not."""
        want = sorted({p for p in points if re.fullmatch(r"[0-9a-f]{40}", p)})
        out = {}
        if not want:
            return out
        d = self.git[:-len(".git")] + ".points.git"
        if not os.path.isdir(d):
            self.cmd(["init", "-q", "--bare", d], cwd=None)
        fetch = ["fetch", "-q", "--no-tags", "--filter=tree:0", "--depth=1", self.url]
        try:
            self.cmd(fetch[:-1] + ["--stdin", self.url], cwd=d, data=("\n".join(want) + "\n").encode())
        except RuntimeError:
            for p in want:  # one the server has not fails the fetch of all of them: each alone
                try:
                    self.cmd(fetch + [p], cwd=d)
                except RuntimeError:
                    out[p] = None
        for p in want:
            if p not in out:
                out[p] = commit_object(self.cmd(["cat-file", "commit", p], cwd=d))[1]
        return out

    def resolve(self, point):
        """The full id of a commit of the history fetched (an abbreviated one too); None."""
        out = subprocess.run(["git", "rev-parse", "--verify", "-q", "%s^{commit}" % point], cwd=self.git,
                             capture_output=True, text=True, env=GIT_LOCAL_ENV)
        return out.stdout.strip() or None

    def tip(self, branch):
        out = subprocess.run(["git", "rev-parse", "--verify", "-q", "refs/heads/%s^{commit}" % branch],
                             cwd=self.git, capture_output=True, text=True, env=GIT_LOCAL_ENV)
        return out.stdout.strip() or None

    def landed(self, branch, end, stop=None):
        """The commits that landed on branch after the commit stop (its full id), else after
        end (a Unix time): (landings, newest first; {landing: the commits it brought};
        whether the history reaches the commits of before them; the commit below the
        landings, None when not fetched; whether stop is on the first-parent chain). The
        first-parent chain is walked back from the tip to stop, else (no stop, or stop not on
        the chain: the landings after its time) until TREE_RUN commits in a row are dated at
        or before end (a commit pushed days after it was made does not end the walk), a cut of
        it mended."""
        tip = self.tip(branch)
        if not tip:
            raise RuntimeError("no branch %s" % branch)
        repaired = 0
        while True:
            info = self.commits()
            chain, c, old, missing, found = [], tip, 0, None, False
            while c:
                if c == stop:
                    found = True
                    break
                ci = info.get(c)
                if ci is None:
                    missing = c
                    break
                chain.append(c)
                if ci[1] > end:
                    old = 0
                else:
                    old += 1
                    if old >= TREE_RUN and not stop:
                        break
                c = ci[0][0] if ci[0] else None
            # a cut, not the start of the days fetched: the chain stops at a commit of
            # less than half of those days before the date
            if (missing and not found and (stop or old < TREE_RUN) and repaired < TREE_REPAIR and chain
                    and info[chain[-1]][1] > end - TREE_MARGIN * 86400 // 2):
                self.fetch_history("+%s:refs/fetched/%s" % (missing, missing), self.since[branch])
                repaired += 1
                continue
            break
        if repaired:
            log("%s %s: the first-parent chain mended %d time%s" % (self.repo, branch, repaired,
                                                                    "" if repaired == 1 else "s"))
        if found:
            landings, base, complete = chain, stop, True
        else:
            if stop:
                warn("%s %s: %s is not on the first-parent chain of the branch: the landings after its time" % (
                    self.repo, branch, stop[:12]))
            n = max([i + 1 for i, c in enumerate(chain) if info[c][1] > end] or [0])
            landings, base = chain[:n], chain[n] if n < len(chain) else None
            complete = base is not None or not missing
        if not complete:
            warn("%s %s: the history before %s was not fetched: the commits that landed before it are not "
                 "listed" % (self.repo, branch, chain[-1][:12] if chain else tip[:12]))
        # the commits of each landing: those it reaches that the landings before it do not
        seen, todo = set(), [base] if base else []
        while todo:
            c = todo.pop()
            if c in seen or c not in info:
                continue
            seen.add(c)
            todo.extend(info[c][0])
        brought = {}
        for land in reversed(landings):
            new, todo = [], [land]
            while todo:
                c = todo.pop()
                if c in seen or c not in info:
                    continue
                seen.add(c)
                new.append(c)
                todo.extend(info[c][0])
            brought[land] = new
        return landings, brought, complete, base, found

    def fetch_trees(self, shas):
        """The trees of these commits into the second clone, each commit alone."""
        want = sorted({c for c in shas if c and c not in self.have_trees})
        for i in range(0, len(want), TREE_BATCH):
            part = want[i:i + TREE_BATCH]
            self.cmd(["fetch", "-q", "--no-tags", "--filter=blob:none", "--depth=1", "--stdin", self.url],
                     cwd=self.trees, data=("\n".join(part) + "\n").encode())
            self.have_trees |= set(part)

    def touched(self, pairs, paths):
        """{commit: the paths of paths (directories or files) that it changes against the
        commit given with it}, for the pairs (commit, parent)."""
        out = {}
        pairs = [(c, p) for c, p in pairs if c and p]
        if not pairs or not paths:
            return out
        self.fetch_trees([x for pair in pairs for x in pair])
        data = "".join("%s %s\n" % (c, p) for c, p in pairs).encode()
        text = self.cmd(["diff-tree", "--stdin", "-r", "--name-only", "--no-renames", "--"] + sorted(paths),
                        cwd=self.trees, data=data).decode("utf-8", "replace")
        cur = None
        for line in text.splitlines():
            if re.fullmatch(r"[0-9a-f]{40}( [0-9a-f]{40})*", line):
                cur = line[:40]
                continue
            if cur is None or not line:
                continue
            for p in paths:
                if line == p or line.startswith(p + "/"):
                    out.setdefault(cur, set()).add(p)
        return out

    def missing_paths(self, branch, paths):
        """The paths of paths that the tip of branch has not."""
        tip = self.tip(branch)
        self.fetch_trees([tip])
        out = self.cmd(["ls-tree", "-z", tip, "--"] + sorted(paths), cwd=self.trees).decode("utf-8", "replace")
        have = {e.split("\t", 1)[1] for e in out.split("\0") if "\t" in e}
        return set(paths) - have


def commit_title(msg):
    """The first line of a commit message; of a merge of a pull request with its title."""
    lines = [l.strip() for l in msg.splitlines()]
    first = lines[0] if lines else ""
    if first.startswith("Merge pull request #"):
        rest = next((l for l in lines[1:] if l), "")
        if rest:
            first += ": " + rest
    return first.replace("|", "\\|")


def check_trees(workdir):
    """The rows of the trees of other distributions (TREES: "gentoo <dir> <date> <ours>",
    "openbsd", "nixos", "macports", "homebrew", "alpine", "void", "pkgsrc", <dir> with
    "@<branch>" for another branch than the default one) and the rows
    "tree <owner>/<repo>@<branch> <path> <point> <ours>" of upstream.conf: the commits that
    landed on the branch after <point>, a commit of it (a day: the last commit before its
    start), and change <dir> or <path> (a directory or a file), the fixes these trees carry.
    Read with git (GitTree), not the API of GitHub: one fetch per branch and only of the days
    needed (from the oldest point on), whatever the number of rows."""
    findings, checked = [], set()
    rows = tree_rows()
    by_repo = {}
    for t in rows:
        by_repo.setdefault(t["repo"], {}).setdefault(t["branch"], []).append(t)

    def tree_repo(repo):
        """The rows of one repository, its branches one after the other (they share its clones): a worker of
        prefetch(), the repositories POLL_WORKERS at a time."""
        return tree_branches(workdir, repo, by_repo[repo])

    prefetch(tree_repo, [(repo,) for repo in sorted(by_repo)])
    for repo in sorted(by_repo):
        more, chk = prefetched(tree_repo, repo)
        findings += more
        checked |= chk
    return findings, checked


def tree_branches(workdir, repo, branches):
    """(findings, checked) of the rows of the branches of one repository (check_trees)."""
    findings, checked = [], set()
    try:
        g = GitTree(workdir, repo)
    except RuntimeError as e:
        warn("%s: %s" % (repo, e))
        return findings, checked
    for branch, trs in sorted(branches.items()):
        started = time.time()
        try:
            # the history from the oldest point on: the start of the day of a dated row, the time
            # of the commit of the others (fetched alone first)
            times = g.point_times([t["point"] for t in trs if not is_day(t["point"])])
            starts = [day_start(t["point"]) for t in trs if is_day(t["point"])] + [x for x in times.values() if x]
            since = (datetime.datetime.fromtimestamp(min(starts or [time.time()]), datetime.timezone.utc).date()
                     - datetime.timedelta(days=TREE_MARGIN)).isoformat()
            g.fetch(branch, since)
            gone = g.missing_paths(branch, sorted({t["path"] for t in trs}))
            for point in sorted({t["point"] for t in trs}):
                pts = [t for t in trs if t["point"] == point]
                if is_day(point):
                    landings, brought, complete, base, on = g.landed(branch, day_start(point) - 1)
                    findings += tree_findings(g, branch, pts, landings, brought, complete, gone, base, True)
                    continue
                full = point if len(point) == 40 else g.resolve(point)
                when = times.get(full) if full in times else None
                if full and when is None and full not in times:
                    when = commit_object(g.cmd(["cat-file", "commit", full]))[1]
                if not full or when is None:
                    findings += tree_findings(g, branch, pts, [], {}, True, gone, None, False, missing=point)
                    continue
                landings, brought, complete, base, on = g.landed(branch, when, stop=full)
                findings += tree_findings(g, branch, pts, landings, brought, complete, gone, full, on)
            log("%s %s: %d rows (%.0f s)" % (repo, branch, len(trs), time.time() - started))
        except (RuntimeError, OSError, ValueError) as e:  # the source is down: leave its issues alone
            warn("%s %s: %s" % (repo, branch, e))
            continue
        checked |= {"%s:%s:" % (t["kind"], t["label"]) for t in trs}
    return findings, checked


def tree_findings(g, branch, rows, landings, brought, complete, gone, base, on, missing=None):
    """The findings of the rows of one branch and point: the landings after base (the commit
    of the point, or the last one before the start of its day) that change their paths, each
    with the commits it brought that do; a path the branch has not; a point not found (missing).
    on: whether base is on the first-parent chain (False: the landings after its time)."""
    info = g.commits()
    paths = sorted({t["path"] for t in rows})
    hit = g.touched([(c, info[c][0][0]) for c in landings if info[c][0]], paths)
    # the commits a merge brought, against their first parents (fetched alone, so even
    # the old commit a pull request started from); merges among them do not count
    pairs = [(c, info[c][0][0]) for land in landings if land in hit for c in brought.get(land, ())
             if c != land and len(info[c][0]) == 1]
    inner = g.touched(pairs, paths)
    findings = []
    for t in rows:
        p = t["path"]
        eff = point_of(t["row"], t["point"], base) if is_day(t["point"]) else t["point"]
        pshow = (eff[:12] if eff and not is_day(eff) else eff)
        if missing:
            findings.append({"key": "%s:%s:%s" % (t["kind"], t["label"], eff), "kind": "ports",
                             "title": "%s: %s, the point %s is not on %s" % (
                                 t["name"], t["path"] if t["kind"] == "tree" else t["label"], pshow, branch),
                             "body": "**The point `%s` of `%s` is not a commit of %s** (a typo, an abbreviated id "
                                     "older than the history fetched?): set it to the full id of the commit reviewed "
                                     "last." % (missing, t["row"], g.repo)})
            continue
        entries, n = [], 0
        for land in landings:
            if p not in hit.get(land, ()):
                continue
            mine = [c for c in brought.get(land, ()) if c != land and p in inner.get(c, ())]
            entries.append((land, mine))
            n += len(mine) or 1
        if not entries and p not in gone:
            continue
        repo, link = g.repo, "https://github.com/%s/commit/%%s" % g.repo
        what = ours(t["what"])
        lines = []
        if entries:
            lines += ["Commits of [%s](https://github.com/%s/tree/%s/%s) (`%s`) to `%s` that landed after `%s`%s "
                      "(newest first), for %s:" % (repo, repo, branch, p, branch, p, pshow,
                                                    " (the last commit before %s, the day of the row)" % t["point"]
                                                    if is_day(t["point"]) else "", what), ""]
            if not on and not is_day(t["point"]):
                lines += ["`%s` is not on the first-parent chain of `%s`: the commits that landed after its "
                          "time." % (pshow, branch), ""]
            shown = 0
            for land, mine in entries:
                if shown >= TREE_LIST:
                    lines.append("- ... and %d more" % (n - shown))
                    break
                lines.append("- [`%s`](%s) %s %s" % (land[:12], link % land, time.strftime(
                    "%Y-%m-%d", time.gmtime(info[land][1])), commit_title(info[land][2])))
                shown += 0 if mine else 1
                for c in mine:
                    if shown >= TREE_LIST:
                        lines.append("    - ... and %d more" % (n - shown))
                        break
                    lines.append("    - [`%s`](%s) %s %s" % (c[:12], link % c, time.strftime(
                        "%Y-%m-%d", time.gmtime(info[c][1])), commit_title(info[c][2])))
                    shown += 1
            lines.append("")
            if any(mine for _land, mine in entries):
                lines += ["Under a merge: the commits it brought that change `%s`, with their own dates (they "
                          "landed with the merge)." % p, ""]
            if not complete:
                lines += ["The history fetched does not reach back to `%s`: landings before it are not listed."
                          % pshow, ""]
        if p in gone:
            lines += ["**`%s` is not on `%s` of %s**: moved, removed or misspelt? Set the row to its new place "
                      "or take it out." % (p, branch, repo), ""]
        nxt = entries[0][0] if entries else None
        lines.append("After the review: what %s needs (a fix it lacks) into its patches, then set the point of `%s` "
                     "in `freebsd/upstream.conf` to %s; the next check closes this issue."
                     % (what, t["row"], "`%s` (the newest commit listed)" % nxt if nxt else "a commit of the branch"))
        body = "\n".join(lines)
        if len(body) > BODY_LIMIT:
            body = body[:BODY_LIMIT] + "\n\n... (cut)"
        title = "%s: %s, " % (t["name"], t["path"] if t["kind"] == "tree" else t["label"])
        title += ("%d commit%s after %s" % (n, "" if n == 1 else "s", pshow)) if entries else "not on %s" % branch
        findings.append({"key": "%s:%s:%s" % (t["kind"], t["label"], eff),
                         "legacy": "%s:%s:%s" % (t["kind"], t["label"], t["point"]),
                         "point": (t["row"], t["point"], nxt),
                         "kind": "release" if t["what"].startswith("freebsd/") else "ports",
                         "title": title, "body": body})
    return findings


def repo_tags(repo):
    """{commit: [tag, ...]} of the tags of a repository on GitHub: one git ls-remote (an annotated tag by the
    commit it peels to, its line "^{}"). RuntimeError when they cannot be read."""
    try:
        p = subprocess.run(["git", "ls-remote", "--tags", "https://github.com/%s.git" % repo], capture_output=True,
                           text=True, env=GIT_ENV, timeout=GIT_TIMEOUT)
    except subprocess.TimeoutExpired:
        raise RuntimeError("git ls-remote: no answer in %d s" % GIT_TIMEOUT)
    if p.returncode:
        raise RuntimeError("git ls-remote: %s" % p.stderr.strip()[-300:])
    direct, peeled = {}, {}
    for line in p.stdout.splitlines():
        sha, _, ref = line.partition("\t")
        if not ref.startswith("refs/tags/"):
            continue
        name = ref[len("refs/tags/"):]
        if name.endswith("^{}"):
            peeled[name[:-3]] = sha
        else:
            direct[name] = sha
    out = {}
    for name in sorted(direct):
        out.setdefault(peeled.get(name, direct[name]), []).append(name)
    return out


TITLE_LIMIT = 250  # GitHub takes an issue title of 256 characters at most


def tags_title(title, tags):
    """The title of a finding of a github row with the tags of its commits (oldest first): ", tags v2.4.0,
    v2.4.1"; too many for the title: the number of them and the newest that fit."""
    if not tags:
        return title
    full = "%s, tag%s %s" % (title, "" if len(tags) == 1 else "s", ", ".join(tags))
    if len(full) <= TITLE_LIMIT:
        return full
    for k in range(len(tags) - 1, 0, -1):
        short = "%s, %d tags, the newest: %s" % (title, len(tags), ", ".join(tags[-k:]))
        if len(short) <= TITLE_LIMIT:
            return short
    return ("%s, %d tags" % (title, len(tags)))[:TITLE_LIMIT]


def github_commits(path):
    """(compare, its commits, how many) of a compare of the REST API of GitHub (repos/<repo>/compare/<base>...
    <branch>); more commits than the compare gives at once (250, the newest): read page by page."""
    cmp = github_json(path)
    commits = cmp.get("commits") or []
    n = cmp.get("ahead_by", len(commits))
    if n > len(commits):
        commits = []
        for page in range(1, 101):
            more = github_json("%s?per_page=100&page=%d" % (path, page)).get("commits") or []
            commits += more
            if len(more) < 100 or len(commits) >= n:
                break
    return cmp, commits, n


def check_github():
    """The rows "github <owner>/<repo>@<branch> <commit> <ours>" of upstream.conf: the
    commits of a branch of an upstream on GitHub after <commit>, the last one reviewed,
    for a port of ours ahead of its FreeBSD port (3proxy: the fixes of its LTS branch
    after the release we build). A commit a tag of the upstream points to (a release)
    is marked with it, and the title names those tags (aZ, 08.12.2026 17:28, on
    lexiforest/curl-impersonate: «И почему курл-имперсонате ты новый релиз не увидел?»:
    its issue said "12 commits after 4fd3c5b995a8", without the tags v2.4.0, v2.4.1,
    v2.4.2 among them); the key of the finding stays, so its issue is updated. The tags:
    one git ls-remote a repository; when they cannot be read, the issue is left as it is.
    More commits than the compare gives at once (250, the newest): read page by page."""
    findings, checked, tags_of = [], set(), {}
    rows = []
    for r in conf("upstream.conf"):
        if r[0] != "github" or len(r) < 4:
            continue
        src, base, what = r[1], r[2], r[3]
        repo, _, branch = src.partition("@")
        branch = branch or "master"
        rows.append((src, base, what, repo, branch,
                     "repos/%s/compare/%s...%s" % (repo, base, urllib.parse.quote(branch, safe=""))))
    # the compares POLL_WORKERS at a time, then the tags of the repositories that have commits to list
    prefetch(github_commits, [(path,) for *_r, path in rows])

    def has_commits(path):
        done, value, _out = _PREFETCHED.get(("github_commits", (path,)), (False, None, []))
        return done and bool(value[1])

    prefetch(repo_tags, [(repo,) for _s, _b, _w, repo, _br, path in rows if has_commits(path)])
    for src, base, what, repo, branch, path in rows:
        try:
            cmp, commits, n = prefetched(github_commits, path)
            if commits and repo not in tags_of:
                tags_of[repo] = prefetched(repo_tags, repo)
        except Exception as e:  # noqa: BLE001 - the source is down: leave its issue alone
            warn("%s %s: %s" % (repo, branch, e))
            continue
        checked.add("github:%s:" % src)
        if not commits and cmp.get("status") in ("identical", "behind"):
            continue
        tagged = tags_of.get(repo, {})
        lines = ["Commits of the branch [`%s`](https://github.com/%s/commits/%s) of %s after `%s` (oldest first), "
                 "for %s:" % (branch, repo, branch, repo, base, ours(what)), ""]
        if cmp.get("status") == "diverged":
            lines += ["The branch no longer has `%s` (rewritten): review it whole." % base, ""]
        tags = [t for c in commits for t in tagged.get(c["sha"], [])]
        if tags:
            lines += ["Tags of the upstream among them (its releases: what a release row or its port is to take): %s." %
                      ", ".join("[`%s`](https://github.com/%s/releases/tag/%s)" % (t, repo, urllib.parse.quote(t))
                                for t in tags), ""]
        for c in commits:
            msg = (c["commit"]["message"].splitlines() or [""])[0].replace("|", "\\|")
            at = tagged.get(c["sha"], [])
            lines.append("- [`%s`](https://github.com/%s/commit/%s) %s %s%s" % (
                c["sha"][:12], repo, c["sha"], c["commit"]["committer"]["date"][:10],
                "**tag%s %s** " % ("" if len(at) == 1 else "s", ", ".join(at)) if at else "", msg))
        lines += ["", "After the review: what %s needs (a fix it lacks) into its patches, then set the commit of "
                      "`github %s` in `freebsd/upstream.conf` to the newest one reviewed; the next check closes "
                      "this issue." % (ours(what), src)]
        body = "\n".join(lines)
        if len(body) > BODY_LIMIT:
            body = body[:BODY_LIMIT] + "\n\n... (cut: the commits on the branch, the tags above)"
        findings.append({"key": "github:%s:%s" % (src, base), "kind": "ports",
                         "title": tags_title("%s %s: %d commit%s after %s" % (repo, branch, n, "" if n == 1 else "s",
                                                                             base[:12]), tags),
                         "body": body})
    return findings, checked


def check_pulls():
    """The rows "pull <owner>/<repo> <number> <commit> <ours>" of upstream.conf: a pull
    request of an upstream on GitHub whose commits <ours> carries as patches before the
    upstream has them (the open pull requests of nginx in www/nginx), <commit> its
    head when they were taken. A finding when the head is another commit (commits
    added, a rebase), and when the pull request is merged or closed."""
    findings, checked, all_read = [], set(), True
    for r in conf("upstream.conf"):
        if r[0] != "pull" or len(r) < 5:
            continue
        repo, num, base, what = r[1], r[2], r[3], r[4]
        try:
            pr = github_json("repos/%s/pulls/%s" % (repo, num))
        except Exception as e:  # noqa: BLE001 - the source is down: leave its issue alone
            warn("%s #%s: %s" % (repo, num, e))
            all_read = False
            continue
        checked.add("pull:%s:%s:" % (repo, num))
        head = (pr.get("head") or {}).get("sha") or ""
        state = "merged" if pr.get("merged") or pr.get("merged_at") else (pr.get("state") or "unknown")
        moved = not head or not head.startswith(base)
        if state == "open" and not moved:
            continue
        url = "https://github.com/%s/pull/%s" % (repo, num)
        lines = ["The pull request [#%s](%s) of %s, \"%s\", whose commits %s carries as patches (its head "
                 "`%s` when they were taken):" % (num, url, repo, (pr.get("title") or "").replace("|", "\\|"),
                                                 ours(what), base), ""]
        what_now = []
        if state == "merged":
            what_now.append("merged")
            lines.append("- merged %s%s: the patches of %s go when it is at a release that has them." % (
                (pr.get("merged_at") or "")[:10],
                ", as `%s`" % pr["merge_commit_sha"][:12] if pr.get("merge_commit_sha") else "", ours(what)))
        elif state != "open":
            what_now.append(state)
            lines.append("- %s %s without a merge: why (refused, replaced by another fix, committed by hand) is "
                         "in its conversation." % (state, (pr.get("closed_at") or "")[:10]))
        if moved:
            what_now.append("its head moved")
            lines.append("- its head is `%s` now ([the changes since `%s`](https://github.com/%s/compare/%s...%s), "
                         "[its commits](%s/commits)): compare them with the patches of %s." % (
                             head[:12] or "?", base[:12], repo, base, head, url, ours(what)))
        lines += ["", "After the review: for a head that moved, set the commit of `pull %s %s` in "
                      "`freebsd/upstream.conf` to it; for a pull request merged or closed, remove the row when its "
                      "patches are out of %s, or stay as ours; the next check closes this issue." % (
                          repo, num, ours(what))]
        findings.append({"key": "pull:%s:%s:%s:%s" % (repo, num, head[:12], state), "kind": "ports",
                         "title": "%s #%s: %s" % (repo, num, ", ".join(what_now)), "body": "\n".join(lines)})
    if all_read:
        checked.add("pull:")  # also the issue of a row that is no longer there
    return findings, checked


def row_series(pattern, line):
    """The series of a release row whose pattern has a group "patch" (the patches of bash 5.3 in their
    listing, bash53-021: 5.3.21): its line; None for the others."""
    try:
        return line if pattern and "patch" in re.compile(pattern).groupindex else None
    except re.error:
        return None  # deps_versions says why


def release_line(v, depth):
    """The first <depth> numbers of a version: its line."""
    return ".".join(v.split(".")[:depth])


def check_release_rows():
    """The rows "release <name> <version> <source> <pattern> <ours>" of upstream.conf: the
    final releases of an upstream no FreeBSD port or bundle follows for a port of ours
    (Manticore Search has no FreeBSD port; it fixes no older line, a release is a tag of
    its master), from the tags of its git repository, the names of a download listing
    (a source ending in "/"), the tags of an image of Docker Hub (docker://<namespace>/<image>:
    YouTrack Server of JetBrains, only an image since 2025.2), the text of a page (text:<url>:
    the news of ionCube, the latest release of a distribution of CPAN) or the releases of a project
    of PyPI (pypi:<project>), as deps_versions() reads them. <pattern>: a regular
    expression the whole tag or file name matches, its group 1 the version (a group "level": a
    patch level after it, sudo 1.9.17p2 as 1.9.17.2; a group "patch": the patch of the line of
    the row, bash53-021 as 5.3.21); "-": the tag
    itself (v1.2.3 too); a pattern of one line alone keeps a row to it. <version>: ours,
    "<line>:<version>" when its line is more than its first number (1.31:1.31.9), "*:" for
    an upstream whose every release is of one line (yt-dlp, a date). <ours>: the ports,
    separated by commas. An issue for a newer release of the line of ours, and, for the
    row of the newest version of a name, one for a newer line (a row of an older line,
    kept on purpose, asks for its own line alone)."""
    findings, checked = [], set()
    rows = []
    for r in conf("upstream.conf"):
        if r[0] != "release" or len(r) < 6:
            continue
        name, ver, source, pattern, what = r[1], r[2], r[3], r[4], r[5]
        line, _, version = ver.rpartition(":")
        if not line:
            line = version.split(".")[0]
        if not vkey(version):
            warn("release %s: %s is not a version" % (name, version))
            continue
        rows.append((name, line, version, source, None if pattern == "-" else pattern, what.split(",")))
    newest = {}
    for name, _line, version, *_rest in rows:
        if name not in newest or vkey(version) > vkey(newest[name]):
            newest[name] = version
    cache = {}
    # the sources POLL_WORKERS at a time; the rows below in their order, as before
    prefetch(deps_versions, [(source, pattern, row_series(pattern, line))
                             for _n, line, _v, source, pattern, _w in rows])
    for name, line, version, source, pattern, what in rows:
        series = row_series(pattern, line)
        if (source, pattern, series) not in cache:
            try:
                cache[(source, pattern, series)] = prefetched(deps_versions, source, pattern, series)
            except Exception as e:  # noqa: BLE001 - the source is down: leave its issues alone
                warn("release %s: no releases from %s: %s" % (name, source, e))
                cache[(source, pattern, series)] = None
        found = cache[(source, pattern, series)]
        if found is None:
            continue
        if not found:
            warn("release %s: nothing in %s matches %s" % (name, source, pattern or "a version tag"))
            continue
        depth = 4 if line == "*" else len(line.split("."))
        mine = ", ".join(ours(w) for w in what)
        checked.add("release:row:%s:%s:" % (name, line))
        base = None
        if not source.endswith("/") and "github.com/" in source:
            base = re.sub(r"\.git$", "", source.rstrip("/"))
        hub = None
        if source.startswith("docker://"):
            image = source[len("docker://"):]
            hub = "https://hub.docker.com/_/%s" % image[len("library/"):] if image.startswith("library/") \
                else "https://hub.docker.com/r/%s" % image

        def link(v):
            if base:
                return "[`%s`](%s/releases/tag/%s)" % (found[v], base, found[v])
            if source.startswith("pypi:"):
                return "[`%s`](https://pypi.org/project/%s/%s/)" % (found[v], source[len("pypi:"):], found[v])
            if hub:
                return "[`%s`](%s/tags?name=%s)" % (found[v], hub, found[v])
            return "`%s`" % found[v]

        def compare(v):
            if base and version in found:
                return " ([changes since %s](%s/compare/%s...%s))" % (version, base, found[version], found[v])
            return ""

        later = sorted((v for v in found if (line == "*" or release_line(v, depth) == line)
                        and vkey(v) > vkey(version)), key=vkey, reverse=True)
        # the result of every row in the log, so that a row read without news is seen as read
        same = [v for v in found if line == "*" or release_line(v, depth) == line]
        head = max(same, key=vkey) if same else None
        if later:
            log("release %s: newest %s > ours %s (%s): an issue" % (name, later[0], version, mine))
        elif head and vkey(head) == vkey(version):
            log("release %s: newest %s = ours (%s)" % (name, version, mine))
        else:
            log("release %s: ours %s, newest of the line %s: %s (%s)" % (name, version, line, head or "none", mine))
        if later:
            v = later[0]
            lines = ["Releases %sof **%s** after ours (%s, %s), newest first, of %s:" % (
                "" if line == "*" else "of the line %s " % line, name, version, mine, source), ""]
            lines += ["- %s%s" % (link(x), compare(x) if x == v else "") for x in later]
            lines += ["", "After the review: the port%s to %s (distinfo, patches, what the dependencies are "
                          "now), then the version of `release %s` in `freebsd/upstream.conf`; the next check "
                          "closes this issue." % ("s" if len(what) > 1 else "", v, name)]
            findings.append({"key": "release:row:%s:%s:%s" % (name, line, v), "kind": "release",
                             "title": "%s %s is out (ours: %s)" % (name, v, version),
                             "body": "\n".join(lines)})
        if version != newest[name] or line == "*":
            continue
        checked.add("release:line:%s:" % name)
        lines_up = {}
        for v in found:
            if vkey(v) > vkey(version) and release_line(v, depth) != line \
                    and vkey(release_line(v, depth)) > vkey(line):
                lines_up.setdefault(release_line(v, depth), []).append(v)
        if lines_up:
            top = max(lines_up, key=vkey)
            vs = sorted(lines_up[top], key=vkey, reverse=True)
            body = ["**%s**: the line %s is out (%s), ours is %s (%s), of %s:" % (
                name, top, ", ".join(link(x) for x in vs[:5]), version, mine, source), ""]
            if len(lines_up) > 1:
                body += ["Lines after ours: %s." % ", ".join(sorted(lines_up, key=vkey)), ""]
            body += ["After the review (aZ decides when ours moves to a new line): a port of the line %s, or the "
                     "line of ours kept, then the version of `release %s` in `freebsd/upstream.conf`; the next "
                     "check closes this issue." % (top, name)]
            log("release %s: the line %s is out (%s), ours %s: an issue" % (name, top, vs[0], version))
            findings.append({"key": "release:line:%s:%s" % (name, top), "kind": "release",
                             "title": "%s: the line %s is out (%s; ours: %s)" % (name, top, vs[0], version),
                             "body": "\n".join(body)})
    return findings, checked


DISTGITS = {
    # kind of row: (clone URL, commit URL, name), %s the package (and the commit)
    "fedora": ("https://src.fedoraproject.org/rpms/%s.git", "https://src.fedoraproject.org/rpms/%s/c/%s",
               "Fedora"),
    "centos-stream": ("https://gitlab.com/redhat/centos-stream/rpms/%s.git",
                      "https://gitlab.com/redhat/centos-stream/rpms/%s/-/commit/%s", "CentOS Stream"),
    "almalinux": ("https://git.almalinux.org/rpms/%s.git", "https://git.almalinux.org/rpms/%s/commit/%s",
                  "AlmaLinux"),
}


# A rebuild (a mass rebuild of Fedora, one for a new Perl, Python or ICU, a bump of
# the release) that changes the spec file alone, or nothing (%autorelease), carries
# no fix: check_distgit leaves it out.
REBUILD_RE = re.compile(r"(?i)\brebuil(d|t)\b|\bmass.rebuild|\bbump(ed)? (the )?release")


def check_distgit(workdir):
    """The rows "fedora <package> <point> <ours> [<branches>]" (and "centos-stream",
    "almalinux") of upstream.conf: the commits of the dist-git repository of the
    package after <point>, on every branch or on those whose name <branches> (a
    regular expression) matches whole: the patches and backports of the RPM
    distributions (review of 12.11.2026: docs/distro-patches-fedora-rhel-2026-11-12.md
    of azsupport/azsupport). <point>: the heads the branches had at the review (one
    commit or more, comma-separated: those no other of them reaches), so that a commit
    is new when none of them reaches it, whatever its date and the branch it lands on
    (a day: the last commit of each branch before its start). The repository is cloned
    without its file contents (commits and trees only), once per run; merges and
    rebuilds (REBUILD_RE) are left out."""
    findings, checked = [], set()
    env = dict(os.environ, GIT_TERMINAL_PROMPT="0", GIT_ASKPASS="/bin/false")
    for r in conf("upstream.conf"):
        if r[0] not in DISTGITS or len(r) < 4:
            continue
        kind, pkg, date, what = r[0], r[1], r[2], r[3]
        url, commit_url, name = DISTGITS[kind]
        try:
            branch_re = re.compile(r[4]) if len(r) > 4 else None
        except re.error as e:
            warn("%s %s: branches %r: %s" % (name, pkg, r[4], e))
            continue
        repo = os.path.join(workdir, "distgit", kind, pkg + ".git")
        if not os.path.isdir(repo):
            os.makedirs(os.path.dirname(repo), exist_ok=True)
            p = subprocess.run(["git", "clone", "-q", "--bare", "--filter=blob:none", "--no-tags", url % pkg, repo],
                               capture_output=True, text=True, env=env)
            if p.returncode:
                # the source is down or the package is gone: leave its issue alone
                warn("%s %s: %s" % (name, pkg, p.stderr.strip()[-300:]))
                shutil.rmtree(repo, ignore_errors=True)
                continue
        try:
            heads = [h for h in run(["git", "for-each-ref", "--format=%(refname)", "refs/heads/"], cwd=repo).split()
                     if not branch_re or branch_re.fullmatch(h[len("refs/heads/"):])]
            if is_day(date):
                # the last commit of each branch before the start of the day (first parents)
                olds = [c for c in (run(["git", "rev-list", "-1", "--first-parent", "--until=%s" %
                                         datetime.datetime.fromtimestamp(day_start(date) - 1, datetime.timezone.utc)
                                         .strftime("%Y-%m-%dT%H:%M:%SZ"), h], cwd=repo).strip() for h in heads) if c]
                base = run(["git", "merge-base", "--independent"] + olds, cwd=repo).split() if olds else []
                gone = []
            else:
                base, gone = [], []
                for c in date.split(","):
                    full = run(["git", "rev-parse", "--verify", "-q", c + "^{commit}"], cwd=repo, check=False).strip()
                    (base if full else gone).append(full or c)
            nxt = ",".join(sorted(c[:12] for c in run(["git", "merge-base", "--independent"] + heads,
                                                       cwd=repo).split())) if heads else ""
        except RuntimeError as e:
            warn("%s %s: %s" % (name, pkg, e))
            continue
        point = point_of("%s %s" % (kind, pkg), date, ",".join(sorted(c[:12] for c in base)))
        # the names of the files each commit changes (trees only: no renames, which
        # would fetch the contents); merges left out, their commits are listed
        whole = not base and not is_day(date)
        p = subprocess.run(["git", "log", "--source", "--no-merges", "--no-renames", "--name-only",
                            "--format=%x01%H%x09%S%x09%cs%x09%s"] + (["-n", "30"] if whole else []) + heads +
                           (["--not"] + base if base else []),
                           cwd=repo, capture_output=True, text=True, env=env) if heads else None
        if p is None or p.returncode:
            warn("%s %s: %s" % (name, pkg, p.stderr.strip()[-300:] if p else "no branch %s" % (r[4] if len(r) > 4
                                                                                                 else "")))
            continue
        checked.add("%s:%s:" % (kind, pkg))
        commits, rebuilds = [], 0
        for record in p.stdout.split("\x01")[1:]:
            head, _, names = record.partition("\n")
            sha, source, day, subject = (head.split("\t", 3) + ["", "", ""])[:4]
            branch = source[len("refs/heads/"):] if source.startswith("refs/heads/") else source
            files = [f for f in names.splitlines() if f.strip()]
            if REBUILD_RE.search(subject) and all(f.endswith(".spec") for f in files):
                rebuilds += 1
                continue
            commits.append((sha, branch, day, subject))
        if not commits and not gone:
            continue
        lines = ["Commits of [%s rpms/%s](%s) after `%s`%s%s (newest first), for %s:" % (
            name, pkg, url[:-len(".git")] % pkg if url.endswith(".git") else url % pkg, point,
            " (the heads of the branches before %s, the day of the row)" % date if is_day(date) else "",
            " on the branches `%s`" % r[4] if len(r) > 4 else "", ours(what)), ""]
        if gone:
            lines[-1:-1] = ["**`%s` %s not in the repository** (a branch rewritten?): %s." % (
                ", ".join(gone), "is" if len(gone) == 1 else "are",
                "the commits after the rest of the point" if base else "its last commits, review it whole"), ""]
        for sha, branch, day, subject in commits[:60]:
            lines.append("- [`%s`](%s) %s `%s` %s" % (sha[:12], commit_url % (pkg, sha), day, branch,
                                                     subject.replace("|", "\\|")))
        if len(commits) > 60:
            lines.append("- ... and %d older ones" % (len(commits) - 60))
        if rebuilds:
            lines += ["", "Left out: %d rebuild%s that change%s the spec file alone." % (
                rebuilds, "" if rebuilds == 1 else "s", "s" if rebuilds == 1 else "")]
        lines += ["", "After the review: what %s needs (a fix it lacks) into its patches, then set the point of "
                      "`%s %s` in `freebsd/upstream.conf` to `%s` (the heads of the branches read); the next check "
                      "closes this issue." % (ours(what), kind, pkg, nxt)]
        findings.append({"key": "%s:%s:%s" % (kind, pkg, point), "legacy": "%s:%s:%s" % (kind, pkg, date),
                         "point": ("%s %s" % (kind, pkg), date, nxt),
                         "kind": "release" if what.startswith("freebsd/") else "ports",
                         "title": "%s: %s, %d commit%s after %s" % (name, pkg, len(commits),
                                                                   "" if len(commits) == 1 else "s",
                                                                   point if len(point) <= 40 else point[:12] + "..."),
                         "body": "\n".join(lines)})
    return findings, checked


DEFAULT_VERSIONS = "Mk/bsd.default-versions.mk"


def check_defaults():
    """The rows "default <variable> <value> <ours>" of upstream.conf: a default version
    of the ports tree (PYTHON_DEFAULT, PERL5_DEFAULT) in Mk/bsd.default-versions.mk of
    freebsd-ports main that is no longer <value>, the version of <ours>: the packages of
    the FreeBSD repository built after the switch (py3XX-*, p5-*) take the new version."""
    rows = [r for r in conf("upstream.conf") if r[0] == "default" and len(r) >= 4]
    if not rows:
        return [], set()
    try:
        text = http("https://raw.githubusercontent.com/freebsd/freebsd-ports/main/" + DEFAULT_VERSIONS)
    except Exception as e:  # noqa: BLE001 - the source is down: leave its issues alone
        warn("freebsd-ports %s: %s" % (DEFAULT_VERSIONS, e))
        return [], set()
    findings, checked, commits = [], set(), None
    for _kind, var, want, what in (r[:4] for r in rows):
        checked.add("default:%s:" % var)
        # the first assignment with ?= (PERL5_DEFAULT has another one, from bin/perl)
        m = re.search(r"^\s*%s\?=\s*(\S+)" % re.escape(var), text, re.M)
        have = m.group(1) if m else None
        if have == want:
            continue
        if commits is None:
            try:
                commits = github_json("repos/freebsd/freebsd-ports/commits?path=%s&sha=main&per_page=5"
                                      % DEFAULT_VERSIONS)
            except Exception as e:  # noqa: BLE001 - only the list of the commits is missing then
                warn("freebsd-ports %s: the commits: %s" % (DEFAULT_VERSIONS, e))
                commits = []
        link = "[`%s`](https://github.com/freebsd/freebsd-ports/blob/main/%s)" % (DEFAULT_VERSIONS, DEFAULT_VERSIONS)
        if have:
            lines = ["`%s` of %s of freebsd-ports main is `%s`, not `%s` as recorded for %s: the packages of "
                     "the FreeBSD repository built since then take `%s` (their dependencies and the version in "
                     "their names), not our `%s`." % (var, link, have, want, ours(what), have, want)]
        else:
            lines = ["%s of freebsd-ports main has no `%s?=` any more (recorded: `%s` for %s): see where the "
                     "default went." % (link, var, want, ours(what))]
        if commits:
            lines += ["", "The last commits of the file (newest first):", ""]
            for c in commits:
                msg = c["commit"]["message"].splitlines()[0].replace("|", "\\|")
                lines.append("- [`%s`](https://github.com/freebsd/freebsd-ports/commit/%s) %s %s" % (
                    c["sha"][:12], c["sha"], c["commit"]["committer"]["date"][:10], msg))
        lines += ["", "After aZ's decision (a port of the new version in azsupport/ports, under its FreeBSD name): "
                      "set the value of `default %s` in `freebsd/upstream.conf` to it; the next check closes this "
                      "issue." % var]
        findings.append({"key": "default:%s:%s" % (var, want), "kind": "ports",
                         "title": "freebsd-ports: %s is %s, not %s (%s)" % (var, have or "gone", want, what),
                         "body": "\n".join(lines)})
    return findings, checked


# the advisories of Debian (security team: DSA; LTS: DLA) and of Freexian's Extended LTS
# (ELA), as their security trackers keep them: one entry per advisory, with its
# packages, CVEs and the fixed versions per release
DEBIAN_LISTS = (
    ("https://salsa.debian.org/security-tracker-team/security-tracker/-/raw/master/data/DSA/list",
     "https://security-tracker.debian.org/tracker/%s"),
    ("https://salsa.debian.org/security-tracker-team/security-tracker/-/raw/master/data/DLA/list",
     "https://security-tracker.debian.org/tracker/%s"),
    ("https://salsa.debian.org/freexian-team/extended-lts/security-tracker/-/raw/master/data/ELA/list",
     "https://deb.freexian.com/extended-lts/tracker/%s"),
)
ADVISORY_HEAD = re.compile(r"^\[(\d{1,2}) (\w{3}) (\d{4})\] ((?:DSA|DLA|DTSA|ELA)-\d+(?:-\d+)?) (\S+)(?: - (.*))?$")
ADVISORY_FIX = re.compile(r"^\[(\S+)\] - (\S+) (\S+)")
ADVISORY_ID = re.compile(r"(DSA|DLA|DTSA|ELA)-(\d+)(?:-(\d+))?")
CHANGELOG_HEAD = re.compile(r"^(\S+) \(([^)]+)\) ([^;]+);.*urgency=(\S+)")


def dpkg_order(c):
    return 0 if c.isdigit() else (ord(c) if c.isalpha() else (-1 if c == "~" else ord(c) + 256))


def dpkg_part(a, b):
    """The comparison of dpkg of an upstream version or a revision: -1, 0, 1."""
    while a or b:
        na, nb = re.match(r"[^\d]*", a).group(), re.match(r"[^\d]*", b).group()
        for i in range(max(len(na), len(nb))):
            x = dpkg_order(na[i]) if i < len(na) else 0
            y = dpkg_order(nb[i]) if i < len(nb) else 0
            if x != y:
                return -1 if x < y else 1
        a, b = a[len(na):], b[len(nb):]
        da, db = re.match(r"\d*", a).group(), re.match(r"\d*", b).group()
        if int(da or 0) != int(db or 0):
            return -1 if int(da or 0) < int(db or 0) else 1
        a, b = a[len(da):], b[len(db):]
    return 0


def dpkg_cmp(a, b):
    """The comparison of two Debian versions ([epoch:]upstream[-revision]) as dpkg makes it: -1, 0, 1."""
    def split(v):
        e, _, rest = v.rpartition(":") if ":" in v else ("0", "", v)
        u, _, r = rest.rpartition("-") if "-" in rest else (rest, "", "")
        return int(e or 0), u, r
    ea, ua, ra = split(a)
    eb, ub, rb = split(b)
    if ea != eb:
        return -1 if ea < eb else 1
    return dpkg_part(ua, ub) or dpkg_part(ra, rb)


def debian_advisories():
    """{package: [advisory]} of the lists of DEBIAN_LISTS, newest first as the lists have them
    (each advisory with its list and place there, "pos"), and whether all of them were read."""
    by_pkg, complete = {}, True
    for url, link in DEBIAN_LISTS:
        try:
            text = http(url)
        except Exception as e:  # noqa: BLE001
            warn("%s: %s" % (url, e))
            complete = False
            continue
        cur, advs = None, []
        for line in text.splitlines():
            m = ADVISORY_HEAD.match(line)
            if m:
                try:
                    day = datetime.datetime.strptime(" ".join(m.group(1, 2, 3)), "%d %b %Y").date().isoformat()
                except ValueError:
                    cur = None
                    continue
                cur = {"date": day, "id": m.group(4), "title": "%s %s" % (m.group(5), m.group(6) or ""),
                       "url": link % m.group(4), "pkgs": {m.group(5)}, "cves": [], "fixed": [],
                       "list": m.group(4).split("-")[0], "pos": len(advs)}
                advs.append(cur)
                continue
            if cur is None:
                continue
            s = line.strip()
            if s.startswith("{"):
                cur["cves"] += s.strip("{}").split()
            f = ADVISORY_FIX.match(s)
            if f:
                cur["pkgs"].add(f.group(2))
                cur["fixed"].append("%s %s" % (f.group(1), f.group(3)))
        for a in advs:
            for pkg in a["pkgs"]:
                by_pkg.setdefault(pkg, []).append(a)
        if not advs:
            warn("%s: no advisory read (has the format changed?)" % url)
            complete = False
    return by_pkg, complete


def parse_changelog(text, after=None):
    """The entries of a Debian changelog dated after <after> (YYYY-MM-DD; None: all of them),
    newest first: (version, distribution, urgency, date, lines)."""
    out, cur = [], None
    for line in text.splitlines():
        m = CHANGELOG_HEAD.match(line)
        if m:
            cur = [m.group(2), m.group(3).strip(), m.group(4), "", []]
            continue
        if cur is None:
            continue
        if line.startswith(" -- "):
            dm = re.search(r">\s+(.+)$", line)
            try:
                cur[3] = email.utils.parsedate_to_datetime(dm.group(1)).date().isoformat()
            except (AttributeError, TypeError, ValueError):
                cur[3] = ""
            if after and cur[3] and cur[3] <= after:
                break
            out.append(tuple(cur))
            cur = None
        elif line.strip():
            cur[4].append(line.rstrip())
    return out


def changelog_lines(entries, limit=12):
    lines = []
    for version, dist, urgency, day, text in entries:
        lines.append("- %s `%s` (%s, urgency=%s)" % (day or "?", version, dist, urgency))
        lines += ["    %s" % t.strip() for t in text[:limit]]
        if len(text) > limit:
            lines.append("    ... (%d more lines)" % (len(text) - limit))
    return lines


def debian_after(advs, items, day):
    """The advisories of a package (newest first, as the lists have them) after a point: of
    each list, those above its advisory of the point (items: {list: id}; one the list has
    not: those of a higher number), all of a list the point has none of; a day: those of
    the day on, and the point of the day (the newest advisory of each list before it)."""
    if day:
        eff = {}
        for a in advs:
            if a["date"] < day:
                eff.setdefault(a["list"], a["id"])
        return [a for a in advs if a["date"] >= day], eff
    pos, out = {}, []
    for a in advs:
        if items.get(a["list"]) == a["id"]:
            pos[a["list"]] = a["pos"]
    for a in advs:
        p = items.get(a["list"])
        if p is None:
            out.append(a)
        elif a["list"] in pos:
            if a["pos"] < pos[a["list"]]:
                out.append(a)
        else:
            m, n = ADVISORY_ID.fullmatch(a["id"]), ADVISORY_ID.fullmatch(p)
            if (int(m.group(2)), int(m.group(3) or 0)) > (int(n.group(2)), int(n.group(3) or 0)):
                out.append(a)
    return out, dict(items)


def debian_point(ids, version):
    """A point of a debian row: the advisories, a list each (DSA, DLA, ELA, DTSA), then the version of unstable;
    "-" for none (no advisory of the package yet: each one is new)."""
    order = ("DSA", "DLA", "ELA", "DTSA")
    out = [ids[k] for k in order if ids.get(k)]
    return ",".join(out + ([version] if version else [])) or "-"


def check_debian():
    """The rows "debian <source package> <point> <ours> [uploads]" of upstream.conf: the
    advisories of Debian (DSA, DLA) and of Freexian's Extended LTS (ELA) for the package
    after <point>, with "uploads" also its uploads to unstable after it (its changelog):
    the fixes a Debian package carries, also for programs whose upstream is gone and for
    PHP branches out of upstream support (php7.4, php7.3 and php7.0 in ELTS). <point>:
    the newest advisory of each list reviewed (DSA-6050-1,DLA-4400-2: the lists, newest
    first, have each advisory and update once, and an advisory is new when it is above it)
    and, with "uploads", the version of unstable reviewed (an entry above it in the
    changelog is new); a day: the newest advisory of each list and the newest upload
    before it (the advisories are dated by day only: those of the day are listed again)."""
    findings, checked = [], set()
    rows = [r for r in conf("upstream.conf") if r[0] == "debian" and len(r) >= 4]
    if not rows:
        return findings, checked
    by_pkg, complete = debian_advisories()
    for r in rows:
        pkg, date, what = r[1], r[2], r[3]
        day = date if is_day(date) else None
        parts = [] if day or date == "-" else date.split(",")
        items = {ADVISORY_ID.fullmatch(i).group(1): i for i in parts if ADVISORY_ID.fullmatch(i)}
        version = next((i for i in parts if not ADVISORY_ID.fullmatch(i)), None)
        advs, ids = debian_after(by_pkg.get(pkg, []), items, day)
        prefix = pkg[:4] if pkg.startswith("lib") else pkg[0]
        cl_url = "https://metadata.ftp-master.debian.org/changelogs//main/%s/%s/unstable_changelog" % (prefix, pkg)
        uploads, cl_ok, lost = [], True, False
        if len(r) > 4 and r[4] == "uploads":
            try:
                entries = parse_changelog(http(cl_url))
                if day:
                    n = next((i for i, e in enumerate(entries) if e[3] and e[3] < day), len(entries))
                    uploads, version = entries[:n], entries[n][0] if n < len(entries) else None
                elif version:
                    n = next((i for i, e in enumerate(entries) if e[0] == version), None)
                    lost = n is None
                    uploads = entries[:n] if n is not None else [e for e in entries if dpkg_cmp(e[0], version) > 0]
                else:
                    uploads = entries[:15]
            except urllib.error.HTTPError as e:
                if e.code != 404:  # 404: not in unstable (removed packages)
                    warn("%s: %s" % (cl_url, e))
                    cl_ok = False
            except Exception as e:  # noqa: BLE001
                warn("%s: %s" % (cl_url, e))
                cl_ok = False
        if not (complete and cl_ok):
            continue  # a list or the changelog not read: the point of the row is not known whole, its issue waits
        checked.add("debian:%s:" % pkg)
        point = point_of("debian %s" % pkg, date, debian_point(ids, version))
        if not advs and not uploads:
            continue
        nxt = dict(ids)
        for a in reversed(advs):
            nxt[a["list"]] = a["id"]
        nxt = debian_point(nxt, uploads[0][0] if uploads else version)
        lines = ["Debian, the source package `%s` ([security tracker](https://security-tracker.debian.org/tracker/"
                 "source-package/%s), [ELTS tracker](https://deb.freexian.com/extended-lts/tracker/source-package/%s), "
                 "[package](https://tracker.debian.org/pkg/%s)), after `%s`%s, for %s." % (
                     pkg, pkg, pkg, pkg, point or "-", " (the advisories and the upload before %s, the day of the row)"
                     % date if day else "", ours(what))]
        if lost:
            lines += ["", "**`%s` is not in the changelog of unstable**: the uploads of a higher version." % version]
        if advs:
            lines += ["", "Advisories (newest first):", ""]
            for a in advs[:40]:
                lines.append("- [%s](%s) %s %s: %s; fixed: %s" % (
                    a["id"], a["url"], a["date"], a["title"].strip(), " ".join(a["cves"]) or "no CVE",
                    ", ".join(a["fixed"]) or "-"))
        if uploads:
            lines += ["", "Uploads to unstable ([changelog](%s), newest first):" % cl_url, ""]
            lines += changelog_lines(uploads[:15])
        lines += ["", "After the review: what %s lacks (a fix of a vulnerability that touches us, or a bug we have) "
                      "into its patches, then set the point of `debian %s` in `freebsd/upstream.conf` to `%s` (the "
                      "newest advisory of each list and the newest upload listed); the next check closes this issue."
                      % (ours(what), pkg, nxt)]
        parts = []
        if advs:
            parts.append("%d advisor%s" % (len(advs), "y" if len(advs) == 1 else "ies"))
        if uploads:
            parts.append("%d upload%s" % (len(uploads), "" if len(uploads) == 1 else "s"))
        findings.append({"key": "debian:%s:%s" % (pkg, point or date), "legacy": "debian:%s:%s" % (pkg, date),
                         "point": ("debian %s" % pkg, date, nxt),
                         "kind": "release" if what.startswith("freebsd/") else "ports",
                         "title": "Debian: %s, %s after %s" % (pkg, " and ".join(parts), (point or date)[:60]),
                         "body": "\n".join(lines)[:BODY_LIMIT]})
    return findings, checked


# Launchpad archives: Ondrej Sury's PPA of PHP (deb.sury.org: php5.6 ... php8.x for Debian
# and Ubuntu, with the security fixes he backports to the branches out of upstream
# support) and Ubuntu itself (php8.1 of 22.04, php8.3 of 24.04, fixed by Canonical)
LAUNCHPAD = {
    "sury": ("https://api.launchpad.net/1.0/~ondrej/+archive/ubuntu/php", "Sury",
             "the PPA [ondrej/php](https://launchpad.net/~ondrej/+archive/ubuntu/php/+packages?field.name_filter=%s"
             "&field.status_filter=published) (Ondrej Sury, deb.sury.org)"),
    "ubuntu": ("https://api.launchpad.net/1.0/ubuntu/+archive/primary", "Ubuntu",
               "[Ubuntu](https://launchpad.net/ubuntu/+source/%s) ([security notices](https://ubuntu.com/security/notices))"),
}


def check_launchpad():
    """The rows "sury <source package> <point> <ours>" and "ubuntu <source package> <point>
    <ours>" of upstream.conf: the uploads of the package to the PPA of Ondrej Sury or to
    Ubuntu after <point>, with their changelog entries (the fixes they backport to the PHP
    branches out of upstream support). <point>: the time Launchpad made the record of the
    newest upload reviewed (date_created, UTC; its own clock, later for each later upload,
    whatever its version: a series gets its fixes at a lower version than a newer series
    has); a day: its start."""
    findings, checked = [], set()
    for r in conf("upstream.conf"):
        if r[0] not in LAUNCHPAD or len(r) < 4:
            continue
        kind, (api, name, where) = r[0], LAUNCHPAD[r[0]]
        pkg, date, what = r[1], r[2], r[3]
        point = point_of("%s %s" % (kind, pkg), date, norm_time(date))
        after = time_key(point)
        if after is None:
            warn("Launchpad %s %s: the point %s is not a time (YYYY-MM-DDTHH:MM:SSZ)" % (kind, pkg, date))
            continue
        url = ("%s?ws.op=getPublishedSources&source_name=%s&exact_match=true&order_by_date=true"
               "&created_since_date=%s" % (api, pkg, point[:19]))
        try:
            data = json.loads(http(url))
        except Exception as e:  # noqa: BLE001
            warn("Launchpad %s %s: %s" % (kind, pkg, e))
            continue
        checked.add("%s:%s:" % (kind, pkg))
        pubs = [e for e in data.get("entries", []) if (time_key(e.get("date_created") or "") or ("",)) > after]
        if not pubs:
            continue
        nxt = max((norm_time(e.get("date_created") or "") for e in pubs), key=time_key)
        versions = {}
        for e in pubs:
            base = re.sub(r"\+(ubuntu|deb)\d.*$", "", e.get("source_package_version", "?"))
            versions.setdefault(base, ((e.get("date_published") or e.get("date_created") or "")[:10],
                                       e.get("pocket", "")))
        uploads = []
        try:
            # changelogUrl is in the devel version of the API only (1.0 answers 400)
            cl = json.loads(http(pubs[0]["self_link"].replace("/1.0/", "/devel/", 1) + "?ws.op=changelogUrl"))
            uploads = parse_changelog(http(cl), (datetime.date.fromisoformat(point[:10])
                                                 - datetime.timedelta(days=1)).isoformat())
        except Exception as e:  # noqa: BLE001 - the versions are enough to know there is something
            warn("Launchpad %s %s changelog: %s" % (kind, pkg, e))
        lines = ["Uploads of `%s` to %s after %s%s, for %s:" % (pkg, where % pkg, point, " (the start of the day of "
                                                                  "the row)" if is_day(date) else "", ours(what)), ""]
        for v, (day, pocket) in sorted(versions.items(), key=lambda x: x[1][0], reverse=True):
            lines.append("- `%s` %s%s" % (v, day, (" (%s)" % pocket) if pocket and pocket != "Release" else ""))
        if uploads:
            lines += ["", "Changelog (newest first):", ""] + changelog_lines(uploads[:10], limit=25)
        lines += ["", "After the review: the fixes %s lacks (each with its upstream commit) into its backports, then "
                      "set the point of `%s %s` in `freebsd/upstream.conf` to `%s` (the record of the newest upload "
                      "listed); the next check closes this issue." % (ours(what), kind, pkg, nxt)]
        findings.append({"key": "%s:%s:%s" % (kind, pkg, point), "legacy": "%s:%s:%s" % (kind, pkg, date),
                         "point": ("%s %s" % (kind, pkg), date, nxt), "kind": "release",
                         "title": "%s: %s, %d upload%s after %s" % (name, pkg, len(versions),
                                                                   "" if len(versions) == 1 else "s", point[:19] + "Z"),
                         "body": "\n".join(lines)[:BODY_LIMIT]})
    return findings, checked


NVD_API = "https://services.nvd.nist.gov/rest/json/cves/2.0?keywordSearch=%s"
NVD_PAUSE = 6        # seconds between two requests to NVD: 5 in 30 seconds without an API key
NVD_LAST = [0.0]
# The CVE List of the CVE Program on GitHub (CVEProject/cvelistV5): the CVE records as the
# CNAs publish them, which NVD takes its CVEs from (NVD adds its CVSS and CPE, which this
# check does not read). Read first since 16.11.2026 (aZ: «так может с гита и будем сразу
# брать раз это первоисточник?»; NVD had answered HTTP 503 to every row from the runners of
# GitHub); NVD when the CVE List cannot be read and for the days before the CVE List is
# read back to. Its release at the end of a UTC day has the records changed that day
# (deltaCves/<id>.json); that of an hour, those changed since the day began.
CVELIST_DAY = ("https://github.com/CVEProject/cvelistV5/releases/download/"
               "cve_%s_at_end_of_day/%s_delta_CVEs_at_end_of_day.zip")
CVELIST_HOUR = ("https://github.com/CVEProject/cvelistV5/releases/download/"
                "cve_%s_%02d00Z/%s_delta_CVEs_at_%02d00Z.zip")
CVELIST_DAYS = 120   # the days the CVE List is read back at most
CVELIST = {}         # UTC day: [(published, id, description, products)] of the records changed that day


def nvd_search(word, point):
    """(published, id, description) of the CVEs of NVD that name word, published after point (a
    point of time); RuntimeError when NVD does not answer."""
    wait = NVD_LAST[0] + NVD_PAUSE - time.time()
    if wait > 0:
        time.sleep(wait)
    try:
        body = http_bytes(NVD_API % urllib.parse.quote(word), tries=2)
    finally:
        NVD_LAST[0] = time.time()
    if body is None:
        raise RuntimeError("no answer for %s" % word)
    data = json.loads(body.decode("utf-8", "replace"))
    new = []
    after = time_key(point)
    for v in data.get("vulnerabilities", []):
        c = v.get("cve", {})
        pub = norm_time(c.get("published", ""))
        if (time_key(pub) or ("",)) > after:
            desc = next((x["value"] for x in c.get("descriptions", []) if x.get("lang") == "en"), "")
            new.append((pub, c.get("id", "?"), desc))
    return new


def cvelist_day(day, today):
    """The published CVE records changed on a UTC day (YYYY-MM-DD), from the release of the
    CVE List at its end, or, for today and a day whose end release is not out yet, from its
    latest release of an hour; None when the day has no release."""
    if day in CVELIST:
        return CVELIST[day]
    body = http_bytes(CVELIST_DAY % (day, day)) if day < today else None
    if body is None:
        last = datetime.datetime.now(datetime.timezone.utc).hour if day == today else 23
        for h in range(last, -1, -1):
            body = http_bytes(CVELIST_HOUR % (day, h, day, h))
            if body is not None:
                break
    if body is None:
        return None
    recs = []
    with zipfile.ZipFile(io.BytesIO(body)) as z:
        for n in z.namelist():
            if not n.endswith(".json"):
                continue
            try:
                d = json.loads(z.read(n))
            except ValueError:
                continue
            meta = d.get("cveMetadata", {})
            if meta.get("state") != "PUBLISHED":
                continue
            cna = d.get("containers", {}).get("cna", {})
            desc = next((x.get("value", "") for x in cna.get("descriptions", [])
                         if x.get("lang", "").startswith("en")), "")
            products = " ".join("%s %s" % (a.get("vendor", ""), a.get("product", ""))
                                for a in cna.get("affected", []) if isinstance(a, dict))
            recs.append((norm_time(meta.get("datePublished", "")), meta.get("cveId", "?"),
                         desc[:1000], products[:300]))
    CVELIST[day] = recs
    return recs


def cvelist_search(word, point):
    """(found, from): the CVEs of the CVE List published after point (a point of time) whose
    description or affected products name word (a whole word, in any case), as (published, id,
    description); from, the first day read when that is not the day of the point (the CVE
    List is read at most CVELIST_DAYS back, and a past day without a release is a gap)."""
    today = datetime.datetime.now(datetime.timezone.utc).date()
    first = datetime.date.fromisoformat(point[:10])
    after = time_key(point)
    start = max(first, today - datetime.timedelta(days=CVELIST_DAYS))
    rx = re.compile(r"\b%s\b" % re.escape(word), re.I)
    found, gaps = {}, []
    d = start
    while d <= today:
        recs = cvelist_day(d.isoformat(), today.isoformat())
        if recs is None:
            if d < today:
                gaps.append(d.isoformat())
        else:
            for pub, cid, desc, products in recs:
                if (time_key(pub) or ("",)) > after and (rx.search(desc) or rx.search(products)):
                    found[cid] = (pub, cid, desc)
        d += datetime.timedelta(days=1)
    if gaps:
        raise RuntimeError("no release of the CVE List for %s" % ", ".join(gaps))
    return list(found.values()), (start if start > first else None)


def check_cves():
    """The rows "cve <word> <point> <port>" of upstream.conf: the CVEs that name <word> and
    were published after <point>, the time of publication of the newest CVE reviewed (UTC;
    a day: its start) (a library with no upstream any more, whose fixes we take from the
    distributions): those of the CVE List on GitHub, with NVD for the days the CVE List is
    not read back to; NVD alone when the CVE List cannot be read."""
    findings, checked = [], set()
    # the days of the CVE List the rows read (cvelist_search), POLL_WORKERS at a time into CVELIST; a day that
    # failed there is read again by its row, as before
    today = datetime.datetime.now(datetime.timezone.utc).date()
    days = set()
    for r in conf("upstream.conf"):
        if r[0] != "cve" or len(r) < 4:
            continue
        try:
            d = max(datetime.date.fromisoformat(norm_time(r[2])[:10]), today - datetime.timedelta(days=CVELIST_DAYS))
        except ValueError:
            continue  # not a point: the loop below says so
        while d <= today:
            days.add(d)
            d += datetime.timedelta(days=1)
    prefetch(cvelist_day, [(d.isoformat(), today.isoformat()) for d in sorted(days)], keep=False)
    for r in conf("upstream.conf"):
        if r[0] != "cve" or len(r) < 4:
            continue
        word, date, port = r[1], r[2], r[3]
        point = point_of("cve %s" % word, date, norm_time(date))
        if time_key(point) is None:
            warn("CVE %s: the point %s is not a time (YYYY-MM-DDTHH:MM:SSZ)" % (word, date))
            continue
        source = "the CVE List"
        try:
            new, start = cvelist_search(word, point)
        except Exception as e:  # noqa: BLE001
            warn("CVE List %s: %s; NVD instead" % (word, e))
            try:
                new, start = nvd_search(word, point), None
            except Exception as e2:  # noqa: BLE001
                warn("NVD %s: %s" % (word, e2))
                continue
            source = "NVD (the CVE List could not be read)"
        if start:
            # the days before the CVE List is read back to: from NVD, or the row waits
            try:
                more = nvd_search(word, point)
            except Exception as e:  # noqa: BLE001
                warn("CVE List %s: read from %s; NVD for the days before: %s" % (word, start, e))
                continue
            ids = {cid for _p, cid, _d in new}
            new += [x for x in more if x[1] not in ids]
            source += " and NVD (before %s)" % start
        checked.add("cve:%s:" % word)
        if not new:
            continue
        new.sort(key=lambda x: time_key(x[0]) or ("",), reverse=True)
        nxt = new[0][0]
        lines = ["CVEs of %s that name `%s`, published after %s%s (newest first): `%s` of azsupport/ports "
                 "has this library." % (source, word, point, " (the start of the day of the row)" if is_day(date)
                                        else "", port), ""]
        for pub, cid, desc in new:
            lines.append("- [%s](https://www.cve.org/CVERecord?id=%s) ([NVD](https://nvd.nist.gov/vuln/detail/%s)) "
                         "%s: %s" % (cid, cid, cid, pub[:19].replace("T", " "), desc[:400].replace("\n", " ")))
        lines += ["", "After the review: a fix from a distribution (Gentoo, Debian, Fedora) into `files/` of `%s`, or "
                      "the packages that need it out; then set the point of `cve %s` in `freebsd/upstream.conf` to "
                      "`%s` (the publication of the newest CVE listed); the next check closes this issue."
                      % (port, word, nxt)]
        findings.append({"key": "cve:%s:%s" % (word, point), "legacy": "cve:%s:%s" % (word, date),
                         "point": ("cve %s" % word, date, nxt), "kind": "ports",
                         "title": "CVE: %s, %d new after %s" % (word, len(new), point[:19] + "Z"),
                         "body": "\n".join(lines)})
    return findings, checked


HOST_FAILS = {}   # host: requests in a row that failed (after their tries)
HOST_DOWN = 2     # that many: the host is down for this run, its other rows wait for the next
_HOST_LOCK = threading.Lock()
# requests at a time to a host whatever the workers of prefetch(): the anonymous API of the Open Build Service
# answers 503 when it is busy (the runs of 19.12.2026), so its rows go 4 at a time
HOST_LIMIT = {"api.opensuse.org": 4}
_HOST_SLOTS = {h: threading.BoundedSemaphore(n) for h, n in HOST_LIMIT.items()}


def http_bytes(url, tries=3, timeout=60):
    """GET url: its body (bytes); None on 404 or 410 (not there); RuntimeError when the
    host does not answer after tries, or at once when it is down for this run."""
    host = urllib.parse.urlsplit(url).netloc
    if HOST_FAILS.get(host, 0) >= HOST_DOWN:
        raise RuntimeError("%s: down for this run (%d requests in a row failed)" % (host, HOST_FAILS[host]))
    if getattr(_POLL, "ahead", False):
        # a request of prefetch(): not counted, the row that reads it again counts it as before
        return _http_bytes(url, tries, timeout)
    try:
        body = _http_bytes(url, tries, timeout)
    except RuntimeError:
        with _HOST_LOCK:
            HOST_FAILS[host] = HOST_FAILS.get(host, 0) + 1
        raise
    with _HOST_LOCK:
        HOST_FAILS[host] = 0
    return body


def _http_bytes(url, tries, timeout):
    err = None
    slots = _HOST_SLOTS.get(urllib.parse.urlsplit(url).netloc)
    for n in range(tries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "upstream-check (azsupport/php-src)"})
            if slots:
                with slots, urllib.request.urlopen(req, timeout=timeout) as r:
                    return r.read()
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            if e.code in (404, 410):
                return None
            err = e
            if e.code in (401, 403):
                break
        except Exception as e:  # noqa: BLE001
            err = e
        if n + 1 < tries:
            time.sleep(5 * (n + 1))
    raise RuntimeError("%s: %s" % (url, err))


# Slackware (review of 12.11.2026: docs/distro-patches-nixos-macports-dports-2026-11-12.md
# of azsupport/azsupport): the ChangeLog.txt of these trees, from the first mirror whose
# CHECKSUMS.md5 is signed by the key of the Slackware Linux Project (the fingerprint
# tools/slackware-fetch.sh checks) and lists the ChangeLog.txt it serves.
SLACKWARE_MIRRORS = ("https://slackware.uk/slackware", "https://mirrors.kernel.org/slackware",
                     "https://ftp.osuosl.org/pub/slackware")
SLACKWARE_TREES = ("slackware64-current", "slackware64-15.0")
SLACKWARE_FPR = "EC5649DA401E22ABFA6736EF6A4463C040102233"
SLACKWARE_DATE = re.compile(r"^[A-Z][a-z]{2} ([A-Z][a-z]{2}) +(\d{1,2}) (\d\d):(\d\d):(\d\d) [A-Z]+ (\d{4})$")
# a package of an entry: <series>/, patches/packages/, extra/<dir>/ ... <name>-<version>-<arch>-<build>.t?z
SLACKWARE_ITEM = re.compile(r"^((?:[^/\s]+/)*)([^/\s]+?)-([^-/\s]+)-([^-/\s]+)-([^-/\s]+?)\.t[gblx]z:\s*(.*)$")


def slackware_signed(base, sums, sig):
    """Whether sig is a good signature of sums by the key of Slackware (gpg, the key from
    the mirror, its fingerprint compared): (True, "") or (False, why)."""
    try:
        key = http_bytes(base + "GPG-KEY")
    except RuntimeError as e:
        return False, "GPG-KEY: %s" % e
    if not key:
        return False, "no GPG-KEY"
    with tempfile.TemporaryDirectory(prefix="upstream-gpg-") as home:
        os.chmod(home, 0o700)
        for name, data in (("sums", sums), ("sums.asc", sig)):
            with open(os.path.join(home, name), "wb") as f:
                f.write(data)
        try:
            subprocess.run(["gpg", "--homedir", home, "--batch", "--quiet", "--import"], input=key,
                           capture_output=True, timeout=60)
            p = subprocess.run(["gpg", "--homedir", home, "--batch", "--status-fd", "1", "--verify",
                                os.path.join(home, "sums.asc"), os.path.join(home, "sums")],
                               capture_output=True, text=True, timeout=60)
        except (OSError, subprocess.TimeoutExpired) as e:
            return False, "gpg: %s" % e
    fprs = [l.split()[-1] for l in p.stdout.splitlines() if l.startswith("[GNUPG:] VALIDSIG ")]
    if p.returncode == 0 and SLACKWARE_FPR in fprs:
        return True, ""
    return False, "the signature of CHECKSUMS.md5 is not good, or not by %s (%s)" % (
        SLACKWARE_FPR, ", ".join(fprs) or p.stderr.strip()[-200:])


def slackware_changelog(tree):
    """(ChangeLog.txt of a tree, the URL of the tree) from the first mirror that serves
    it checked; (None, None) when none does."""
    for mirror in SLACKWARE_MIRRORS:
        base = "%s/%s/" % (mirror, tree)
        try:
            text, sums, sig = (http_bytes(base + n) for n in ("ChangeLog.txt", "CHECKSUMS.md5", "CHECKSUMS.md5.asc"))
        except RuntimeError as e:
            warn("Slackware %s: %s" % (tree, e))
            continue
        if not (text and sums and sig):
            warn("Slackware %s: %s lacks ChangeLog.txt, CHECKSUMS.md5 or its signature" % (tree, base))
            continue
        good, why = slackware_signed(base, sums, sig)
        if not good:
            warn("Slackware %s: %s: %s" % (tree, base, why))
            continue
        m = re.search(rb"^([0-9a-f]{32})\s+\./ChangeLog\.txt\s*$", sums, re.M)
        if not m:
            warn("Slackware %s: %s: ChangeLog.txt is not in CHECKSUMS.md5" % (tree, base))
            continue
        if hashlib.md5(text).hexdigest() != m.group(1).decode():
            warn("Slackware %s: %s: ChangeLog.txt differs from CHECKSUMS.md5 (a mirror in sync?)" % (tree, base))
            continue
        return text.decode("utf-8", "replace"), base
    return None, None


def slackware_entries(text, after):
    """The entries of a ChangeLog.txt of Slackware dated after <after> (a point of time),
    newest first: (date and time UTC as a point, [(package path, name, what, [lines])])."""
    out = []
    for block in text.split("+--------------------------+"):
        lines = block.strip("\n").splitlines()
        while lines and not lines[0].strip():
            lines.pop(0)
        if not lines:
            continue
        m = SLACKWARE_DATE.match(lines[0].strip())
        if not m:
            continue
        mon = datetime.datetime.strptime(m.group(1), "%b").month
        when = "%s-%02d-%02dT%s:%s:%sZ" % (m.group(6), mon, int(m.group(2)), m.group(3), m.group(4), m.group(5))
        if when <= after:
            continue
        items, cur = [], None
        for line in lines[1:]:
            im = SLACKWARE_ITEM.match(line)
            if im:
                cur = ("%s%s-%s-%s-%s" % (im.group(1), im.group(2), im.group(3), im.group(4), im.group(5)),
                       im.group(2), im.group(6).strip(), [])
                items.append(cur)
            elif cur is not None and line[:1].isspace() and line.strip():
                cur[3].append(line.strip())
            else:
                cur = None
        out.append((when, items))
    return out


def check_slackware():
    """The rows "slackware <name> <point> <ours>" of upstream.conf: the entries of the
    ChangeLog.txt of slackware64-current and slackware64-15.0 after <point>, the time of
    the newest entry reviewed (UTC, as the entries are dated: when they are out; a day: its
    start), that name the package <name> (the name of its source directory: n/php, extra/php81,
    patches/packages/php for 15.0), with their text (CVE ids, "Patched"): the security
    updates of Slackware, which patch old versions too. The files of a package:
    workflow slackware-fetch.yml."""
    findings, checked = [], set()
    rows = [r for r in conf("upstream.conf") if r[0] == "slackware" and len(r) >= 4]
    if not rows:
        return findings, checked
    points = {r[1]: norm_time(r[2]) for r in rows}
    if not all(TIME_POINT.fullmatch(x) for x in points.values()):
        warn("Slackware: points that are not a time: %s" % ", ".join(sorted(
            "%s %s" % (r[1], r[2]) for r in rows if not TIME_POINT.fullmatch(points[r[1]]))))
    oldest = min(x for x in points.values() if TIME_POINT.fullmatch(x))
    logs = {}
    for tree in SLACKWARE_TREES:
        text, base = slackware_changelog(tree)
        if text is None:
            continue
        logs[tree] = (slackware_entries(text, oldest), base)
    if len(logs) < len(SLACKWARE_TREES):
        return findings, checked  # a tree could not be read: leave the issues alone
    for r in rows:
        name, date, what = r[1], r[2], r[3]
        if not TIME_POINT.fullmatch(points[name]):
            continue
        point = point_of("slackware %s" % name, date, points[name])
        checked.add("slackware:%s:" % name)
        hits = []
        for tree in SLACKWARE_TREES:
            entries, base = logs[tree]
            for when, items in entries:
                if when <= point[:19] + "Z":
                    continue
                for path, pkg, act, more in items:
                    if pkg.lower() == name.lower():
                        hits.append((tree, base, when, path, act, more))
        if not hits:
            continue
        nxt = max(h[2] for h in hits)
        lines = ["Entries of the ChangeLog.txt of Slackware after %s%s that name the package `%s` (newest first), "
                 "for %s:" % (point, " (the start of the day of the row)" if is_day(date) else "", name, ours(what)),
                 ""]
        for tree in SLACKWARE_TREES:
            mine = [h for h in hits if h[0] == tree]
            if not mine:
                continue
            base = mine[0][1]
            lines += ["**%s** ([ChangeLog.txt](%sChangeLog.txt), [the source directories](%ssource/)):" % (
                tree, base, base), ""]
            for _tree, _base, when, path, act, more in mine[:30]:
                lines.append("- %s %s UTC `%s`: %s" % (when[:10], when[11:19], path, act))
                lines += ["    %s" % l for l in more[:25]]
                if len(more) > 25:
                    lines.append("    ... (%d more lines)" % (len(more) - 25))
            lines.append("")
        ids = security_ids("\n".join(" ".join(h[5]) for h in hits))
        if ids:
            lines += ["They name %s." % ", ".join(ids), ""]
        lines += ["The patches of a package: workflow slackware-fetch.yml of this fork "
                  "(`inputs[packages]=%s`). After the review: what %s lacks into its patches, then set the point of "
                  "`slackware %s` in `freebsd/upstream.conf` to `%s` (the newest entry listed); the next check closes "
                  "this issue." % (name, ours(what), name, nxt)]
        findings.append({"key": "slackware:%s:%s" % (name, point), "legacy": "slackware:%s:%s" % (name, date),
                         "point": ("slackware %s" % name, date, nxt),
                         "kind": "release" if what.startswith("freebsd/") else "ports",
                         "title": "Slackware: %s, %d entr%s after %s" % (name, len(hits), "y" if len(hits) == 1
                                                                          else "ies", point),
                         "body": "\n".join(lines)[:BODY_LIMIT]})
    return findings, checked


REMI_GIT = "https://git.remirepo.net/cgit/%s"


def check_remi(workdir):
    """The rows "remi <repository>@<branch> <commit> <ours>" of upstream.conf: the
    commits of a branch of a repository of Remi Collet's git server (the sources of his
    RPMs, https://git.remirepo.net/cgit/) after <commit>, the last one reviewed: the
    patches of his PHP and PECL packages beyond his php-src-security branches."""
    findings, checked = [], set()
    rows = [r for r in conf("upstream.conf") if r[0] == "remi" and len(r) >= 4]
    by_repo = {}
    for r in rows:
        repo, _, branch = r[1].partition("@")
        by_repo.setdefault(repo, []).append((branch or "master", r[2], r[3], r[1]))
    fails = 0
    for repo, rs in sorted(by_repo.items()):
        if fails >= HOST_DOWN:
            warn("Remi %s: git.remirepo.net is down for this run (%d fetches in a row failed)" % (repo, fails))
            continue
        g = os.path.join(workdir, "remi", repo.replace("/", "__"))
        refs = ["+refs/heads/%s:refs/heads/%s" % (b, b) for b in sorted({b for b, _c, _w, _s in rs})]
        try:
            if not os.path.isdir(g):
                os.makedirs(os.path.dirname(g), exist_ok=True)
                run(["git", "init", "-q", "--bare", g])
            p = subprocess.run(["git", "fetch", "-q", "--no-tags", REMI_GIT % repo] + refs, cwd=g,
                               capture_output=True, text=True, env=GIT_ENV, timeout=120)
            if p.returncode:
                raise RuntimeError(p.stderr.strip()[-300:])
        except (RuntimeError, OSError, subprocess.TimeoutExpired) as e:  # the source is down: leave its issues alone
            warn("Remi %s: %s" % (repo, e))
            fails += 1
            continue
        fails = 0
        web = REMI_GIT % repo
        for branch, base, what, src in rs:
            checked.add("remi:%s:" % src)
            known = run(["git", "rev-parse", "--verify", "-q", base + "^{commit}"], cwd=g, check=False).strip()
            rng = "%s..refs/heads/%s" % (known, branch) if known else "refs/heads/%s" % branch
            out = run(["git", "log", "--format=%H%x09%cs%x09%an%x09%s", "-n", "60", rng], cwd=g)
            commits = [l.split("\t", 3) for l in out.splitlines() if l.count("\t") >= 3]
            if known and not commits:
                continue
            lines = ["Commits of the branch [`%s`](%s/log/?h=%s) of [%s](%s) after `%s` (newest first), for %s:"
                     % (branch, web, branch, repo, web, base, ours(what)), ""]
            if not known:
                lines += ["**`%s` is not on the server** (the branch rewritten?): review the branch whole; its last "
                          "commits:" % base, ""]
            for sha, day, author, subject in commits:
                lines.append("- [`%s`](%s/commit/?h=%s&id=%s) %s %s: %s" % (
                    sha[:12], web, branch, sha, day, author, subject.replace("|", "\\|")))
            lines += ["", "After the review: the fixes %s lacks (each with its upstream commit) into its patches, "
                          "then set the commit of `remi %s` in `freebsd/upstream.conf` to the newest one reviewed; the "
                          "next check closes this issue." % (ours(what), src)]
            n = len(commits)
            findings.append({"key": "remi:%s:%s" % (src, base), "kind": "release" if what.startswith("freebsd/")
                             else "ports",
                             "title": "Remi: %s, %s after %s" % (src, ("%d commit%s" % (n, "" if n == 1 else "s"))
                                                                if known else "%s gone" % base, base),
                             "body": "\n".join(lines)[:BODY_LIMIT]})
    return findings, checked


# hosts whose web page of a commit is <repository>/-/commit/<id> (GitLab)
GITLAB_HOSTS = ("code.videolan.org", "gitlab.com", "gitlab.freedesktop.org", "gitlab.gnome.org", "salsa.debian.org")


def git_rows():
    """The rows "git <url>@<branch> <commit> <ours>" of upstream.conf: (src, url, branch, commit, ours)."""
    rows = []
    for r in conf("upstream.conf"):
        if r[0] != "git" or len(r) < 4:
            continue
        url, _, branch = r[1].rpartition("@")
        if not url or not branch or "/" in branch:
            warn("upstream.conf: git %s: not <url>@<branch>" % r[1])
            continue
        rows.append((r[1], url, branch, r[2], r[3]))
    return rows


def git_fetch(workdir, url, branch):
    """The commits of a branch of a git repository (commits only) into a clone of its own: its directory."""
    g = os.path.join(workdir, "git", re.sub(r"[^A-Za-z0-9._-]+", "_", url))
    if not os.path.isdir(g):
        os.makedirs(os.path.dirname(g), exist_ok=True)
        run(["git", "init", "-q", "--bare", g])
    p = subprocess.run(["git", "fetch", "-q", "--no-tags", "--filter=tree:0", url,
                        "+refs/heads/%s:refs/heads/%s" % (branch, branch)], cwd=g, capture_output=True, text=True,
                       env=GIT_ENV, timeout=GIT_TIMEOUT)
    if p.returncode:
        raise RuntimeError("git fetch: %s" % p.stderr.strip()[-300:])
    return g


def check_git(workdir):
    """The rows "git <url>@<branch> <commit> <ours>" of upstream.conf: the commits of a branch of a git repository
    that is not on GitHub after <commit>, the last one reviewed, read with git (commits only): the "github" rows
    for other servers (x264 of code.videolan.org, 19.12.2026: no releases, its version is the number of its API
    and the count of the commits of master)."""
    findings, checked = [], set()
    rows = git_rows()
    prefetch(git_fetch, [(workdir, url, branch) for _s, url, branch, _c, _w in rows])
    for src, url, branch, base, what in rows:
        try:
            g = prefetched(git_fetch, workdir, url, branch)
        except (RuntimeError, OSError, subprocess.TimeoutExpired) as e:  # the source is down: leave its issue alone
            warn("git %s: %s" % (src, e))
            continue
        checked.add("git:%s:" % src)
        known = run(["git", "rev-parse", "--verify", "-q", base + "^{commit}"], cwd=g, check=False).strip()
        rng = "%s..refs/heads/%s" % (known, branch) if known else "refs/heads/%s" % branch
        out = run(["git", "log", "--format=%H%x09%cs%x09%an%x09%s", "-n", "60", rng], cwd=g)
        commits = [l.split("\t", 3) for l in out.splitlines() if l.count("\t") >= 3]
        if known and not commits:
            continue
        web = re.sub(r"\.git$", "", url)
        host = urllib.parse.urlsplit(url).netloc
        name = re.sub(r"^https?://", "", web)
        mine = ", ".join(ours(w) for w in what.split(","))
        lines = ["Commits of the branch `%s` of [%s](%s) after `%s` (newest first, 60 at most), for %s:" % (
            branch, name, web, base, mine), ""]
        if not known:
            lines += ["**`%s` is not on the branch** (rewritten?): review the branch whole; its last commits:" % base, ""]
        for sha, day, author, subject in commits:
            ref = "[`%s`](%s/-/commit/%s)" % (sha[:12], web, sha) if host in GITLAB_HOSTS else "`%s`" % sha[:12]
            lines.append("- %s %s %s: %s" % (ref, day, author, subject.replace("|", "\\|")))
        lines += ["", "After the review: what %s needs from them (a fix of a vulnerability or of a bug we have) into "
                      "its patches or the port to a newer commit, then set the commit of `git %s` in "
                      "`freebsd/upstream.conf` to the newest one reviewed; the next check closes this issue."
                      % (mine, src)]
        n = len(commits)
        findings.append({"key": "git:%s:%s" % (src, base), "kind": "ports",
                         "title": "%s %s: %s after %s" % (name, branch, ("%d commit%s" % (n, "" if n == 1 else "s"))
                                                         if known else "%s gone" % base, base[:12]),
                         "body": "\n".join(lines)[:BODY_LIMIT]})
    return findings, checked


ARCH_GITLAB = "https://gitlab.archlinux.org"


def arch_project(pkgbase):
    """The project of a pkgbase on gitlab.archlinux.org (its rules: + is plus, tree is
    unix-tree; as tools/arch-fetch.py)."""
    if pkgbase == "tree":
        return "unix-tree"
    p = re.sub(r"[^a-zA-Z0-9_.-]", "-", pkgbase.replace("+", "plus"))
    return re.sub(r"[_.-]{2,}", "-", p)


ARCH_PAGES = 5   # pages of 100 commits read back to the point at most


def check_arch():
    """The rows "arch <pkgbase> <point> <ours>" of upstream.conf: the commits of the
    packaging repository of an Arch Linux package on gitlab.archlinux.org
    (archlinux/packaging/packages/<pkgbase>) after <point>, a commit of its default
    branch (a day: the last commit before its start): its patches and fixes."""
    findings, checked = [], set()
    for r in conf("upstream.conf"):
        if r[0] != "arch" or len(r) < 4:
            continue
        pkg, date, what = r[1], r[2], r[3]
        path = "archlinux/packaging/packages/%s" % arch_project(pkg)
        api = "%s/api/v4/projects/%s/repository/commits?per_page=100&page=" % (
            ARCH_GITLAB, urllib.parse.quote(path, safe=""))
        try:
            raw, listed, cut, eff = http_bytes(api + "1"), [], None, None
            if raw is not None:
                start = datetime.datetime.fromtimestamp(day_start(date), datetime.timezone.utc) if is_day(date) else None
                for page in range(1, ARCH_PAGES + 1):
                    more = json.loads((raw if page == 1 else http_bytes(api + str(page)) or b"[]").decode("utf-8",
                                                                                                         "replace"))
                    for c in more:
                        sha = c.get("id") or ""
                        if start and datetime.datetime.fromisoformat(
                                (c.get("committed_date") or "").replace("Z", "+00:00")) < start:
                            cut, eff = len(listed), sha[:12]
                            break
                        if not start and sha.startswith(date):
                            cut = len(listed)
                            break
                        listed.append(c)
                    if cut is not None or len(more) < 100:
                        break
        except RuntimeError as e:  # the source is down: leave its issue alone
            warn("Arch %s: %s" % (pkg, e))
            continue
        except (ValueError, AttributeError) as e:
            warn("Arch %s: %s" % (pkg, e))
            continue
        checked.add("arch:%s:" % pkg)
        web = "%s/%s" % (ARCH_GITLAB, path)
        if raw is None:
            lines = ["**`%s` is not a package of Arch Linux** ([%s](%s) answers 404): renamed or dropped? Set the "
                     "row to its new name or take it out." % (pkg, path, web)]
            findings.append({"key": "arch:%s:%s" % (pkg, date), "kind": "ports",
                             "title": "Arch: %s, not on gitlab.archlinux.org" % pkg, "body": "\n".join(lines)})
            continue
        point = point_of("arch %s" % pkg, date, eff)
        lost = cut is None and not is_day(date)
        commits = listed[:30] if lost else listed
        if not commits:
            continue
        lines = ["Commits of [%s](%s/-/commits/main) after `%s`%s (newest first), for %s:" % (
            path, web, point, " (the last commit before %s, the day of the row)" % date if is_day(date) and eff
            else "", ours(what)), ""]
        if lost:
            lines[-1:-1] = ["**`%s` is not among its last %d commits** (a typo, the history rewritten?): its last "
                            "commits, review it whole." % (date, len(listed)), ""]
        for c in commits:
            lines.append("- [`%s`](%s) %s %s" % (c.get("short_id") or c.get("id", "")[:12], c.get("web_url") or web,
                                                 (c.get("committed_date") or "")[:10],
                                                 (c.get("title") or "").replace("|", "\\|")))
        nxt = (commits[0].get("id") or "")[:12]
        lines += ["", "After the review: what %s lacks into its patches, then set the point of `arch %s` in "
                      "`freebsd/upstream.conf` to `%s` (the newest commit listed); the next check closes this issue."
                      % (ours(what), pkg, nxt)]
        findings.append({"key": "arch:%s:%s" % (pkg, point), "legacy": "arch:%s:%s" % (pkg, date),
                         "point": ("arch %s" % pkg, date, nxt),
                         "kind": "release" if what.startswith("freebsd/") else "ports",
                         "title": "Arch: %s, %d commit%s after %s" % (pkg, len(commits),
                                                                     "" if len(commits) == 1 else "s", point),
                         "body": "\n".join(lines)[:BODY_LIMIT]})
    return findings, checked


OBS_PUBLIC = "https://api.opensuse.org/public/source"
SUSE_SEP = re.compile(r"^-{30,}\s*$")
SUSE_DATE = re.compile(r"^[A-Z][a-z]{2} ([A-Z][a-z]{2}) +(\d{1,2}) (\d{1,2}):(\d{2})(?::(\d{2}))? "
                       r"(?:[A-Z]+ |[+-]\d{4} )?(\d{4})\b")
SUSE_POINT = re.compile(r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}")


def suse_entries(text):
    """The entries of a .changes of the Open Build Service, newest first as the file has them:
    (the time of its head as written, YYYY-MM-DDTHH:MM:SS, "" when not read; head line, [lines])."""
    lines = text.splitlines()
    out, i = [], 0
    while i < len(lines):
        if SUSE_SEP.match(lines[i]) and i + 1 < len(lines) and SUSE_DATE.match(lines[i + 1]):
            m = SUSE_DATE.match(lines[i + 1])
            try:
                stamp = datetime.datetime.strptime("%s %s %s %s:%s:%s" % (
                    m.group(6), m.group(1), m.group(2), m.group(3), m.group(4), m.group(5) or "00"),
                    "%Y %b %d %H:%M:%S").strftime("%Y-%m-%dT%H:%M:%S")
            except ValueError:
                stamp = ""
            head, body, i = lines[i + 1].strip(), [], i + 2
            while i < len(lines) and not (SUSE_SEP.match(lines[i]) and i + 1 < len(lines)
                                          and SUSE_DATE.match(lines[i + 1])):
                if lines[i].strip():
                    body.append(lines[i].rstrip())
                i += 1
            out.append((stamp, head, body))
            continue
        i += 1
    return out


def suse_after(entries, point):
    """(the entries after a point, the point of a day, whether the entry of the point was not
    found): those above the entry of the point (its time as written: an entry comes in at the
    top whatever its date, a submission accepted days after it was written); one not there:
    those of a later time. A day: those above the newest entry dated before it, which is the
    point of the day."""
    if is_day(point):
        old = [(e[0], i) for i, e in enumerate(entries) if e[0] and e[0][:10] < point]
        if not old:
            return entries, None, False
        stamp, i = max(old)  # of one time, the lowest: those above it are listed
        return entries[:i], stamp, False
    n = next((i for i, e in enumerate(entries) if e[0] == point), None)
    if n is not None:
        return entries[:n], point, False
    return [e for e in entries if e[0] > point], point, True


def check_suse():
    """The rows "suse <package>@<project> <point> <ours>" of upstream.conf: the entries of
    the .changes of a package of the Open Build Service (the anonymous API
    api.opensuse.org/public) after <point>, the newest entry reviewed (the time of its head as
    written, YYYY-MM-DDTHH:MM:SS; a day: the newest entry dated before it), with the CVE ids
    they name: openSUSE Factory,
    devel projects, and the maintenance projects of SUSE Linux Enterprise
    (SUSE:SLE-15-SP<n>:Update, SUSE:SLE-12-SP5:Update, SUSE:SLFO:Main), which backport
    fixes to old versions. A package missing from a maintenance project by its name is
    read from its newest maintenance incident (<package>.<number>)."""
    findings, checked = [], set()
    projects, locks, guard = {}, {}, threading.Lock()
    q = urllib.parse.quote

    def suse_fetch(src):
        """What check_suse reads of a row, a worker of prefetch() (the API HOST_LIMIT requests at a time): (the
        package read, None when it is not there; its .changes, None when it has none; the text of it)."""
        pkg, _, project = src.partition("@")
        listing = http_bytes("%s/%s/%s?expand=1" % (OBS_PUBLIC, q(project, safe=":"), q(pkg, safe="")))
        used = pkg
        if listing is None:
            with guard:
                lock = locks.setdefault(project, threading.Lock())
            with lock:  # the list of a project, read once for its rows (a failed read: again by the next row)
                if project not in projects:
                    raw = http_bytes("%s/%s" % (OBS_PUBLIC, q(project, safe=":")))
                    projects[project] = set() if raw is None else {
                        e.get("name") for e in ET.fromstring(raw).findall("entry")}
            inc = [n for n in projects[project] if n.startswith(pkg + ".") and n[len(pkg) + 1:].isdigit()]
            if inc:
                used = max(inc, key=lambda n: int(n.rsplit(".", 1)[1]))
                listing = http_bytes("%s/%s/%s?expand=1" % (OBS_PUBLIC, q(project, safe=":"), q(used, safe="")))
        if listing is None:
            return None, None, None
        names = [e.get("name") for e in ET.fromstring(listing).findall("entry")]
        changes = [n for n in names if n and n.endswith(".changes")]
        pick = "%s.changes" % pkg if "%s.changes" % pkg in changes else (sorted(changes) or [None])[0]
        if pick is None:
            return used, None, None
        return used, pick, http_bytes("%s/%s/%s/%s?expand=1" % (OBS_PUBLIC, q(project, safe=":"), q(used, safe=""),
                                                                q(pick, safe="")))

    rows = [r for r in conf("upstream.conf") if r[0] == "suse" and len(r) >= 4]
    prefetch(suse_fetch, [(r[1],) for r in rows], count=True)
    for r in rows:
        src, date, what = r[1], r[2], r[3]
        pkg, _, project = src.partition("@")
        try:
            used, pick, raw = prefetched(suse_fetch, src)
        except (RuntimeError, ET.ParseError) as e:  # the source is down: leave its issue alone
            warn("SUSE %s: %s" % (src, e))
            continue
        if used is None:
            checked.add("suse:%s:" % src)
            findings.append({"key": "suse:%s:%s" % (src, date), "kind": "ports",
                             "title": "SUSE: %s, not in the Open Build Service" % src,
                             "body": "**`%s` has no package `%s`** (nor a maintenance incident of it): renamed or "
                                     "dropped? Set the row to its new place or take it out." % (project, pkg)})
            continue
        if pick is None:
            warn("SUSE %s: no .changes in %s/%s" % (src, project, used))
            continue
        if raw is None:
            warn("SUSE %s: %s/%s/%s is not there" % (src, project, used, pick))
            continue
        checked.add("suse:%s:" % src)
        entries, eff, lost = suse_after(suse_entries(raw.decode("utf-8", "replace")), date)
        point = point_of("suse %s" % src, date, eff)
        if not entries:
            continue
        web = "https://build.opensuse.org/package/show/%s/%s" % (project, used)
        lines = ["Entries of `%s` of [%s/%s](%s) after `%s`%s (newest first), for %s:" % (
            pick, project, used, web, point, " (the newest entry before %s, the day of the row)" % date
            if is_day(date) and eff else "", ours(what)), ""]
        if lost:
            lines[-1:-1] = ["**No entry of `%s` is dated `%s`** (edited?): the entries of a later time." % (
                pick, date), ""]
        for _stamp, head, body in entries[:15]:
            lines.append("- %s" % head)
            lines += ["    %s" % l.strip() for l in body[:40]]
            if len(body) > 40:
                lines.append("    ... (%d more lines)" % (len(body) - 40))
        ids = security_ids("\n".join("\n".join(b) for _d, _h, b in entries))
        if ids:
            lines += ["", "They name %s." % ", ".join(ids)]
        nxt = entries[0][0]
        lines += ["", "After the review: what %s lacks (a fix of a vulnerability that touches us, or a bug we have) "
                      "into its patches, then set the point of `suse %s` in `freebsd/upstream.conf` to `%s` (the "
                      "time of the newest entry listed, as its head writes it); the next check closes this issue."
                      % (ours(what), src, nxt)]
        findings.append({"key": "suse:%s:%s" % (src, point), "legacy": "suse:%s:%s" % (src, date),
                         "point": ("suse %s" % src, date, nxt),
                         "kind": "release" if what.startswith("freebsd/") else "ports",
                         "title": "%s: %s, %d entr%s after %s" % ("SUSE" if project.startswith("SUSE:") else "openSUSE",
                                                                 src, len(entries), "y" if len(entries) == 1 else "ies",
                                                                 point),
                         "body": "\n".join(lines)[:BODY_LIMIT]})
    return findings, checked


def bundled_dists():
    """(name, version, port, distfile, sha256, where) of curl and the libraries it needs."""
    out = []
    if os.path.exists(os.path.join(ROOT, "freebsd", "curl.conf")):
        rows = conf("curl.conf")
        if rows:
            _target, version, url, sha = rows[-1][:4]
            out.append(("curl", version, "ftp/curl", url.rsplit("/", 1)[1], sha, "freebsd/curl.conf"))
    for name, version, port, _repo, distfile, sha, _url in curl_deps():
        out.append((name, version, port, distfile, sha, "freebsd/curl-deps.conf"))
    return out


def port_version(git, port):
    """DISTVERSION or PORTVERSION of the Makefile of a port (main), None when it is not plain."""
    text = run(["git", "show", "main:%s/Makefile" % port], cwd=git, check=False) or ""
    m = re.search(r"^(?:DISTVERSION|PORTVERSION)[ \t]*[?:]?=[ \t]*(\S+)", text, re.M)
    return m.group(1) if m else None


def make_version(read, port, depth=0):
    """The version of a port: AZBSD_UPSTREAM_VERSION, DISTVERSION or PORTVERSION of its
    Makefile with the variables that it and its Makefile.version set put in (www/node24:
    NODEJS_PORTVERSION; the JDK numbers of java/openjdk21), the numbers it starts with
    (21.0.9 of 21.0.9+10-1); a slave port without one: that of its MASTERDIR. None when it
    is not known there (a version of Mk/: lang/ruby34, py-sqlite3). A port of
    azsupport/ports whose version of upstream is a date has it in
    AZBSD_UPSTREAM_VERSION (AZSUPPORT_UPSTREAM_VERSION before 13.12.2026; 20260926, 2026.11.23)
    and that date as YYMMDD in
    PORTVERSION, the version of its package (aZ, 07.12.2026): the one of upstream is
    compared. read(path) is the text of a file of the tree, "" when there is none."""
    text = read(port + "/Makefile")
    if not text:
        return None
    text += "\n" + read(port + "/Makefile.version")
    var = {}
    for m in re.finditer(r"^(?:\.MAKEFLAGS:[ \t]*)?([A-Z][A-Z0-9_]*)[ \t]*[?:]?=[ \t]*([^#\n]*?)[ \t]*(?:#.*)?$", text, re.M):
        var.setdefault(m.group(1), m.group(2))
    v = (var.get("AZBSD_UPSTREAM_VERSION") or var.get("AZSUPPORT_UPSTREAM_VERSION") or var.get("DISTVERSION")
         or var.get("PORTVERSION"))
    if not v:
        m = re.search(r"^MASTERDIR[ \t]*[?:]?=[ \t]*\$\{\.CURDIR\}/\.\./(\.\./)?([\w.+-]+(?:/[\w.+-]+)?)/?[ \t]*$",
                      text, re.M)
        if not m or depth > 2:
            return None
        master = m.group(2) if m.group(1) else "%s/%s" % (port.split("/")[0], m.group(2))
        return make_version(read, master, depth + 1)
    for _ in range(5):
        v = re.sub(r"\$\{([A-Z][A-Z0-9_]*)\}", lambda x: var.get(x.group(1), x.group(0)), v)
    m = re.match(r"(\d+(?:\.\d+){0,3})(?![.\d$\w])", v)
    return m.group(1) if m else None


def port_copies():
    """{official port: port of ours} of the "port" rows with the 5th column "version": a port of
    azsupport/ports that is a copy of the official one at its version."""
    return {r[1]: r[3] for r in conf("upstream.conf") if r[0] == "port" and len(r) > 4 and r[4] == "version"}


def check_port_version(git, port, mine):
    """A version of the official port newer than that of the port of ours that copies it:
    the finding, {} when there is none, None when the versions are not known."""
    def official(path):
        return run(["git", "show", "main:" + path], cwd=git, check=False) or ""

    def ours_file(path):
        p = os.path.join(PORTS_DIR, path)
        if not os.path.isfile(p):
            return ""
        with open(p, encoding="utf-8", errors="replace") as f:
            return f.read()

    if not os.path.isdir(PORTS_DIR):
        return None
    pv, ov = make_version(official, port), make_version(ours_file, mine)
    if pv and not ov and re.search(r"^AZBSD_OFFICIAL[ \t]*[?:]?=", ours_file(mine + "/Makefile"), re.M):
        return {}
    if not pv or not ov or not vkey(pv) or not vkey(ov):
        warn("%s: no versions to compare (official %s, %s of ours %s)" % (port, pv, mine, ov))
        return None
    if vkey(pv) <= vkey(ov):
        return {}
    return {
        "key": "portver:%s:%s" % (port, pv),
        "kind": "ports",
        "title": "FreeBSD ports: %s is at %s (ours: %s)" % (port, pv, ov),
        "body": "freebsd-ports `%s` (main) has version %s; `%s` of azsupport/ports, a copy of it at its "
                "version (the row `port %s` of `freebsd/upstream.conf`, its column \"version\"), has %s.\n\n"
                "After the review: `%s` to %s as the official port has it (its distinfo, its patches, what "
                "changed in its Makefile: [the history of the port](%s/commits/main/%s)); the next check closes "
                "this issue." % (port, pv, mine, port, ov, mine, pv, PORTS_URL, port),
    }


def check_distinfo(git):
    """A release file in the distinfo of the port that the bundle has not (not when
    the bundle is ahead of the port: brotli 1.2.1 before archivers/brotli took it)."""
    findings, checked = [], set()
    for name, version, port, distfile, sha, where in bundled_dists():
        text = run(["git", "show", "main:%s/distinfo" % port], cwd=git, check=False)
        if not text:
            continue  # gone: check_ports reports a followed port that moved away
        checked.add("dist:%s:" % port)
        dists = re.findall(r"^SHA256 \((.+)\) = ([0-9a-f]{64})$", text, re.M)
        if (distfile, sha) in dists:
            continue
        pv, bv = vkey(port_version(git, port)), vkey(version)
        if pv and bv and pv < bv:
            log("%s: the bundle (%s) is ahead of %s (%s)" % (name, version, port, port_version(git, port)))
            continue
        main_file = next((f for f, _s in dists if "testdata" not in f), dists[0][0] if dists else "?")
        lines = ["freebsd-ports `%s` has (distinfo of `main`):" % port, ""]
        lines += ["- `%s` SHA-256 `%s`" % (f, s) for f, s in dists]
        lines += ["", "Bundled: %s %s, `%s` SHA-256 `%s` (`%s`)." % (name, version, distfile, sha, where), "",
                  "To take it: in `%s` set the version, the release file and its SHA-256 as in the port, bring "
                  "a patch of `freebsd/curl/` up to date if there is one, then run the build test; the next check "
                  "closes this issue. Not wanted: close it." % where]
        findings.append({
            "key": "dist:%s:%s" % (port, hashlib.sha256(text.encode()).hexdigest()[:12]),
            "kind": "ports",
            "title": "FreeBSD ports: %s has %s (bundled: %s)" % (port, main_file.rsplit("/", 1)[-1], distfile.rsplit("/", 1)[-1]),
            "body": "\n".join(lines),
        })
    return findings, checked


def series_next(target):
    """The number of the next patch of the series of a target: freebsd/patches/<target>/backport-NNN-*.patch."""
    nums = [int(os.path.basename(p)[9:12]) for p in glob.glob(os.path.join(ROOT, "freebsd", "patches", target,
                                                                          "backport-[0-9][0-9][0-9]-*.patch"))]
    return "%03d" % (max(nums) + 1 if nums else 1)


def check_remi_security(workdir):
    """The rows of freebsd/remi.conf: the commits of Remi Collet's security branch of an end-of-life version
    after the one reviewed, a source of the patches of the series of that version (the branch freebsd/<target>
    is its last php-src release with them): an issue to review them into patches, not to take his branch."""
    findings, checked = [], set()
    if not os.path.exists(conf_file("remi.conf")):
        return findings, checked
    for target, url, branch, reviewed in (r[:4] for r in conf("remi.conf") if len(r) >= 4):
        web = url[:-4] if url.endswith(".git") else url
        g = os.path.join(workdir, "remi-security")
        ref = "refs/remi/%s" % branch
        try:
            if not os.path.isdir(g):
                run(["git", "init", "-q", "--bare", g])
            # the last commits only, without trees: enough to list what came after the commit reviewed
            p = subprocess.run(["git", "fetch", "-q", "--no-tags", "--depth=300", "--filter=tree:0", url,
                                "+refs/heads/%s:%s" % (branch, ref)], cwd=g, capture_output=True, text=True,
                               env=GIT_ENV, timeout=300)
            if p.returncode:
                raise RuntimeError(p.stderr.strip()[-300:])
        except (RuntimeError, OSError, subprocess.TimeoutExpired) as e:
            if "couldn't find remote ref" not in str(e):
                warn("Remi %s %s: %s" % (target, branch, e))  # the source is down: leave its issue alone
                continue
            checked.add("remi-security:%s:" % target)
            findings.append({"key": "remi-security:%s:%s:gone" % (target, reviewed), "kind": "eol",
                             "title": "Remi: %s, the branch is gone" % branch,
                             "body": "Remi Collet's branch `%s` of [%s](%s), a source of the fixes of `freebsd/%s` "
                                     "(`freebsd/remi.conf`), is not there any more. The patches of the series stay "
                                     "as they are; the row of %s in `freebsd/remi.conf` goes when no new branch "
                                     "takes its place." % (branch, web[len("https://github.com/"):], web, target,
                                                           target)})
            continue
        checked.add("remi-security:%s:" % target)
        head = run(["git", "rev-parse", ref], cwd=g).strip()
        if head.startswith(reviewed):
            continue
        known = run(["git", "rev-parse", "--verify", "-q", reviewed + "^{commit}"], cwd=g, check=False).strip()
        rng = "%s..%s" % (known, ref) if known else ref
        out = run(["git", "log", "--format=%H%x09%as%x09%an%x09%s", "-n", "100", rng], cwd=g)
        commits = [l.split("\t", 3) for l in out.splitlines() if l.count("\t") >= 3]
        nxt = series_next(target)
        lines = ["Commits of Remi Collet's branch [`%s`](%s/tree/%s) after `%s` (newest first), the one the series of "
                 "`freebsd/%s` was reviewed up to (`freebsd/remi.conf`):" % (branch, web, branch, reviewed[:12],
                                                                              target), ""]
        if not known:
            lines += ["**`%s` is not among the last 300 commits of the branch** (the branch rewritten, or more "
                      "commits than that): review the branch against the series whole; its last commits:"
                      % reviewed[:12], ""]
        for sha, day, author, subject in commits:
            lines.append("- [`%s`](%s/commit/%s) %s %s: %s" % (sha[:12], web, sha, day, author,
                                                                 subject.replace("|", "\\|")))
        lines += ["", "`freebsd/%s` is the last php-src release of PHP %s with the fixes after it as patches of this "
                      "fork, `freebsd/patches/%s/backport-NNN-*.patch`, each with its origin; his branch is one of "
                      "their sources. To review: each commit of code into a patch `backport-%s-*.patch` and on (the "
                      "php-src commit it ports and who adapted it, or who wrote it, in its `Origin:` line; compared "
                      "code against code with ours where a patch of ours fixes the same), NEWS and README left out; "
                      "then the newest commit reviewed into the row of %s in `freebsd/remi.conf`. The next check "
                      "closes this issue." % (target, target, target, nxt, target)]
        n = len(commits)
        findings.append({"key": "remi-security:%s:%s" % (target, reviewed), "kind": "eol",
                         "title": ("Remi: %s, %d commit%s after %s: review into patches" % (
                                       branch, n, "" if n == 1 else "s", reviewed[:12]) if known else
                                   "Remi: %s, %s not found: review the branch into patches" % (branch, reviewed[:12])),
                         "body": "\n".join(lines)[:BODY_LIMIT]})
    return findings, checked


def check_php_eol(workdir):
    """The end of security support of the branches we take from the php-src tags, and the commits of Remi
    Collet's security branches of the end-of-life versions after the one reviewed (check_remi_security)."""
    findings, checked = check_remi_security(workdir)
    try:
        branches = json.loads(http(PHP_BRANCHES))
        ends = {b["branch"]: b.get("security_support_end") for b in branches}
    except Exception as e:
        warn("php.net branches: %s" % e)
        return findings, checked
    try:
        out = run(["git", "ls-remote", "--heads", REMI_SECURITY])
        remi = sorted(l.split("refs/heads/", 1)[1] for l in out.splitlines() if "refs/heads/" in l)
    except RuntimeError as e:
        warn("remicollet/php-src-security: %s" % e)
        remi = None
    reviewed = {r[0] for r in conf("remi.conf")} if os.path.exists(conf_file("remi.conf")) else set()
    today = datetime.date.today()
    for target, _url, ref, _port, _portrev in conf("targets.conf"):
        checked.add("php-eol:%s" % target)
        if not ref.startswith("latest-tag:") or not ends.get(target) or target in reviewed:
            continue  # php.net does not know it, or its fixes after the last release are reviewed already
        end = datetime.date.fromisoformat(ends[target][:10])
        left = (end - today).days
        if left > EOL_NOTICE_DAYS:
            continue
        branch = [b for b in (remi or []) if b.startswith("PHP-%s-security-backports" % target)]
        when = end.strftime("%d.%m.%Y")
        lines = [
            "PHP %s: security support %s %s ([php.net](https://www.php.net/supported-versions.php)). "
            "After it php-src has no more %s releases: `freebsd/%s` stays on the last one (`%s` in "
            "`freebsd/targets.conf`), and the security fixes that come after it go into `freebsd/patches/%s/` as "
            "the numbered series `backport-NNN-*.patch`, each with its origin (the php-src commit, who adapted it, "
            "or who wrote it), as for 5.6, 7.4 and 8.1." % (target, "ends on" if left >= 0 else "ended on", when,
                                                             target, target, ref, target),
            "",
        ]
        if branch:
            lines.append("Remi Collet's backports have [`%s`](%s/tree/%s), one of the sources of these fixes: a row "
                         "`%s %s.git %s <commit>` in `freebsd/remi.conf`, with the last commit of his branch that the "
                         "series has, makes this check list his commits after it for the review, and closes this "
                         "issue." % (branch[0], REMI_SECURITY, branch[0], target, REMI_SECURITY, branch[0]))
        elif remi is None:
            lines.append("The branches of %s could not be read this time." % REMI_SECURITY)
        else:
            lines.append("Remi Collet's backports (%s) have no PHP-%s-security-backports branch yet; this issue says "
                         "so when one comes (a source of these fixes then: a row in `freebsd/remi.conf`)."
                         % (REMI_SECURITY, target))
        title = "PHP %s: security support %s %s" % (target, "ends" if left >= 0 else "ended", when)
        if branch:
            title += ", Remi has %s" % branch[0]
        findings.append({"key": "php-eol:%s" % target, "kind": "eol", "title": title, "body": "\n".join(lines)})
    return findings, checked



def ci_tests(up, v, php):
    """The workflow files of the CI of an extension at the tag of release v that name
    PHP <php> as a version to test ('8.6', "8.6", 8.6-nts, [8.5, 8.6]); [] when none
    does or the tag cannot be read."""
    tag = up.tags.get(v)
    if not tag:
        return []
    if not os.path.isdir(up.git) or not ok(["git", "rev-parse", "-q", "--verify", "refs/tags/%s" % tag], cwd=up.git):
        up._from_tag(v)
    if not os.path.isdir(up.git):
        return []
    files = run(["git", "ls-tree", "--name-only", "refs/tags/%s" % tag, ".github/workflows/"],
                cwd=up.git, check=False).split()
    rx = re.compile(r"(?<![\w.])%s(?:\.\d+)?(?:-[a-z]+)?(?![\w.])" % re.escape(php))
    hits = []
    for f in files:
        if f.endswith((".yml", ".yaml")):
            text = run(["git", "show", "refs/tags/%s:%s" % (tag, f)], cwd=up.git, check=False)
            if rx.search(text):
                hits.append(f.rsplit("/", 1)[-1])
    return hits


def check_support(workdir):
    """support rows: "support <extension> <php> <ours>", a PECL extension of azsupport/ports
    that has no port for PHP <php> because none of its releases was for it: an issue when
    the newest final release of any line is (module docstring)."""
    findings, checked = [], set()
    urls, bundled, versions = {}, set(), {}
    for target, name, version, url, _tag, _origin in pecl_ports():
        urls.setdefault(name, url)
        bundled.add((target, name))
        versions.setdefault(name, set()).add(version)
    pins = {r[1]: r[2] for r in conf("upstream.conf") if r[0] == "pin"}
    for row in conf("upstream.conf"):
        if row[0] != "support":
            continue
        if len(row) < 4:
            warn("support: a row needs <extension> <php> <ours>: %s" % " ".join(row))
            continue
        name, php, ours = row[1], row[2], row[3]
        if name not in urls:
            warn("support %s %s: no PECL port of %s in azsupport/ports" % (name, php, name))
            continue
        if (php, name) in bundled:
            warn("support %s %s: azsupport/ports has a port of it for %s: the row can go" % (name, php, php))
            continue
        up = Upstream(name, urls[name], workdir)
        if not up.sources:
            continue
        checked.add("support:%s:%s" % (name, php))
        finals = sorted((v for v in up.versions() if up.stable(v)), key=vkey, reverse=True)
        if not finals:
            continue
        v = finals[0]
        rng = up.php_range(v)
        if rng and rng[1]:
            if not php_fits(php, rng):
                continue
            why = "its PHP: %s" % range_text(rng)
        else:
            ci = ci_tests(up, v, php)
            if not ci:
                continue
            why = "its PHP: %s, no upper bound; its CI at the tag tests PHP %s (`.github/workflows/`: %s)" % (
                range_text(rng), php, ", ".join("`%s`" % f for f in ci))
        tag, _commit = up.tag_commit(v)
        link = "[tag `%s`](%s/releases/tag/%s)" % (tag, up.url, tag) if tag else up.url
        current = sorted(versions.get(name, ()), key=vkey)
        pin = pins.get(name)
        lines = [
            "**%s %s** is for PHP %s (%s): %s." % (name, v, php, link, why),
            "",
            "azsupport/ports has %s %s for the other versions of PHP (its PECL ports), none for %s: it waits for "
            "an upstream release for %s, not ported here before upstream (aZ, 07.12.2026)." % (
                name, ", ".join(current) or "?", php, php),
        ]
        if pin and not (v == pin or v.startswith(pin + ".")):
            lines += ["", "Not of the series %s that `freebsd/upstream.conf` pins for %s: taking it is a move off the "
                          "pin, aZ's decision." % (pin, name)]
        lines += [
            "",
            "To take it: the port `<category>/php%s-%s` of azsupport/ports (Makefile.pecl with DISTVERSION `%s`, "
            "distinfo, files/ if it needs a fix), its build; then the row `support %s %s` of "
            "`freebsd/upstream.conf` goes. Not wanted: close this issue, the check does not reopen it." % (
                php.replace(".", ""), name, v, name, php),
        ]
        findings.append({"key": "support:%s:%s" % (name, php), "kind": "release",
                         "title": "%s %s is for PHP %s (bundled %s, not for %s)" % (
                             name, v, php, ", ".join(current) or "?", php),
                         "body": "\n".join(lines)})
    return findings, checked


def archive_members(body):
    """The names of the members of an archive (tar, compressed or not, or zip)."""
    if body[:4] == b"PK\x03\x04":
        with zipfile.ZipFile(io.BytesIO(body)) as z:
            return z.namelist()
    with tarfile.open(fileobj=io.BytesIO(body), mode="r:*") as t:
        return t.getnames()


def check_archives():
    """archive rows: "archive <name> <url> <member> <ours>", an archive whose name stays
    while its content changes with each release: an issue when a member matches <member>
    (a regular expression, whole)."""
    findings, checked = [], set()
    for row in conf("upstream.conf"):
        if row[0] != "archive":
            continue
        if len(row) < 5:
            warn("archive: a row needs <name> <url> <member> <ours>: %s" % " ".join(row))
            continue
        name, url, member, ours = row[1], row[2], row[3], row[4]
        try:
            body = http_bytes(url, timeout=300)
        except RuntimeError as e:
            warn("archive %s: %s" % (name, e))
            continue
        if body is None:
            warn("archive %s: %s is not there (HTTP 404)" % (name, url))
            continue
        try:
            names = archive_members(body)
        except Exception as e:  # noqa: BLE001
            warn("archive %s: %s: not an archive that can be read: %s" % (name, url, e))
            continue
        checked.add("archive:%s" % name)
        rx = re.compile(member)
        hits = sorted(n for n in names if rx.fullmatch(n))
        if not hits:
            continue
        lines = [
            "[`%s`](%s) (%d bytes, %d members) has %s, which the row `archive %s` of `freebsd/upstream.conf` "
            "waits for (for %s)." % (url.rsplit("/", 1)[-1], url, len(body), len(names),
                                     ", ".join("`%s`" % h for h in hits), name, ours),
            "",
            "Take it into %s (the version of the archive: its files, or the page of its upstream), then the row "
            "goes. Not wanted: close this issue, the check does not reopen it." % ours,
        ]
        findings.append({"key": "archive:%s" % name, "kind": "release",
                         "title": "%s: %s is there (for %s)" % (name, hits[0].rsplit("/", 1)[-1], ours),
                         "body": "\n".join(lines)})
    return findings, checked

# a row of an autoindex page (nginx): the name, its date, its size
AUTOINDEX_ROW = re.compile(r'<a href="([^"?/][^"]*)">[^<]*</a>\s+(\d{2}-[A-Za-z]{3}-\d{4} \d{2}:\d{2})\s+(\d+|-)')


def distinfo_files(port):
    """The files of the distinfo of a port of azsupport/ports (PORTS_DIR): {name: (size, sha256)}, the name
    without DIST_SUBDIR; None when the port has no distinfo (not in the tree yet)."""
    path = os.path.join(PORTS_DIR, port, "distinfo")
    if not os.path.isfile(path):
        return None
    files = {}
    with open(path) as f:
        for line in f:
            m = re.match(r"(SHA256|SIZE) \((.+)\) = (\S+)$", line.strip())
            if m:
                files.setdefault(m.group(2).rsplit("/", 1)[-1], {})[m.group(1)] = m.group(3)
    return {n: (int(v.get("SIZE", -1)), v.get("SHA256", "")) for n, v in files.items()}


def check_files():
    """files rows: "files <name> <url of a directory> <date> <ours>", the files of a directory of an upstream that
    carry no version (the dictionaries of the lemmatizers of Manticore Search: repository/morphology/ of
    repo.manticoresearch.com, de.pak.tgz and the others, for textproc/manticore-lemmatizer): an issue when the index
    of the directory (an autoindex page: name, date, size) has a file dated after <date> or a name whose stem (the
    part before its first dot: de of de.pak.tar.xz) no file of the distinfo of <ours> has (a new file of it), or
    when a file of that distinfo, fetched from the directory, is not there or has another size or SHA-256 (the
    same name, another content). After the review (a new version of <ours>: the date of its newest file, YYMMDD),
    move <date>."""
    findings, checked = [], set()
    for row in conf("upstream.conf"):
        if row[0] != "files":
            continue
        if len(row) < 5:
            warn("files: a row needs <name> <url of a directory> <date> <ours>: %s" % " ".join(row))
            continue
        name, url, since, ours = row[1], row[2], row[3], row[4]
        if not url.endswith("/"):
            warn("files %s: the url of a directory ends in /: %s" % (name, url))
            continue
        try:
            since_day = datetime.datetime.strptime(since, "%Y-%m-%d").date()
        except ValueError:
            warn("files %s: the date is YYYY-MM-DD: %s" % (name, since))
            continue
        ours_files = distinfo_files(ours)
        if not ours_files:
            warn("files %s: no distinfo of %s in %s: not checked" % (name, ours, PORTS_DIR))
            continue
        try:
            index = http_bytes(url, timeout=60)
        except RuntimeError as e:
            warn("files %s: %s" % (name, e))
            continue
        if index is None:
            warn("files %s: %s is not there (HTTP 404)" % (name, url))
            continue
        listed = {}
        for m in AUTOINDEX_ROW.finditer(index.decode("utf-8", "replace")):
            listed[urllib.parse.unquote(m.group(1))] = (
                datetime.datetime.strptime(m.group(2), "%d-%b-%Y %H:%M"), m.group(3))
        if not listed:
            warn("files %s: no file in the index of %s (not an autoindex page?)" % (name, url))
            continue
        stems = {n.split(".", 1)[0] for n in ours_files}
        newer = sorted(n for n, (d, _s) in listed.items() if d.date() > since_day)
        new_stems = sorted(n for n in listed if n.split(".", 1)[0] not in stems)
        changed, failed = [], False
        for n, (size, sha) in sorted(ours_files.items()):
            try:
                body = http_bytes(url + urllib.parse.quote(n), timeout=600)
            except RuntimeError as e:
                warn("files %s: %s: %s" % (name, n, e))
                failed = True
                continue
            if body is None:
                changed.append("`%s`: not there (HTTP 404)" % n)
                continue
            got = hashlib.sha256(body).hexdigest()
            if len(body) != size or got != sha:
                changed.append("`%s`: %d bytes, SHA-256 `%s` (the distinfo: %d bytes, `%s`)" % (n, len(body), got, size, sha))
        if failed:
            continue
        checked.add("files:%s" % name)
        if not (newer or new_stems or changed):
            continue
        lines = ["The files of [%s](%s), which carry no version, against the row `files %s` of "
                 "`freebsd/upstream.conf` (%s) and the distinfo of %s:" % (url, url, name, since, ours), ""]
        lines += ["- dated after %s: %s" % (since, ", ".join(
            "`%s` (%s, %s bytes)" % (n, listed[n][0].strftime("%d.%m.%Y %H:%M"), listed[n][1]) for n in newer))] if newer else []
        lines += ["- not of the files of %s (a new one): %s" % (ours, ", ".join("`%s`" % n for n in new_stems))] if new_stems else []
        lines += ["- %s" % c for c in changed]
        lines += ["", "Take them into %s: its distinfo, its version (the date of its newest file, YYMMDD) and its "
                      "DIST_SUBDIR; then move the date of the row. Not wanted: close this issue, the check does not "
                      "reopen it." % ours]
        findings.append({"key": "files:%s:%s" % (name, hashlib.sha256(("%s|%s|%s" % (newer, new_stems, changed)).encode()).hexdigest()[:12]),
                         "kind": "release",
                         "title": "%s: the files of %s changed (for %s)" % (name, url.rstrip("/").rsplit("/", 1)[-1], ours),
                         "body": "\n".join(lines)})
    return findings, checked


def port_finding(git, port, rev, kept, commits, moved, base):
    lines = []
    if moved:
        lines += ["**%s was moved or removed** on %s: %s%s." % (
            port, moved[2] if len(moved) > 2 else "?", moved[3] if len(moved) > 3 else "",
            " (new place: `%s`)" % moved[1] if len(moved) > 1 and moved[1] else ""), ""]
    elif not commits:
        lines += ["**%s is gone** from freebsd-ports and MOVED does not say where." % port, ""]
    if commits:
        lines += ["FreeBSD ports commits to `%s` after `%s` that change patches or the build "
                  "(newest first):" % (port, rev), ""]
        for sha, date, subject, files, patches, make in commits:
            short = [f[len(port) + 1:] if f.startswith(port + "/") else f for f in files]
            lines.append("- [`%s`](%s/commit/%s) %s %s (%s)" % (
                sha[:12], PORTS_URL, sha, date, subject.replace("|", "\\|"), ", ".join(short)))
        lines.append("")
        for sha, date, subject, files, patches, make in commits:
            if not (patches or make):
                continue
            diff = run(finding_diff(sha, port, patches, make), cwd=git)
            diff = diff.splitlines()
            more = len(diff) - 200
            lines += ["<details><summary><code>%s</code> %s</summary>" % (sha[:12], subject), "",
                      "```diff"] + diff[:200] + (["... %d more lines" % more] if more > 0 else []) + \
                     ["```", "", "</details>", ""]
    if not base and commits:
        lines += ["The reviewed revision `%s` is older than the fetched history, so these are all "
                  "commits of that time." % rev, ""]
    newest = commits[0][0][:12] if commits else "<new revision>"
    if kept == KEPT_BUNDLE % PORTS_CONF["deps.conf"]:
        lines += ["After the review, in azsupport/ports: take what /usr/local/azbsd needs (patches of the port for "
                  "a take line into `azbsd/azbsd/files/deps/<name>-<version>/`, of multimedia/ffmpeg into "
                  "`multimedia/ffmpeg/files/ffmpeg/` and of the ImageMagick ports into `graphics/imagemagick6/files/` "
                  "and `graphics/imagemagick7/files/` when they are not the port's own), then move the ports commit "
                  "of `azbsd/azbsd/files/deps.conf` to `%s` (the ports of all the libraries, FFmpeg and ImageMagick move "
                  "with it), then %s The next check closes this issue." % (newest, PORTS_STEPS % PORTS_BUILD)]
    elif "of azsupport/ports" in kept:
        lines += ["After the review: in azsupport/ports the port named there as it should be with this (its own "
                  "patches: drop those the official port has now), then set the reviewed revision (%s) of `%s` to "
                  "`%s`; the next check closes this issue." % (kept, port, newest)]
    else:
        lines += ["After the review: take what we need into `freebsd/pecl/` (or `freebsd/patches/<target>/` "
                  "for lang ports), then set the reviewed revision (%s) of `%s` to `%s`; the next check "
                  "closes this issue." % (kept, port, newest)]
    body = "\n".join(lines)
    if len(body) > BODY_LIMIT:
        body = body[:BODY_LIMIT] + "\n\n... (cut, see the commits above)"
    what = "%d commit%s to review" % (len(commits), "" if len(commits) == 1 else "s") if commits else "moved away"
    return {
        "key": "ports:%s:%s" % (port, rev),
        "kind": "ports",
        "title": "FreeBSD ports: %s, %s after %s" % (port, what, rev[:12]),
        "body": body,
    }


class Issues:
    """The issues of this check (label "upstream"), found by the mark in the body."""

    def __init__(self, repo):
        self.repo, self.known = repo, {}
        out = run(["gh", "api", "--paginate",
                   "repos/%s/issues?state=all&labels=upstream&per_page=100" % repo,
                   "--jq", ".[] | select(.pull_request == null) | {number, state, title, body} | tojson"])
        for line in out.splitlines():
            issue = json.loads(line)
            m = re.search(r"<!-- upstream-check: (\S+) -->", issue.get("body") or "")
            if m:
                self.known[m.group(1)] = issue
        for name, color, desc in (("upstream", "0e8a16", "Found by tools/upstream-check.py"),
                                  ("release", "1d76db", "A newer release of a bundled extension"),
                                  ("ports", "d93f0b", "FreeBSD ports changes to review"),
                                  ("eol", "b60205", "End of upstream support of a PHP branch we build")):
            ok(["gh", "api", "repos/%s/labels" % repo, "-f", "name=" + name,
                "-f", "color=" + color, "-f", "description=" + desc])

    def api(self, method, path, payload):
        """A request that writes; True when it went through. GitHub asks for a second
        between such requests (its secondary rate limit), and one that fails does not stop
        the others."""
        try:
            run(["gh", "api", "-X", method, "repos/%s/%s" % (self.repo, path), "--input", "-"],
                data=json.dumps(payload))
        except RuntimeError as e:
            warn("%s %s: %s" % (method, path, e))
            self.failed += 1
            ok = False
        else:
            ok = True
        time.sleep(1)
        return ok

    def sync(self, findings, checked):
        """Open, update and close the issues; the number of requests that failed."""
        owner = self.repo.split("/")[0]
        keys = set()
        self.failed = 0
        for f in findings:
            keys.add(f["key"])
            mark = MARK % f["key"]
            if f.get("point") and f["point"][2]:
                mark += "\n" + POINT_MARK % f["point"]
            body = "%s\n\ncc @%s\n\n%s\n\n%s" % (f["body"], owner, mark, FOOTER)
            issue, old = self.known.get(f["key"]), None
            if issue is None and f.get("legacy") and f.get("point"):
                # a row still dated: its issue of that day; a row converted from a day: its open issue of a day
                prefix = f["legacy"][:len(f["legacy"]) - len(f["point"][1])]
                old = f["legacy"] if f["legacy"] in self.known else None
                if old is None:
                    dated = sorted((i["number"], k) for k, i in self.known.items() if i["state"] == "open" and
                                   k.startswith(prefix) and is_day(k[len(prefix):]))
                    old = dated[-1][1] if dated else None
            if old and old != f["key"]:
                # the issue of the row when it was dated (its key: the day): it goes on under the point, closed or
                # open as it is (a closed one: not wanted), so the conversion opens no issue anew
                issue = self.known[old]
                keys.add(old)
                if self.api("PATCH", "issues/%d" % issue["number"], {"title": f["title"], "body": body}):
                    print("moved #%d to %s: %s" % (issue["number"], f["key"], f["title"]))
                    self.known[f["key"]] = dict(issue, title=f["title"], body=body)
                continue
            if issue is None:
                if self.api("POST", "issues", {"title": f["title"], "body": body,
                                               "labels": ["upstream", f["kind"]]}):
                    print("opened: %s" % f["title"])
            elif issue["state"] == "open" and (issue["body"] != body or issue["title"] != f["title"]):
                if self.api("PATCH", "issues/%d" % issue["number"], {"title": f["title"], "body": body}):
                    print("updated #%d: %s" % (issue["number"], f["title"]))
        for key, issue in self.known.items():
            if issue["state"] != "open" or key in keys:
                continue
            if not any(key.startswith(prefix) for prefix in checked):
                continue  # its source could not be checked this time: leave it
            if self.api("POST", "issues/%d/comments" % issue["number"],
                        {"body": "The check finds nothing for this any more: the PECL ports, a conf file or "
                                 "the reviewed revision has moved on, or a newer release has its own issue."}) and \
                    self.api("PATCH", "issues/%d" % issue["number"], {"state": "closed", "state_reason": "completed"}):
                print("closed #%d: %s" % (issue["number"], issue["title"]))
        return self.failed


def main():
    global PORTS_DIR, POLL_WORKERS
    ap = argparse.ArgumentParser(description="Releases of the PECL extensions of azsupport/ports and FreeBSD ports changes.")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--repo", default=os.environ.get("GITHUB_REPOSITORY", ""))
    ap.add_argument("--workdir")
    ap.add_argument("--days", type=int, default=180)
    ap.add_argument("--only", default="",
                    help="only these checks, separated by commas (%s)" % ", ".join(
                        ("releases", "bundles", "ports", "eol", "trees", "github", "pulls", "git", "upstreams", "defaults",
                         "debian", "launchpad", "cves", "distgit", "slackware", "remi", "arch", "suse", "support",
                         "archives")))
    ap.add_argument("--ports", default=PORTS_DIR,
                    help="a checkout of azsupport/ports, for the conf files of the bundles (default: ports/ here)")
    ap.add_argument("--workers", type=int, default=POLL_WORKERS,
                    help="the sources of the release, github, port and cve rows polled at a time (default %d)"
                         % POLL_WORKERS)
    args = ap.parse_args()
    PORTS_DIR = os.path.abspath(args.ports)
    POLL_WORKERS = max(1, args.workers)
    # a checkout of the ports of before 13.12.2026 (azsupport/azsupport, not azbsd/azbsd)
    if not os.path.exists(conf_file("deps.conf")) and os.path.exists(os.path.join(PORTS_DIR, PORTS_CONF_BEFORE)):
        PORTS_CONF["deps.conf"] = PORTS_CONF_BEFORE
    # a checkout of the ports of before 17.12.2026 (graphics/ImageMagick7, not graphics/imagemagick7)
    if not os.path.exists(conf_file("imagemagick.conf")) and os.path.exists(os.path.join(PORTS_DIR, PORTS_IM_CONF_BEFORE)):
        PORTS_CONF["imagemagick.conf"] = PORTS_IM_CONF_BEFORE
    if not all(os.path.exists(conf_file(c)) for c in PORTS_CONF):
        warn("no conf files of the bundles in %s (a checkout of azsupport/ports): azbsd, FFmpeg and ImageMagick "
             "are not checked this time" % PORTS_DIR)
    if not args.dry_run and not args.repo:
        ap.error("--repo (or $GITHUB_REPOSITORY) is needed unless --dry-run")
    workdir = args.workdir
    if not workdir:
        # a work directory of its own goes away at the end: the self-hosted runners of this repository keep
        # /tmp between the jobs, and each run left about half a gigabyte there
        workdir = tempfile.mkdtemp(prefix="upstream-check-")
        atexit.register(shutil.rmtree, workdir, True)
    os.makedirs(workdir, exist_ok=True)

    issues = None
    if not args.dry_run:
        try:
            issues = Issues(args.repo)
        except RuntimeError as e:
            sys.exit("cannot use the issues of %s: %s\nIssues must be on: https://github.com/%s/settings, "
                     "Features, Issues." % (args.repo, e, args.repo))

    pins = {r[1]: r[2] for r in conf("upstream.conf") if r[0] == "pin"}
    checks = (
        ("releases", lambda: check_releases(workdir, pins)),
        ("bundles", check_deps_releases),
        ("ports", lambda: check_ports(workdir, args.days)),
        ("eol", lambda: check_php_eol(workdir)),
        ("trees", lambda: check_trees(workdir)),
        ("github", check_github),
        ("pulls", check_pulls),
        ("git", lambda: check_git(workdir)),
        ("upstreams", check_release_rows),
        ("defaults", check_defaults),
        ("debian", check_debian),
        ("launchpad", check_launchpad),
        ("cves", check_cves),
        ("distgit", lambda: check_distgit(workdir)),
        ("slackware", check_slackware),
        ("remi", lambda: check_remi(workdir)),
        ("arch", check_arch),
        ("suse", check_suse),
        ("support", lambda: check_support(workdir)),
        ("archives", check_archives),
        ("files", check_files),
    )
    only = set(re.split(r"[\s,]+", args.only.strip())) if args.only and args.only.strip() else None
    if only and only - {n for n, _c in checks}:
        ap.error("--only: no check %s (checks: %s)" % (", ".join(sorted(only - {n for n, _c in checks})),
                                                        ", ".join(n for n, _c in checks)))
    findings, checked = [], set()
    for name, check in checks:
        if only and name not in only:
            continue
        started = time.time()
        more, checked_more = check()
        log("%s: %d finding%s, %d checked (%.0f s)" % (name, len(more), "" if len(more) == 1 else "s",
                                                      len(checked_more), time.time() - started))
        findings += more
        checked |= checked_more

    # no reference to an issue or pull request elsewhere, no mention (unlink_refs); the cap keeps the body
    # with what sync() adds under the 65536 characters GitHub takes
    for f in findings:
        f["title"], f["body"] = unlink_refs(f["title"], markdown=False), unlink_refs(f["body"])[:BODY_LIMIT + 4000]
    summary = ["- %s" % f["title"] for f in findings] or ["- nothing new"]
    print("\n".join(summary))
    # the rows still dated, with the point of their day (point_of): the input of their conversion
    if POINTS:
        print("\nThe rows still dated and the points of their days (%d):" % len(POINTS))
        print("\n".join("point\t%s\t%s\t%s" % x for x in sorted(set(POINTS))))
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as f:
            f.write("### Upstream check\n\n%s\n" % "\n".join(summary))
    if args.dry_run:
        for f in findings:
            print("\n==== %s  [%s]\n%s" % (f["title"], f["key"], f["body"]))
        return
    if issues.sync(findings, checked):
        sys.exit("%d requests to the issues of %s failed (see the warnings)" % (issues.failed, args.repo))


if __name__ == "__main__":
    main()
