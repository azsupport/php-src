#!/bin/sh
# shellcheck disable=SC2016
# (backticks in the printf formats below are markdown, not command substitution)
# sync.sh - maintain the freebsd/<target> branches of azsupport/php-src.
#
# For every target in freebsd/targets.conf:
#   1. resolve the upstream commit (Remi Collet's backport branch, or the newest
#      official php-src release tag of that minor version);
#   2. skip the target if freebsd/<target> already carries that upstream commit
#      and the same patch set (unless --force) - checked before any big fetch;
#      a tip that no release points at (a run stopped between the push and the
#      release) is built and released again;
#   3. rebuild freebsd/<target> = upstream
#        + one commit applying the curated FreeBSD ports patches
#        + commits for our build compatibility patches, the security backports
#          (for a version that is end-of-life upstream, from its last release tag:
#          the fixes that came after it, the numbered series backport-NNN-*.patch
#          with the origin of each in its head; freebsd/remi.conf names Remi
#          Collet's branch of the version, one of their sources), bundled curl
#          and PCRE, and the build options of this fork
#          (freebsd/patches/<target>/feature-*.patch); no PECL extension: each is
#          a port of its own in azsupport/ports, and tools/pecl.sh puts them into
#          ext/ for a build of PHP with them inside
#        + one commit adding the build id to the php -v banner (PHP_VERSION is
#          left untouched; php -v shows "... (fork: 261021-fbsd-802c2107)")
#        + one commit prepending FreeBSD notes to README.md;
#   4. push the branch and mirror the upstream ref under its original name;
#   5. build a release tarball (tools/makedist.sh) and publish it as a GitHub
#      release, plus a moving "freebsd-<target>-latest" release.
#
# The branch README and the dated release notes list the ports patches that are
# applied and, with the reason from freebsd/patches/<target>/SKIPPED, the ones that
# are not. Regular runs also bring the notes of up-to-date targets in step with
# this script (only releases whose notes differ are edited).
#
# Usage: run inside a git clone of azsupport/php-src (remote 'origin'):
#   tools/sync.sh [--local] [--force] [--no-release] [--check] [--notes] [target ...]
#     --local       build branches locally only: no push, no releases
#     --force       rebuild even if nothing changed upstream
#     --no-release  push branches but do not build tarballs or releases
#     --check       only report which targets are up to date (no fetch, no push);
#                   with --notes, print the notes instead of updating the releases
#     --notes       only rewrite the notes of the releases of the current branch
#                   tips (no rebuild); the tips must carry the current patch set
#
# Environment:
#   FETCH_DEPTH     limit the upstream fetch depth (default: full history, which
#                   keeps pushes valid when the fork lacks new upstream history)
#   GH_REPO         repository for releases and API calls (default:
#                   $GITHUB_REPOSITORY or azsupport/php-src); needs gh + GH_TOKEN
#   GIT_AUTHOR_NAME / GIT_AUTHOR_EMAIL   commit identity (default: aZ)
#   EXTRA_TRAILERS  extra lines appended to generated commit messages
#   DIST_DIR        where tarballs are built (default: ./.sync-dist)

set -eu

# Bump when the generated branch content changes (commit layout, README block),
# so that every branch is rebuilt once. Tooling-only changes must not bump it;
# wording changes of the README block reach a branch with its next rebuild.
# 9: no PECL extension in ext/ (ports of their own in azsupport/ports).
layout_version=9

main_dir="$(cd "$(dirname "$0")/.." && pwd)"
conf="$main_dir/freebsd/targets.conf"
# curl for --with-curl=bundled (ext/curl/libcurl, the libraries it needs in
# ext/curl/deps): releases, patch, build script, hook; tools/curl-sources.sh puts
# the sources into the tree.
curl_conf="$main_dir/freebsd/curl.conf"
curl_deps_conf="$main_dir/freebsd/curl-deps.conf"
curl_dir="$main_dir/freebsd/curl"
# PCRE instead of the copy upstream bundles: release, import scripts, test fixes.
pcre_conf="$main_dir/freebsd/pcre.conf"
pcre_dir="$main_dir/freebsd/pcre"
# Remi Collet's security branches, a source of the fixes of the end-of-life versions (the
# README and the release notes name the one of the target; not part of the build).
remi_conf="$main_dir/freebsd/remi.conf"
gh_repo="${GH_REPO:-${GITHUB_REPOSITORY:-azsupport/php-src}}"
dist_dir="${DIST_DIR:-$(pwd)/.sync-dist}"
local_only=0 force=0 release=1 check_only=0 notes_only=0
while [ $# -gt 0 ]; do
    case "$1" in
        --local) local_only=1; release=0 ;;
        --check) check_only=1; release=0 ;;
        --force) force=1 ;;
        --no-release) release=0 ;;
        --notes) notes_only=1; release=0 ;;
        -*) printf '%s\n' "sync: unknown option $1" >&2; exit 2 ;;
        *) break ;;
    esac
    shift
done
want="$*"

export GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-aZ}"
export GIT_AUTHOR_EMAIL="${GIT_AUTHOR_EMAIL:-github@azsupport.com}"
export GIT_COMMITTER_NAME="${GIT_COMMITTER_NAME:-$GIT_AUTHOR_NAME}"
export GIT_COMMITTER_EMAIL="${GIT_COMMITTER_EMAIL:-$GIT_AUTHOR_EMAIL}"

# The date in the names of the releases, their tags and tarballs and in the build id:
# YYMMDD (UTC), as every dated name of azsupport since 07.12.2026; the releases made
# before have YYYYMMDD and keep it (freebsd-8.4-20261205-6c4c8ecd)
today="$(date -u +%y%m%d)"
today_human="$(date -u +%d.%m.%Y)"

# The backports applied to the target being processed (one path per line).
bp_list="$(mktemp)"
trap 'rm -f "$bp_list"' EXIT

log() { printf '[sync] %s\n' "$*"; }
short() { printf '%s' "$1" | cut -c1-"${2:-12}"; }

sha256_of() {   # SHA-256 of stdin
    if command -v sha256sum >/dev/null 2>&1; then sha256sum | cut -c1-64; else sha256 -q; fi
}

# GitHub turns "#<n>", "GH-<n>", "<owner>/<repo>#<n>" and the URL of an issue or a pull
# request in a commit message into a reference, and in a commit pushed to this fork a
# number that no issue of the fork has is the issue or pull request of php/php-src with
# that number: every commit pushed (each rebuild of a branch) puts a line "azsupport
# added a commit that references this issue" on its page (15.12.2026). The patch headers
# keep their text (files make no reference); what this script writes from them into a
# commit message or the notes of a release (where GitHub links them too) goes through
# this filter: "GH 25742", "# 77284", "php/php-src GH 19388", and the URL through
# redirect.github.com (GitHub's way to link without a backlink). Any other URL stays as
# it is; the README block (it goes into the tarball) and the commit "README: describe"
# (this script reads its trailers back) do not go through it.
unlink_refs() {
    awk '
    function ghurl(u) {
        if (u ~ /^https?:\/\/(www\.)?github\.com\/[A-Za-z0-9][A-Za-z0-9-]*\/[A-Za-z0-9_.-]+\/(issues|pull|pulls|discussions)\/[0-9]/)
            sub(/:\/\/(www\.)?github\.com\//, "://redirect.github.com/", u)
        return u
    }
    function plain(s,    out, pre) {
        out = ""
        while (match(s, /[A-Za-z0-9][A-Za-z0-9-]*\/[A-Za-z0-9_.-]+#[0-9]/)) {
            out = out substr(s, 1, RSTART + RLENGTH - 3) " GH "
            s = substr(s, RSTART + RLENGTH - 1)
        }
        s = out s
        out = ""
        while (match(s, /[Gg][Hh]-[0-9]/)) {
            pre = RSTART > 1 ? substr(s, RSTART - 1, 1) : ""
            out = out substr(s, 1, RSTART + 1) (pre ~ /[A-Za-z0-9]/ ? "-" : " ")
            s = substr(s, RSTART + 3)
        }
        s = out s
        out = ""
        while (match(s, /#[0-9]/)) {
            pre = RSTART > 1 ? substr(s, RSTART - 1, 1) : ""
            out = out substr(s, 1, RSTART) (pre == "&" ? "" : " ")
            s = substr(s, RSTART + 1)
        }
        return out s
    }
    {
        rest = $0
        line = ""
        while (match(rest, /https?:\/\/[^ \t<>"`()]+/)) {
            a = RSTART
            n = RLENGTH
            line = line plain(substr(rest, 1, a - 1)) ghurl(substr(rest, a, n))
            rest = substr(rest, a + n)
        }
        print line plain(rest)
    }'
}

# Hash of everything a branch build is made of. SKIPPED is documentation only and
# deliberately not part of it.
patchset_of() {
    {
        cat "$patch_dir"/patch-*
        for c in "$patch_dir"/compat-*.patch; do if [ -f "$c" ]; then cat "$c"; fi; done
        for b in "$patch_dir"/backport-*.patch; do if [ -f "$b" ]; then cat "$b"; fi; done
        for f in "$patch_dir"/feature-*.patch; do if [ -f "$f" ]; then cat "$f"; fi; done
        curl_entry
        if has_curl; then
            for f in "$curl_dir"/* "$curl_deps_conf" "$main_dir/tools/curl-sources.sh"; do if [ -f "$f" ]; then cat "$f"; fi; done
        fi
        pcre_entry
        if has_pcre; then
            for f in "$pcre_dir"/*; do if [ -f "$f" ]; then cat "$f"; fi; done
        fi
        printf '%s\n' "$target $url $ref $port $portrev layout=$layout_version"
    } | sha256_of
}

# Print "<commit-sha> <full-ref>" for a target's upstream (tags are peeled).
resolve_upstream() {
    url="$1" ref="$2"
    case "$ref" in
        latest-tag:*)
            prefix="${ref#latest-tag:}"
            tag="$(git ls-remote --tags --refs "$url" "refs/tags/${prefix}*" \
                   | awk '{print $2}' | sed 's#^refs/tags/##' \
                   | grep -E "^${prefix}[0-9]+\$" | sort -t. -k3,3n | tail -1)"
            [ -n "$tag" ] || return 1
            lines="$(git ls-remote --tags "$url" "refs/tags/$tag" "refs/tags/$tag^{}")"
            sha="$(printf '%s\n' "$lines" | awk '$2 ~ /\^\{\}$/ {print $1}')"
            [ -n "$sha" ] || sha="$(printf '%s\n' "$lines" | awk 'NR == 1 {print $1}')"
            printf '%s refs/tags/%s\n' "$sha" "$tag"
            ;;
        refs/heads/*)
            printf '%s %s\n' "$(git ls-remote "$url" "$ref" | awk 'NR == 1 {print $1}')" "$ref"
            ;;
        *) return 1 ;;
    esac
}

# Commit message of the current freebsd/<target> tip on GitHub, without fetching trees.
current_message() {
    tip="$(git ls-remote origin "refs/heads/$1" | awk 'NR == 1 {print $1}')"
    [ -n "$tip" ] || return 1
    gh api "repos/$gh_repo/git/commits/$tip" --jq .message
}

# Upstream description for the README and the release notes.
upstream_info() {
    up_web="${url%.git}"
    case "$up_ref" in
        refs/tags/*)
            up_name="${up_ref#refs/tags/}"
            if has_series; then
                summary="PHP $target is end-of-life upstream. This branch is its last official release ([php/php-src](https://github.com/php/php-src), tag \`$up_name\`) with the security fixes that came after it, as patches of this fork, each with its origin: the commits of php-src, adapted where the old code needs it, and the fixes of the branches that went on with PHP $target$(remi_among); plus a few FreeBSD ports patches, for building PHP $target by hand on FreeBSD."
            else
                summary="Official PHP $php_ver release ([php/php-src](https://github.com/php/php-src), tag \`$up_name\`) plus a few FreeBSD ports patches, for building PHP by hand on FreeBSD."
            fi
            ;;
        *)
            up_name="${up_ref#refs/heads/}"
            summary="PHP $target is end-of-life upstream. This branch follows Remi Collet's community security backports ([remicollet/php-src-security](https://github.com/remicollet/php-src-security), branch \`$up_name\`) and adds a few FreeBSD ports patches, for building PHP $target by hand on FreeBSD."
            ;;
    esac
    up_link="[${up_web#https://github.com/} \`$up_name\`]($up_web/tree/$up_name)"
}

port_url() { printf 'https://github.com/freebsd/freebsd-ports/tree/%s/lang/%s/files' "$portrev" "$port"; }

# Applied and not applied ports files as markdown lists. $1 is a line prefix
# ("> " inside the README block); the reasons come from SKIPPED, and files that
# share a reason are listed on one line.
ports_notes() {
    printf '%s**Applied** (commit "Apply curated FreeBSD ports patches"):\n%s\n' "$1" "${1% }"
    for p in "$patch_dir"/patch-*; do
        printf '%s- `%s` (`%s`): %s\n' "$1" "${p##*/}" \
            "$(grep -m1 '^+++ ' "$p" | awk '{print $2}')" \
            "$(sed -n 's/^Description: //p' "$p" | head -1)"
    done
    if [ -f "$patch_dir/SKIPPED" ]; then
        printf '%s\n%s**Not applied:**\n%s\n' "${1% }" "$1" "${1% }"
        grep -vE '^[[:space:]]*(#|$)' "$patch_dir/SKIPPED" | awk -v pfx="$1" '
            {
                i = index($0, ": ")
                f = "`" substr($0, 1, i - 1) "`"
                r = substr($0, i + 2)
                if (r in files) files[r] = files[r] ", " f
                else { order[++n] = r; files[r] = f }
            }
            END { for (k = 1; k <= n; k++) printf "%s- %s: %s\n", pfx, files[order[k]], order[k] }'
    fi
}

compat_notes() {   # $1: line prefix; build compatibility patches of the target
    for p in "$patch_dir"/compat-*.patch; do
        [ -f "$p" ] || continue
        printf '%s- `%s`: %s (%s)\n' "$1" "${p##*/}" \
            "$(sed -n 's/^Description: //p' "$p" | head -1)" "$(sed -n 's/^Origin: //p' "$p" | head -1)"
    done
}
has_compat() { for p in "$patch_dir"/compat-*.patch; do [ -f "$p" ] && return 0; done; return 1; }

feature_notes() {   # $1: line prefix; build options of this fork for the target
    for p in "$patch_dir"/feature-*.patch; do
        [ -f "$p" ] || continue
        printf '%s- `%s`: %s\n' "$1" "$(sed -n 's/^Option: //p' "$p" | head -1)" \
            "$(sed -n 's/^Description: //p' "$p" | head -1)"
    done
}
has_features() { for p in "$patch_dir"/feature-*.patch; do [ -f "$p" ] && return 0; done; return 1; }

backports_notes() {   # $1: line prefix; $2: "series" (the numbered series only) or "other" (the rest)
    while IFS= read -r p; do
        case "${2:-}" in
            series) is_series "$p" || continue
                    printf '%s- `%s`: %s (%s)\n' "$1" "$(series_number "$p")" \
                        "$(sed -n 's/^Description: //p' "$p" | head -1)" "$(sed -n 's/^Origin: //p' "$p" | head -1)"
                    continue ;;
            other) if is_series "$p"; then continue; fi ;;
        esac
        printf '%s- %s (%s)\n' "$1" \
            "$(sed -n 's/^Description: //p' "$p" | head -1)" "$(sed -n 's/^Origin: //p' "$p" | head -1)"
    done < "$bp_list"
}

# The security fixes that came after the last release of a PHP version that is end-of-life
# upstream: the numbered series freebsd/patches/<target>/backport-NNN-*.patch, made from the
# commits of php-src and of the branches that went on with that version (Remi Collet's security
# backports among them, freebsd/remi.conf), each with its origin in its head: the php-src commit
# and who adapted it, or who wrote it. Applied in the commit "Backport security fixes", before
# the other backports of the target.
is_series() { case "${1##*/}" in backport-[0-9][0-9][0-9]-*) return 0 ;; esac; return 1; }
series_number() { n="${1##*/backport-}"; printf '%s' "${n%%-*}"; }
has_series() {
    while IFS= read -r p; do if is_series "$p"; then return 0; fi; done < "$bp_list"
    return 1
}
has_other_backports() {
    while IFS= read -r p; do if ! is_series "$p"; then return 0; fi; done < "$bp_list"
    return 1
}
series_count() { grep -c '/backport-[0-9][0-9][0-9]-[^/]*$' "$bp_list" || true; }

# Remi Collet's security branch of the target in freebsd/remi.conf, as a markdown link; empty
# when the target has none.
remi_link() {
    if [ -f "$remi_conf" ]; then
        awk -v t="$target" '!/^[[:space:]]*#/ && $1 == t { print $2, $3; exit }' "$remi_conf" | while read -r u b; do
            w="${u%.git}"
            printf '[%s `%s`](%s/tree/%s)' "${w#https://github.com/}" "$b" "$w" "$b"
        done
    fi
}
remi_among() {   # ", Remi Collet's community security backports (<link>) among them", or nothing
    rl="$(remi_link)"
    if [ -n "$rl" ]; then printf ", Remi Collet's community security backports (%s) among them" "$rl"; fi
}

# The series in short, for the release notes (their text takes up to 125000 characters, and the
# list of 5.6 with descriptions and origins is two thirds of that): a line per patch with its
# identifiers (the bug, GHSA, GitHub issue or CVE its description starts with, and the CVE and
# GHSA ids named further on), the patches without one on a line of their own.
series_short() {   # $1: line prefix
    while IFS= read -r p; do
        is_series "$p" || continue
        printf '%s\t%s\n' "$(series_number "$p")" "$(sed -n 's/^Description: //p' "$p" | head -1)"
    done < "$bp_list" | awk -F '\t' -v pfx="$1" '
        function ids(s,    out, x) {
            out = ""
            while (match(s, /CVE-[0-9][0-9][0-9][0-9]-[0-9]+|GHSA-[0-9a-z][0-9a-z][0-9a-z][0-9a-z]-[0-9a-z][0-9a-z][0-9a-z][0-9a-z]-[0-9a-z][0-9a-z][0-9a-z][0-9a-z]/)) {
                x = substr(s, RSTART, RLENGTH)
                if (index(", " out ", ", ", " x ", ") == 0) out = out (out == "" ? "" : ", ") x
                s = substr(s, RSTART + RLENGTH)
            }
            return out
        }
        {
            d = $2
            i = index(d, ": ")
            h = i > 0 ? substr(d, 1, i - 1) : ""
            if (h !~ /^([Bb]ug #|GHSA-|CVE-|GH-)/) h = ""
            if (h != "") {
                n = split(ids(substr(d, i + 2)), more, ", ")
                also = ""
                for (k = 1; k <= n; k++) if (index(h, more[k]) == 0) also = also (also == "" ? "" : ", ") more[k]
                x = h (also == "" ? "" : "; also " also)
            } else x = ids(d)
            if (x == "") other = other (other == "" ? "" : ", ") "`" $1 "`"
            else printf "%s- `%s` %s\n", pfx, $1, x
        }
        END { if (other != "") printf "%s- no CVE, GHSA or bug number (hardening, tests, build): %s\n", pfx, other }'
}

# curl for --with-curl=bundled (freebsd/curl.conf): "version url sha256" of the target.
curl_entry() {
    if [ -f "$curl_conf" ]; then awk -v t="$target" '$1 == t { print $2, $3, $4 }' "$curl_conf"; fi
}
has_curl() { [ -n "$(curl_entry)" ]; }
curl_notes() {   # $1: line prefix
    curl_entry | while read -r v u s; do
        cpatch="$curl_dir/curl-$v.patch"
        extra=""
        if [ -f "$cpatch" ]; then extra="; patch \`${cpatch##*/}\` (freebsd-ports): $(sed -n 's/^Description: //p' "$cpatch" | head -1)"; fi
        libs="$(awk '!/^#/ && NF >= 7 && $1 != "psl-list" { printf "%s%s %s", (n++ ? ", " : ""), $1, $2 }' "$curl_deps_conf")"
        psl="$(awk '!/^#/ && $1 == "psl-list" { print substr($2, 7, 2) "." substr($2, 5, 2) "." substr($2, 1, 4) }' "$curl_deps_conf")"
        printf '%s- curl %s ([release tarball](%s), SHA-256 `%s`) in `ext/curl/libcurl`%s, and the libraries it needs in `ext/curl/deps`: %s, with the public suffix list of %s (their upstream release files, [`freebsd/curl-deps.conf`](https://github.com/%s/blob/HEAD/freebsd/curl-deps.conf)). `--with-curl=bundled` builds all of it into PHP, static, with the OpenSSL of the build (3.0 or later, so not FreeBSD 13.x base): no package needed. c-ares resolves names (a lookup that runs into the timeout ends at once); left out: IMAP, POP3, SMTP, WebSocket, NTLM, DICT, Gopher, IPFS, MQTT, RTSP, Telnet, TFTP, LDAP, GSSAPI; SCP and SFTP with libssh2. Plain `--with-curl` still takes the libcurl of the system.\n' \
            "$1" "$v" "$u" "$(short "$s" 16)" "$extra" "$libs" "$psl" "$gh_repo"
    done
}
# The curl release and the libraries it needs into ext/curl of the worktree
# (tools/curl-sources.sh), wired into ext/curl/config.m4 (the hook goes right
# after 'if test "$PHP_CURL" != "no"; then').
curl_bundle() {
    if [ -e ext/curl/libcurl ] || [ -e ext/curl/deps ] || [ ! -f ext/curl/config.m4 ]; then
        printf '%s\n' "sync: $target: ext/curl/libcurl or ext/curl/deps exists or ext/curl/config.m4 is missing" >&2
        return 1
    fi
    if ! sh "$main_dir/tools/curl-sources.sh" "$target" ext/curl; then
        printf '%s\n' "sync: $target: tools/curl-sources.sh failed" >&2
        return 1
    fi
    cp "$curl_dir/build-libcurl.sh" ext/curl/build-libcurl.sh
    if ! awk -v hook="$curl_dir/config-hook.m4" '
            { print }
            !done && $0 == "if test \"$PHP_CURL\" != \"no\"; then" {
                while ((getline l < hook) > 0) print l
                done = 1
            }
            END { exit !done }' ext/curl/config.m4 > ext/curl/config.m4.new; then
        printf '%s\n' "sync: $target: no place for the curl hook in ext/curl/config.m4" >&2
        return 1
    fi
    # PHP 5.6 adds -L and a run path for the library dir of curl: not for the
    # bundled one, whose -L the hook puts into LDFLAGS.
    awk '
        $0 == "  PHP_ADD_LIBRARY_WITH_PATH(curl, $CURL_DIR/$PHP_LIBDIR, CURL_SHARED_LIBADD)" {
            print "  if test \"$PHP_CURL\" = \"$php_curl_bundled\"; then"
            print "    PHP_ADD_LIBRARY(curl,, CURL_SHARED_LIBADD)"
            print "  else"
            print "  " $0
            print "  fi"
            next
        }
        { sub(/Include cURL support/, "Include cURL support (=bundled: ext/curl/libcurl, built into PHP)"); print }
    ' ext/curl/config.m4.new > ext/curl/config.m4
    rm -f ext/curl/config.m4.new
}

# PCRE instead of the copy upstream bundles (freebsd/pcre.conf): "version url
# sha256" of the target. 8.x is PCRE (5.6), 10.x PCRE2.
pcre_entry() {
    if [ -f "$pcre_conf" ]; then awk -v t="$target" '$1 == t { print $2, $3, $4 }' "$pcre_conf"; fi
}
has_pcre() { [ -n "$(pcre_entry)" ]; }
# "PCRE 8.45 ext/pcre/pcrelib devel/pcre --with-pcre-regex=DIR import-pcre1.sh" for a version
pcre_kind() {
    case "$1" in
        8.*) printf '%s\n' "PCRE ext/pcre/pcrelib devel/pcre --with-pcre-regex=DIR import-pcre1.sh" ;;
        *) printf '%s\n' "PCRE2 ext/pcre/pcre2lib devel/pcre2 --with-external-pcre import-pcre2.sh" ;;
    esac
}
pcre_notes() {   # $1: line prefix
    pcre_entry | while read -r v u s; do
        set -- "$1" $(pcre_kind "$v")
        tp="$pcre_dir/tests-$target.patch"
        extra=""
        if [ -f "$tp" ]; then extra="; \`${tp##*/}\`: $(sed -n 's/^Description: //p' "$tp" | head -1 | sed 's/\.$//')"; fi
        printf '%s- %s %s ([release tarball](%s), SHA-256 `%s`, the same as in freebsd-ports `%s`) in `%s` instead of the copy upstream bundles; every function of it is renamed to `php_pcre*` (`main/php_compat.h`), so a PCRE library that another module loads into the same process (the libpcre2 of Apache) stays separate%s. `%s` still takes the library of the system.\n' \
            "$1" "$2" "$v" "$u" "$(short "$s" 16)" "$4" "$3" "$extra" "$5"
    done
}
# Replace the bundled PCRE of the worktree with the release of freebsd/pcre.conf
# (freebsd/pcre/import-pcre2.sh, 5.6: import-pcre1.sh) and apply
# freebsd/pcre/tests-<target>.patch. Sets pcre_old (the version replaced).
pcre_bundle() {
    set -- $(pcre_entry)
    pv="$1" pu="$2" ps="$3"
    set -- $(pcre_kind "$pv")
    pdir="$2" pimp="$pcre_dir/$5"
    tb="${TMPDIR:-/tmp}/sync-${pu##*/}"
    if [ ! -f "$tb" ] || [ "$(sha256_of < "$tb")" != "$ps" ]; then
        # the distfiles cache of FreeBSD has the same file (the same SHA-256);
        # plain HTTP last (its HTTPS answered with a certificate of another
        # name, 09.11.2026): the SHA-256 below checks the file
        if ! curl -fsSL --retry 3 -o "$tb" "$pu" &&
            ! curl -fsSL --retry 3 -o "$tb" "https://distcache.freebsd.org/ports-distfiles/${pu##*/}" &&
            ! curl -fsSL --retry 3 -o "$tb" "http://distcache.freebsd.org/ports-distfiles/${pu##*/}"; then
            printf '%s\n' "sync: $target: cannot download PCRE $pv ($pu)" >&2
            return 1
        fi
    fi
    if [ "$(sha256_of < "$tb")" != "$ps" ]; then
        printf '%s\n' "sync: $target: PCRE $pv: SHA-256 mismatch ($pu)" >&2
        return 1
    fi
    if [ -f "$pdir/pcre2.h" ]; then
        pcre_old="PCRE2 $(sed -n 's/^#define PCRE2_MAJOR *\([0-9]*\).*/\1/p; s/^#define PCRE2_MINOR *\([0-9]*\).*/.\1/p' "$pdir/pcre2.h" | tr -d '\n')"
    else
        pcre_old="PCRE $(sed -n 's/^#define PCRE_MAJOR *\([0-9]*\).*/\1/p; s/^#define PCRE_MINOR *\([0-9]*\).*/.\1/p' "$pdir/pcre.h" 2>/dev/null | tr -d '\n')"
    fi
    pt="$(mktemp -d)"
    tar -xf "$tb" -C "$pt"
    psrc="$(find "$pt" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
    if ! sh "$pimp" . "$psrc" >&2; then
        printf '%s\n' "sync: $target: ${pimp##*/} failed for PCRE $pv" >&2
        rm -rf "$pt"
        return 1
    fi
    rm -rf "$pt"
    # fixes the release lacks (freebsd/pcre/pcre-<version>.patch, -p1 from the top of
    # the tree): one that no longer applies fails the build, so that it gets reviewed
    lp="$pcre_dir/pcre-$pv.patch"
    if [ -f "$lp" ] && ! patch -p1 -N -s -f < "$lp"; then
        printf '%s\n' "sync: $target: ${lp##*/} does not apply" >&2
        return 1
    fi
    tp="$pcre_dir/tests-$target.patch"
    if [ -f "$tp" ] && ! patch -p1 -N -s -f < "$tp"; then
        printf '%s\n' "sync: $target: ${tp##*/} does not apply" >&2
        return 1
    fi
}

# README header for a target; uses the variables set in build_target().
readme_header() {
    upstream_info
    cat <<EOF
<!-- freebsd-notes:start -->
> [!IMPORTANT]
> **This is \`azsupport/php-src\`, branch \`freebsd/$target\`: not an official PHP release.**
>
> $summary
>
> | | |
> |---|---|
> | Upstream | $up_link @ \`$(short "$up_commit")\` |
> | PHP version | $php_ver (\`phpversion()\` unchanged); \`php -v\` adds \`(fork: $fork_build)\` |
> | FreeBSD patches | from freebsd-ports \`lang/$port\` @ \`$portrev\`: applied and not applied, below |
> | Ready-to-build tarball | [freebsd-$target-latest](https://github.com/$gh_repo/releases/tag/freebsd-$target-latest): \`configure\` and parsers are pre-generated, no autoconf/bison/re2c needed |
> | Updated | $today_human (UTC), automatically by [tools/sync.sh](https://github.com/$gh_repo/blob/HEAD/tools/sync.sh) |
>
> **FreeBSD ports patches** from freebsd-ports [\`lang/$port\` @ \`$portrev\`]($(port_url)):
>
EOF
    ports_notes "> "
    if has_compat; then
        printf '>\n> **Build compatibility patches by azsupport** (commit "Apply build compatibility patches"):\n>\n'
        compat_notes "> "
    fi
    printf '>\n> **PECL extensions**: not in this tree; each is a port of its own in [azsupport/ports](https://github.com/azsupport/ports) (`<category>/phpXY-<name>`: its version, archive and patches), and [`tools/pecl.sh`](https://github.com/%s/blob/HEAD/tools/pecl.sh) puts those the configure options ask for into `ext/` (then `./buildconf --force`, which needs autoconf).\n' "$gh_repo"
    if has_curl; then
        printf '>\n> **Bundled curl** (commit "Bundle curl"), used only with `--with-curl=bundled`:\n>\n'
        curl_notes "> "
    fi
    if has_pcre; then
        printf '>\n> **Bundled PCRE** (commit "Bundle PCRE"):\n>\n'
        pcre_notes "> "
    fi
    if has_features; then
        printf '>\n> **Build options of this fork** (commit "Add the build options of this fork"), off unless given to configure:\n>\n'
        feature_notes "> "
    fi
    cat <<EOF
>
> The upstream \`.github/\` CI configuration is removed so that php-src CI does not
> run in this fork. Provided as is, without warranty, by [aZBSD.com](https://azbsd.com) and [aZsupport.com](https://azsupport.com).
EOF
    if has_series; then
        printf '\n> [!NOTE]\n> **Security fixes after the release** (commit "Backport security fixes"): PHP %s is end-of-life upstream, and these are the fixes that came after `%s`, %s patches `freebsd/patches/%s/backport-NNN-*.patch` from php-src and the branches that went on with PHP %s%s, each with its origin:\n>\n' \
            "$target" "$up_name" "$(series_count)" "$target" "$target" "$(remi_among)"
        backports_notes "> " series
        if has_other_backports; then
            printf '>\n> **Further security fixes** (the same commit), from php-src, the distributions and azsupport, each with its origin:\n>\n'
            backports_notes "> " other
        fi
    elif [ -s "$bp_list" ]; then
        cat <<EOF

> [!WARNING]
> **Interim security backports by azsupport** (commit "Backport security fixes"),
> carried only until the upstream branch has its own fix; not reviewed upstream:
>
EOF
        backports_notes "> "
    fi
    cat <<EOF

The original PHP README follows.
<!-- freebsd-notes:end -->

EOF
}

# "git add -u" stages changed files only: add the files a -p1 patch creates (the
# tests of a backport), every path of its "+++ b/" lines that exists now.
add_patch_files() {
    sed -n 's#^+++ b/\([^	]*\).*#\1#p' "$1" | while IFS= read -r f; do
        if [ -e "$f" ]; then git add -f -- "$f"; fi
    done
}

# Apply patches and create the commits in worktree $wt (runs with set -e).
make_commits() {
    cd "$wt"
    for p in "$patch_dir"/patch-*; do
        if ! patch -p0 -N -s -f < "$p"; then
            printf '%s\n' "sync: $target: ${p##*/} does not apply" >&2
            return 1
        fi
    done
    # php-src's own CI configuration would run in this fork on every push; drop it.
    git rm -r -q --ignore-unmatch .github
    git add -u
    {
        printf '%s\n' "Apply curated FreeBSD ports patches"
        printf '\n'
        printf '%s\n' "From freebsd-ports lang/$port at $portrev:"
        for p in "$patch_dir"/patch-*; do printf '%s\n' "- ${p##*/}"; done
        printf '\n'
        printf '%s\n' "Also removes the upstream .github/ directory so that php-src CI does"
        printf '%s\n' "not run in this fork."
        if [ -n "${EXTRA_TRAILERS:-}" ]; then printf '\n'; printf '%s\n' "$EXTRA_TRAILERS"; fi
    } | unlink_refs | git commit -q -F -

    # Build compatibility patches (-p1, git format): always applied; one that no
    # longer applies fails the build, so that it gets reviewed.
    if has_compat; then
        for p in "$patch_dir"/compat-*.patch; do
            [ -f "$p" ] || continue
            if ! patch -p1 -N -s -f < "$p"; then
                printf '%s\n' "sync: $target: ${p##*/} does not apply" >&2
                return 1
            fi
            add_patch_files "$p"
        done
        git add -u
        {
            printf '%s\n' "Apply build compatibility patches"
            printf '\n'
            for p in "$patch_dir"/compat-*.patch; do
                [ -f "$p" ] || continue
                printf '%s\n' "- ${p##*/}: $(sed -n 's/^Description: //p' "$p" | head -1)"
                printf '%s\n' "  Origin: $(sed -n 's/^Origin: //p' "$p" | head -1)"
            done
            if [ -n "${EXTRA_TRAILERS:-}" ]; then printf '\n'; printf '%s\n' "$EXTRA_TRAILERS"; fi
        } | unlink_refs | git commit -q -F -
    fi

    # Optional interim backports (-p1, git format), skipped once upstream has them.
    # -f (not -t): -t guesses "reversed" patches and would fake the -R check.
    : > "$bp_list"
    for p in "$patch_dir"/backport-*.patch; do
        [ -f "$p" ] || continue
        if patch -p1 -R --dry-run -s -f < "$p" >/dev/null 2>&1; then
            printf '%s\n' "sync: $target: ${p##*/} is already upstream, skipped" >&2
            continue
        fi
        if ! patch -p1 -N -s -f < "$p"; then
            printf '%s\n' "sync: $target: ${p##*/} does not apply" >&2
            return 1
        fi
        add_patch_files "$p"
        printf '%s\n' "$p" >> "$bp_list"
    done
    if [ -s "$bp_list" ]; then
        git add -u
        {
            printf '%s\n' "Backport security fixes"
            printf '\n'
            if has_series; then
                printf '%s\n' "PHP $target is end-of-life upstream. The security fixes that came after" \
                    "${up_ref#refs/tags/}, from php-src and the branches that went on with PHP $target," \
                    "each patch with its origin:"
                kind=series
            else
                printf '%s\n' "Interim backports carried until the upstream branch has its own fix:"
                kind=all
            fi
            while IFS= read -r p; do
                if [ "$kind" = series ] && ! is_series "$p"; then continue; fi
                printf '%s\n' "- ${p##*/}: $(sed -n 's/^Description: //p' "$p" | head -1)" \
                    "  Origin: $(sed -n 's/^Origin: //p' "$p" | head -1)"
            done < "$bp_list"
            if [ "$kind" = series ] && has_other_backports; then
                printf '\n%s\n' "Further security fixes, from php-src, the distributions and azsupport:"
                while IFS= read -r p; do
                    if is_series "$p"; then continue; fi
                    printf '%s\n' "- ${p##*/}: $(sed -n 's/^Description: //p' "$p" | head -1)" \
                        "  Origin: $(sed -n 's/^Origin: //p' "$p" | head -1)"
                done < "$bp_list"
            fi
            if [ -n "${EXTRA_TRAILERS:-}" ]; then printf '\n'; printf '%s\n' "$EXTRA_TRAILERS"; fi
        } | unlink_refs | git commit -q -F -
    fi
    # curl (freebsd/curl.conf) in ext/curl/libcurl, built into PHP only with
    # --with-curl=bundled; -f for the same .gitignore reasons as above.
    if has_curl; then
        curl_bundle || return 1
        git add -A -f ext/curl
        curl_entry | while read -r v u s; do
            printf '%s\n' "Bundle curl $v for --with-curl=bundled"
            printf '\n'
            printf '%s\n' "ext/curl/libcurl: the curl $v release tarball, $u"
            printf '%s\n' "(SHA-256 $s)."
            if [ -f "$curl_dir/curl-$v.patch" ]; then
                printf '%s\n' "Patch curl-$v.patch: $(sed -n 's/^Description: //p' "$curl_dir/curl-$v.patch" | head -1)"
                printf '%s\n' "  Origin: $(sed -n 's/^Origin: //p' "$curl_dir/curl-$v.patch" | head -1)"
            fi
            printf '\n'
            printf '%s\n' "ext/curl/deps: the libraries curl needs, their upstream release files"
            printf '%s\n' "(freebsd/curl-deps.conf, with their SHA-256):"
            awk '!/^#/ && NF >= 7 { printf "  %s %s (%s): %s\n", $1, $2, $3, $7 }' "$curl_deps_conf"
            printf '%s\n' "libpsl/src/suffixes_dafsa.h is made from psl-list (its built-in list, no"
            printf '%s\n' "file looked for at run time), libpsl/fuzz is left out (tools/curl-sources.sh)."
            printf '\n'
            printf '%s\n' "ext/curl/build-libcurl.sh builds them and curl static and position"
            printf '%s\n' "independent, with only cc and make, curl with the OpenSSL of the PHP build;"
            printf '%s\n' "libcurl.a takes the libraries in with their symbols local. ext/curl/config.m4"
            printf '%s\n' "runs it for --with-curl=bundled and links the result into PHP without"
            printf '%s\n' "exporting its symbols. Plain --with-curl still uses the libcurl of the system."
            if [ -n "${EXTRA_TRAILERS:-}" ]; then printf '\n'; printf '%s\n' "$EXTRA_TRAILERS"; fi
        done | unlink_refs | git commit -q -F -
    fi
    # PCRE (freebsd/pcre.conf) in ext/pcre/pcre2lib (5.6: ext/pcre/pcrelib) instead
    # of the copy upstream bundles; -f for the same .gitignore reasons as above.
    if has_pcre; then
        pcre_old=""
        pcre_bundle || return 1
        git add -A -f ext/pcre main/php_compat.h
        pcre_entry | while read -r v u s; do
            set -- $(pcre_kind "$v")
            printf '%s\n' "Bundle PCRE: $1 $v instead of $pcre_old"
            printf '\n'
            printf '%s\n' "$2: the $1 $v release tarball, $u"
            printf '%s\n' "(SHA-256 $s, the same as in freebsd-ports $3), imported with"
            printf '%s\n' "freebsd/pcre/$5 of azsupport/php-src: the library sources as php-src"
            printf '%s\n' "imports them, PHP's own config.h (plus the defaults of the release it"
            printf '%s\n' "lacks) and the list of compilation units in ext/pcre/config0.m4."
            printf '%s\n' "main/php_compat.h renames every function of the library to php_pcre*,"
            printf '%s\n' "so a PCRE library that another module loads into the same process (the"
            printf '%s\n' "libpcre2 of Apache, for mod_php) stays separate. $4 still"
            printf '%s\n' "takes the library of the system."
            if [ -f "$pcre_dir/pcre-$v.patch" ]; then
                printf '\n'
                printf '%s\n' "pcre-$v.patch: $(sed -n 's/^Description: //p' "$pcre_dir/pcre-$v.patch" | head -1)"
                printf '%s\n' "  Origin: $(sed -n 's/^Origin: //p' "$pcre_dir/pcre-$v.patch" | head -1)"
            fi
            if [ -f "$pcre_dir/tests-$target.patch" ]; then
                printf '\n'
                printf '%s\n' "tests-$target.patch: $(sed -n 's/^Description: //p' "$pcre_dir/tests-$target.patch" | head -1)"
                printf '%s\n' "  Origin: $(sed -n 's/^Origin: //p' "$pcre_dir/tests-$target.patch" | head -1)"
            fi
            if [ -n "${EXTRA_TRAILERS:-}" ]; then printf '\n'; printf '%s\n' "$EXTRA_TRAILERS"; fi
        done | unlink_refs | git commit -q -F -
    fi
    # Build options of this fork (-p1, git format), each off unless its configure
    # option is given; applied last, in name order. One that no longer applies
    # fails the build, so that it gets reviewed.
    if has_features; then
        for p in "$patch_dir"/feature-*.patch; do
            [ -f "$p" ] || continue
            if ! patch -p1 -N -s -f < "$p"; then
                printf '%s\n' "sync: $target: ${p##*/} does not apply" >&2
                return 1
            fi
            add_patch_files "$p"
        done
        git add -u
        {
            printf '%s\n' "Add the build options of this fork"
            printf '\n'
            printf '%s\n' "Off unless their configure option is given:"
            for p in "$patch_dir"/feature-*.patch; do
                [ -f "$p" ] || continue
                printf '%s\n' "- $(sed -n 's/^Option: //p' "$p" | head -1) (${p##*/}):"
                printf '%s\n' "  $(sed -n 's/^Description: //p' "$p" | head -1)"
            done
            if [ -n "${EXTRA_TRAILERS:-}" ]; then printf '\n'; printf '%s\n' "$EXTRA_TRAILERS"; fi
        } | unlink_refs | git commit -q -F -
    fi
    # Build id in the `php -v` banner only. PHP_VERSION is left at the upstream
    # value, so phpversion(), version_compare() and "PHP x.y.z" parsers are not
    # disturbed. configure regenerates main/php_version.h from configure.ac/.in, so
    # the PHP_FORK_BUILD macro is emitted there (right after PHP_VERSION_ID). The
    # banner format string then appends it by C string-literal concatenation, so no
    # printf argument changes. (This step runs on the CI runner / a Linux clone with
    # GNU sed, never on the FreeBSD servers.)
    [ -f configure.ac ] && vfile=configure.ac || vfile=configure.in
    sed -i "/^echo \"#define PHP_VERSION_ID /a echo '#define PHP_FORK_BUILD \"$fork_build\"' >> php_version.h.new" "$vfile"
    [ "$(grep -c 'PHP_FORK_BUILD' "$vfile")" = 1 ] || { printf '%s\n' "sync: $target: could not add PHP_FORK_BUILD to $vfile" >&2; return 1; }
    # The banner lives in main/main.c (8.2+, shared by every SAPI) or, before that,
    # in sapi/cli/php_cli.c; 8.5 prints the build date with one %s ("(built: %s)").
    # "$ver_banner" is empty if neither carries the string.
    ver_banner=""
    for f in main/main.c sapi/cli/php_cli.c; do
        if grep -q '(built: %s %s)' "$f" 2>/dev/null; then
            sed -i.orig 's/(built: %s %s)/(built: %s %s) (fork: " PHP_FORK_BUILD ")/' "$f"
            rm -f "$f.orig"
            ver_banner="$f"
            break
        elif grep -q '(built: %s)' "$f" 2>/dev/null; then
            sed -i.orig 's/(built: %s)/(built: %s) (fork: " PHP_FORK_BUILD ")/' "$f"
            rm -f "$f.orig"
            ver_banner="$f"
            break
        fi
    done
    git add -u
    {
        if [ -n "$ver_banner" ]; then
            printf '%s\n' "Show the build id in the php -v banner: $php_ver (fork: $fork_build)"
            printf '\n'
            printf '%s\n' "php -v prints e.g. 'PHP $php_ver (cli) (built: ...) (fork: $fork_build)'."
            printf '%s\n' "PHP_VERSION stays $php_ver, so phpversion() and version checks are"
            printf '%s\n' "unchanged; the id (build date and upstream commit) rides in the banner"
            printf '%s\n' "via string-literal concatenation of the new PHP_FORK_BUILD macro"
            printf '%s\n' "(emitted into main/php_version.h by $vfile) in $ver_banner."
        else
            printf '%s\n' "Emit the PHP_FORK_BUILD macro: $fork_build"
            printf '\n'
            printf '%s\n' "The banner string was not found, so php -v is left unchanged."
        fi
        if [ -n "${EXTRA_TRAILERS:-}" ]; then printf '\n'; printf '%s\n' "$EXTRA_TRAILERS"; fi
    } | unlink_refs | git commit -q -F -

    readme_header > README.md.new
    cat README.md >> README.md.new
    mv README.md.new README.md
    git add README.md
    {
        printf '%s\n' "README: describe the freebsd/$target branch"
        printf '\n'
        printf '%s\n' "Upstream-Ref: $url $up_ref"
        printf '%s\n' "Upstream-Commit: $up_commit"
        printf '%s\n' "Patchset: $patchset"
        printf '%s\n' "Fork-Build: $fork_build"
        while IFS= read -r p; do printf '%s\n' "Backport: ${p##*/}"; done < "$bp_list"
        if [ -n "${EXTRA_TRAILERS:-}" ]; then printf '%s\n' "$EXTRA_TRAILERS"; fi
    } | git commit -q -F -
}

# The last line of the notes of a release: the copyright of aZsupport.com. GitHub draws
# the notes of a release as a comment, where a line break of the text is a break on the
# page: each paragraph of the notes is one line.
notes_footer() { printf '\n© [aZBSD.com](https://azbsd.com), [aZsupport.com](https://azsupport.com)\n'; }

# Release notes; $1 is the tarball file name. Needs php_ver, name, sha, new_tip.
release_notes() {
    upstream_info
    printf 'PHP %s for FreeBSD from branch [`%s`](https://github.com/%s/tree/%s), not an official PHP release.\n\n' \
        "$php_ver" "$branch" "$gh_repo" "$branch"
    printf '| | |\n|---|---|\n'
    printf '| Upstream | %s @ [`%s`](%s/commit/%s) |\n' "$up_link" "$(short "$up_commit")" "$up_web" "$up_commit"
    printf '| Branch commit | [`%s`](https://github.com/%s/commit/%s) |\n' "$(short "$new_tip")" "$gh_repo" "$new_tip"
    if [ -n "${fork_build:-}" ]; then
        printf '| `php -v` | `PHP %s (...) (fork: %s)` |\n' "$php_ver" "$fork_build"
    fi
    printf '| Tarball | `%s`, unpacks into `%s/` |\n' "$1" "$name"
    printf '| SHA-256 | `%s` |\n\n' "$sha"
    printf '### FreeBSD ports patches\n\nFrom freebsd-ports [`lang/%s` @ `%s`](%s).\n\n' "$port" "$portrev" "$(port_url)"
    ports_notes ""
    if has_compat; then
        printf '\n### Build compatibility patches\n\nBy azsupport (commit "Apply build compatibility patches"):\n\n'
        compat_notes ""
    fi
    if has_series; then
        printf '\n### Security fixes after the release\n\nPHP %s is end-of-life upstream: %s patches carry the fixes that came after `%s` (commit "Backport security fixes"), from php-src and the branches that went on with PHP %s%s, each with its origin in its head. All of them with their descriptions and origins: [README.md of the branch commit](https://github.com/%s/blob/%s/README.md). By identifier:\n\n' \
            "$target" "$(series_count)" "$up_name" "$target" "$(remi_among)" "$gh_repo" "$new_tip"
        series_short ""
        if has_other_backports; then
            printf '\n### Further security fixes\n\nFrom php-src, the distributions and azsupport (the same commit), each with its origin:\n\n'
            backports_notes "" other
        fi
    elif [ -s "$bp_list" ]; then
        printf '\n### Interim security backports\n\nBy azsupport, carried only until the upstream branch has its own fix; not reviewed upstream:\n\n'
        backports_notes ""
    fi
    printf '\n### PECL extensions\n\nNot in this tarball: each is a port of its own in [azsupport/ports](https://github.com/azsupport/ports) (`<category>/phpXY-<name>`: its version, archive on GitHub and patches). For a build of PHP with them inside, [`tools/pecl.sh`](https://github.com/%s/blob/HEAD/tools/pecl.sh) puts those the configure options ask for into `ext/` and runs `./buildconf --force` (autoconf needed then; the `config.installed.sh` of `tools/config-check.sh` runs it by itself); without them `cc` and `make` are enough.\n' "$gh_repo"
    if has_pcre; then
        printf '\n### Bundled PCRE\n\nCommit "Bundle PCRE":\n\n'
        pcre_notes ""
    fi
    if has_curl; then
        printf '\n### Bundled curl\n\nIn `ext/curl/libcurl` (commit "Bundle curl"), used only with `--with-curl=bundled`:\n\n'
        curl_notes ""
    fi
    if has_features; then
        printf '\n### Build options of this fork\n\nCommit "Add the build options of this fork", off unless given to configure:\n\n'
        feature_notes ""
    fi
    printf '\n### Build\n\nExtract, then in the new directory write the configure options of the installed PHP with [`tools/config-check.sh`](https://github.com/%s/blob/HEAD/tools/config-check.sh) (`sh config-check.sh /usr/local/phpXY`, or `sh config-check.sh --pkg` where PHP comes from packages), run `sh config.installed.sh` (extra options, such as those of PECL extensions, go after it: then it fetches them with `tools/pecl.sh`, autoconf needed), then `make` and `make install`. Copy-paste blocks per version are in the [README](https://github.com/%s#building-on-freebsd-from-a-release-tarball).\n' "$gh_repo" "$gh_repo"
    notes_footer
}

# Notes of the moving release: a pointer to the dated release, which carries the
# full notes, so that the releases page does not show everything twice.
latest_notes() {   # $1: tag of the dated release with the same tarball
    printf 'Moving release: always the newest build of [`%s`](https://github.com/%s/tree/%s), now PHP %s.\n\n' \
        "$branch" "$gh_repo" "$branch" "$php_ver"
    printf '| | |\n|---|---|\n'
    printf '| Tarball | `php-%s-fbsd-latest.tar.xz`, unpacks into `%s/` |\n' "$target" "$name"
    printf '| SHA-256 | `%s` |\n' "$sha"
    if [ -n "${fork_build:-}" ]; then
        printf '| `php -v` | `PHP %s (...) (fork: %s)` |\n' "$php_ver" "$fork_build"
    fi
    printf '| Same tarball as | [`%s`](https://github.com/%s/releases/tag/%s): upstream commit and the FreeBSD ports patches, applied and not applied |\n' \
        "$1" "$gh_repo" "$1"
    notes_footer
}

# gh release create uploads into a draft and publishes it as the last step; when
# that step fails, the release stays a draft, whose downloads answer 404. Publish
# such drafts of this target that point at commit $1.
publish_drafts() {
    gh api "repos/$gh_repo/releases?per_page=100" \
        --jq ".[] | select(.draft and .target_commitish == \"$1\") | \"\(.id) \(.tag_name)\"" |
    while read -r id t; do
        case "$t" in "freebsd-$target-"*) ;; *) continue ;; esac
        if gh api -X PATCH "repos/$gh_repo/releases/$id" -F draft=false -f make_latest=false >/dev/null; then
            log "$target: published the draft release $t"
        else
            log "$target: warning: release $t is still a draft"
        fi
    done
}

publish_release() {
    short8="$(short "$up_commit" 8)"
    name="php-$php_ver-fbsd-$today-$short8"
    tag="freebsd-$target-$today-$short8"
    sh "$main_dir/tools/makedist.sh" "refs/heads/$branch" "$dist_dir" "$name"
    sha="$(cut -c1-64 "$dist_dir/$name.tar.xz.sha256")"
    # A second build of the same upstream commit on the same day (changed patch set
    # or --force) replaces that day's dated release (that of the same tag: one of
    # 07.12.2026 with the long date, made before the short one, stays beside it).
    if gh api "repos/$gh_repo/releases/tags/$tag" >/dev/null 2>&1; then
        log "$target: replacing release $tag"
        gh release delete "$tag" --repo "$gh_repo" --yes --cleanup-tag
    fi
    gh release create "$tag" \
        "$dist_dir/$name.tar.xz" "$dist_dir/$name.tar.xz.sha256" \
        --repo "$gh_repo" --target "$new_tip" --latest=false \
        --title "PHP $php_ver for FreeBSD ($target, $today_human)" --notes "$(release_notes "$name.tar.xz" | unlink_refs)"
    latest="php-$target-fbsd-latest"
    cp "$dist_dir/$name.tar.xz" "$dist_dir/$latest.tar.xz"
    sed "s/  $name\\.tar\\.xz\$/  $latest.tar.xz/" "$dist_dir/$name.tar.xz.sha256" > "$dist_dir/$latest.tar.xz.sha256"
    gh release delete "freebsd-$target-latest" --repo "$gh_repo" --yes --cleanup-tag >/dev/null 2>&1 || true
    gh release create "freebsd-$target-latest" \
        "$dist_dir/$latest.tar.xz" "$dist_dir/$latest.tar.xz.sha256" \
        --repo "$gh_repo" --target "$new_tip" --latest=false \
        --title "PHP $target for FreeBSD: latest ($php_ver, $today_human)" \
        --notes "$(latest_notes "$tag" | unlink_refs)"
    rm -f "$dist_dir/$latest.tar.xz" "$dist_dir/$latest.tar.xz.sha256"
    publish_drafts "$new_tip"
    log "$target: released $name"
}

# A run stopped between the push of a branch and its release (a cancelled job)
# leaves a tip that no release points at, and the up-to-date check alone would
# never release it. True only when GitHub answers for certain: the dated release
# of the tip (its tag from Fork-Build) is missing or points at another commit,
# and no draft points at the tip (refresh_notes publishes such a draft).
tip_unreleased() {   # $1: commit message of the tip of $branch
    fb="$(printf '%s\n' "$1" | sed -n 's/^Fork-Build: //p')"
    [ -n "$fb" ] || return 1
    tip="$(git ls-remote origin "refs/heads/$branch" | awk 'NR == 1 {print $1}')"
    [ -n "$tip" ] || return 1
    tip_tag="freebsd-$target-${fb%%-fbsd-*}-$(short "$up_commit" 8)"
    if out="$(gh api "repos/$gh_repo/releases/tags/$tip_tag" --jq .target_commitish 2>&1)"; then
        [ "$out" != "$tip" ] || return 1
    else
        case "$out" in *"(HTTP 404)"*) ;; *) return 1 ;; esac
    fi
    drafts="$(gh api "repos/$gh_repo/releases?per_page=100" \
        --jq "[.[] | select(.draft and .target_commitish == \"$tip\")] | length")" || return 1
    [ "$drafts" = 0 ]
}

build_target() {
    target="$1" url="$2" ref="$3" port="$4" portrev="$5"
    patch_dir="$main_dir/freebsd/patches/$target"
    branch="freebsd/$target"

    resolved="$(resolve_upstream "$url" "$ref")" || { log "$target: cannot resolve $ref"; return 1; }
    up_commit="${resolved%% *}" up_ref="${resolved#* }"
    [ -n "$up_commit" ] && [ "$up_commit" != "$resolved" ] || { log "$target: cannot resolve $ref"; return 1; }

    patchset="$(patchset_of)"

    # Up to date? Decided from ls-remote + API before any large fetch.
    if [ "$force" = 0 ] && [ "$local_only" = 0 ] && msg="$(current_message "$branch" 2>/dev/null)"; then
        if [ "$(printf '%s\n' "$msg" | sed -n 's/^Upstream-Commit: //p')" = "$up_commit" ] &&
           [ "$(printf '%s\n' "$msg" | sed -n 's/^Patchset: //p')" = "$patchset" ]; then
            if { [ "$release" = 1 ] || [ "$check_only" = 1 ]; } && tip_unreleased "$msg"; then
                log "$target: $branch @ $(short "$tip") has no release $tip_tag: building it again"
            else
                log "$target: up to date ($up_ref @ $(short "$up_commit"))"
                if [ "$release" = 1 ]; then
                    refresh_notes "$target" "$url" "$ref" "$port" "$portrev" ||
                        log "$target: warning: could not refresh the release notes"
                fi
                return 0
            fi
        fi
    fi
    if [ "$check_only" = 1 ]; then
        log "$target: would rebuild ($up_ref @ $(short "$up_commit"))"
        return 0
    fi

    git fetch -q --no-tags ${FETCH_DEPTH:+--depth="$FETCH_DEPTH"} "$url" "+$up_ref:refs/sync/upstream/$target"
    [ "$(git rev-parse "refs/sync/upstream/$target^{commit}")" = "$up_commit" ] ||
        { log "$target: upstream moved during fetch, retry later"; return 1; }
    php_ver="$(git show "$up_commit:main/php_version.h" | sed -n 's/^#define PHP_VERSION "\(.*\)"/\1/p')"
    # php -v shows the build: build date and upstream commit, as in the tarball name.
    # The suffix starts with a digit, so that version_compare() ranks the build above
    # the plain upstream version (a leading letter would rank it below, like "-dev").
    # No dots: configure splits the version at them.
    fork_build="$today-fbsd-$(short "$up_commit" 8)"
    log "$target: building $branch from $up_ref @ $(short "$up_commit") (PHP $php_ver)"

    wt="$(mktemp -d)"
    git worktree add -q --detach "$wt" "$up_commit"
    set +e
    (set -e; make_commits)
    rc=$?
    set -e
    if [ "$rc" != 0 ]; then git worktree remove --force "$wt"; return 1; fi
    new_tip="$(git -C "$wt" rev-parse HEAD)"
    git worktree remove --force "$wt"
    git update-ref "refs/heads/$branch" "$new_tip"
    log "$target: $branch -> $(short "$new_tip")"

    [ "$local_only" = 1 ] && return 0

    # The old tip (one commit) shares most blobs with the new tree; having it locally
    # keeps the push small even when the fork lacks the new upstream history.
    git fetch -q --depth=1 origin "+refs/heads/$branch:refs/sync/current/$target" 2>/dev/null || true
    git push -q -f origin "refs/heads/$branch:refs/heads/$branch"
    log "$target: pushed $branch"
    # Best effort: keep the mirror of Remi's branch under its original name. Official
    # tags are not mirrored: pushing them would start php-src's tag-triggered CI here.
    case "$up_ref" in
        refs/heads/*)
            if git push -q -f origin "refs/sync/upstream/$target:$up_ref"; then
                log "$target: mirrored $up_ref"
            else
                log "$target: warning: could not mirror $up_ref (branch build is fine)"
            fi ;;
    esac

    if [ "$release" = 1 ]; then publish_release; fi
}

# --notes: rewrite the notes of the releases built from the current branch tip.
refresh_notes() {
    target="$1" url="$2" ref="$3" port="$4" portrev="$5"
    patch_dir="$main_dir/freebsd/patches/$target"
    branch="freebsd/$target"
    new_tip="$(git ls-remote origin "refs/heads/$branch" | awk 'NR == 1 {print $1}')"
    [ -n "$new_tip" ] || { log "$target: no branch $branch"; return 1; }
    msg="$(gh api "repos/$gh_repo/git/commits/$new_tip" --jq .message)"
    if [ "$(printf '%s\n' "$msg" | sed -n 's/^Patchset: //p')" != "$(patchset_of)" ]; then
        # The next regular run rebuilds it, with fresh notes.
        log "$target: $branch waits for a rebuild (patch set changed), notes left as they are"
        return 0
    fi
    if [ "$check_only" = 0 ]; then publish_drafts "$new_tip"; fi
    up_ref="$(printf '%s\n' "$msg" | sed -n 's/^Upstream-Ref: [^ ]* //p')"
    up_commit="$(printf '%s\n' "$msg" | sed -n 's/^Upstream-Commit: //p')"
    printf '%s\n' "$msg" | sed -n "s#^Backport: #$patch_dir/#p" > "$bp_list"
    tags="$(gh api "repos/$gh_repo/releases?per_page=100" \
        --jq ".[] | select(.target_commitish == \"$new_tip\") | .tag_name" | grep "^freebsd-$target-" || true)"
    tag="$(printf '%s\n' "$tags" | grep -v -- '-latest$' | head -1)"
    [ -n "$tag" ] || { log "$target: no release of $branch @ $(short "$new_tip")"; return 1; }
    assets="$(gh api "repos/$gh_repo/releases/tags/$tag" --jq '.assets[] | "\(.id) \(.name)"')"
    name="$(printf '%s\n' "$assets" | sed -n 's/^[0-9]* \(.*\)\.tar\.xz$/\1/p' | head -1)"
    php_ver="${name#php-}"
    php_ver="${php_ver%%-fbsd-*}"
    fork_build="$(printf '%s\n' "$msg" | sed -n 's/^Fork-Build: //p')"
    sha_id="$(printf '%s\n' "$assets" | awk -v f="$name.tar.xz.sha256" '$2 == f {print $1}')"
    sha="$(gh api -H 'Accept: application/octet-stream' "repos/$gh_repo/releases/assets/$sha_id" | cut -c1-64)"
    [ "${#sha}" = 64 ] || { log "$target: cannot read the SHA-256 of $tag"; return 1; }
    notes="$(release_notes "$name.tar.xz" | unlink_refs)"
    latest_tag="freebsd-$target-latest"
    if [ "$check_only" = 1 ]; then
        printf '%s\n\n----- %s:\n%s\n' "$notes" "$latest_tag" "$(latest_notes "$tag" | unlink_refs)"
        log "$target: would update the notes of $tag and $latest_tag"
        return 0
    fi
    # Edit only what differs, so that regular runs leave current notes alone.
    if [ "$(gh api "repos/$gh_repo/releases/tags/$tag" --jq .body)" != "$notes" ]; then
        gh release edit "$tag" --repo "$gh_repo" --notes "$notes" >/dev/null || return 1
        log "$target: notes of $tag updated"
    fi
    if printf '%s\n' "$tags" | grep -qx -- "$latest_tag"; then
        notes="$(latest_notes "$tag" | unlink_refs)"
        if [ "$(gh api "repos/$gh_repo/releases/tags/$latest_tag" --jq .body)" != "$notes" ]; then
            gh release edit "$latest_tag" --repo "$gh_repo" --notes "$notes" >/dev/null || return 1
            log "$target: notes of $latest_tag updated"
        fi
    fi
}

failed=""
targets="$(grep -vE '^[[:space:]]*(#|$)' "$conf")"
IFS_SAVE="$IFS"
IFS='
'
for line in $targets; do
    IFS="$IFS_SAVE"
    # shellcheck disable=SC2086
    set -- $line
    t="$1"
    if [ -n "$want" ]; then
        case " $want " in *" $t "*) ;; *) continue ;; esac
    fi
    set +e
    if [ "$notes_only" = 1 ]; then
        (set -e; refresh_notes "$@")
    else
        (set -e; build_target "$@")
    fi
    rc=$?
    set -e
    [ "$rc" = 0 ] || { log "$t: FAILED"; failed="$failed $t"; }
done
IFS="$IFS_SAVE"

if [ -n "$failed" ]; then
    log "failed targets:$failed"
    exit 1
fi
log "done"
