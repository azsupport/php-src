#!/bin/sh
# pecl.sh - the PECL extensions of a PHP source tree of this fork, from azsupport/ports.
#
# The release tarballs have no PECL extension in ext/: each is a port of its own in
# https://github.com/azsupport/ports, built from the archive of its release on GitHub, so that
# a new release of one builds again only its packages. A build of PHP with PECL extensions
# inside it (tools/azsupport-ports.sh, the config.installed.sh of tools/config-check.sh, a
# ./configure by hand) takes them from the same place as the packages: the port of the
# extension for the version of PHP, <category>/phpXY-<name>, its Makefile.pecl
# (AZSUPPORT_PECL_NAME, DISTVERSION, GH_ACCOUNT, GH_PROJECT, GH_TAGNAME: the archive
# https://codeload.github.com/<account>/<project>/tar.gz/<tag>), its distinfo (the SHA-256
# and the size of that archive) and its files/patch-* (the patches of the extension, for
# every build of it; files/extra-patch-* are of the port alone). The archive is checked,
# unpacked into ext/<name> and patched; then ./buildconf --force makes configure again with
# the extensions, and that needs autoconf (pkg install autoconf; PHP 5.6: autoconf 2.69, the
# package autoconf269 of the repository azsupport - autoconf2.69 of FreeBSD until it is
# published there - as autoconf 2.73 makes a configure from its configure.in that does not
# run). Without PECL options
# nothing is fetched or needed: cc and make are enough, as before.
#
# Nothing is lost silently: an extension the options ask for that is not in the ports for
# this version of PHP, an archive that cannot be fetched or has another SHA-256 or size, a
# patch that does not apply, a buildconf that fails, and after ./configure an extension
# configure did not build in, each stops with the reason (exit status 1).
#
# Usage (FreeBSD /bin/sh; from csh run it with sh), inside the PHP source tree:
#   sh pecl.sh prepare [<configure script>] [<configure options> ...]
#       the PECL extensions the options turn on - those of the script (a
#       config.installed.sh or config.menu.sh: the lines between './configure' and "$@")
#       and those given - into ext/<name>, then ./buildconf --force; an ext/<name> there
#       already (of PHP itself, as mcrypt of 5.6, or of an earlier run) is kept
#   sh pecl.sh fetch <name> ...
#       only the archives of the extensions into ext/<name>, checked and patched, no
#       buildconf (tools/config-check.sh: their options, to carry over the features)
#   sh pecl.sh check [<configure script>] [<configure options> ...]
#       after ./configure: each of them is built in (main/internal_functions.c; with
#       =shared, a module of the Makefile)
#   sh pecl.sh check-php <php binary> [<configure script>] [<configure options> ...]
#       after make: each of them is in "<php binary> -n -m"
#   sh pecl.sh list [X.Y]
#       the PECL extensions of azsupport/ports for a version of PHP (default: that of the
#       tree): name, version, archive, SHA-256, patches
#   sh pecl.sh guard <configure>
#       for the release tarball (tools/makedist.sh): at the top of its ./configure, the
#       option of a PECL extension that configure does not know stops it with the way to
#       it, instead of the warning of an unknown option and a PHP without it
#       (./buildconf --force of prepare makes configure again, without the guard)
# Environment:
#   PECL_PORTS_REF  the branch, tag or commit of azsupport/ports (default: main)
#   PECL_PORTS      a checkout of azsupport/ports to read instead of fetching one
#   PECL_WORK       where the archives go (default: ./.pecl of the tree)
#   PECL_DISTFILES  a directory with the archives already (the distfiles of the ports,
#                   /usr/ports/distfiles): an archive there with the SHA-256 and size of
#                   distinfo is taken instead of fetching it
# Exit status: 0 done, 1 a PECL extension asked for and not there (the reason is shown),
# 2 usage or not a PHP source tree.
# Copyright (c) aZsupport.com, https://azsupport.com (BSD-2-Clause)

set -u
me=pecl.sh
say() { echo "$me: $*"; }
fail() { echo "$me: ERROR: $*" >&2; exit 1; }
usage() { echo "usage: sh pecl.sh prepare|check [<configure script>] [<options>...] | check-php <php> [...] | fetch <name>... | list [X.Y] | guard <configure>" >&2; exit 2; }

# the PECL extensions this fork knows and the configure option that turns each on
PECL_ALL="redis memcached memcache igbinary imagick gmagick swoole openswoole excimer mcrypt ssh2 gearman"
pecl_opt_name() {   # option -> "+name" (on), "-name" (off) or nothing
    o="$1"; v=""
    case "$o" in *=*) v="${o#*=}"; o="${o%%=*}" ;; esac
    case "$o" in
        --enable-*) n="${o#--enable-}"; s=+ ;;
        --with-*) n="${o#--with-}"; s=+ ;;
        --disable-*) n="${o#--disable-}"; s=- ;;
        --without-*) n="${o#--without-}"; s=- ;;
        *) return 0 ;;
    esac
    case "$o" in
        --enable-redis|--enable-memcached|--enable-memcache|--enable-igbinary|--enable-swoole|\
--enable-openswoole|--enable-excimer|--with-imagick|--with-gmagick|--with-mcrypt|--with-ssh2|\
--with-gearman|--disable-redis|--disable-memcached|--disable-memcache|--disable-igbinary|\
--disable-swoole|--disable-openswoole|--disable-excimer|--without-imagick|--without-gmagick|\
--without-mcrypt|--without-ssh2|--without-gearman) ;;
        *) return 0 ;;
    esac
    [ "$v" = no ] && s=-
    echo "$s$n"
}

# options: the options of a configure script (between './configure' and "$@", unquoted as
# tools/azsupport-ports.sh reads them) and the arguments, one per line
script_options() {
    awk -v q="'" '
        $0 == q "./configure" q " \\" { in_opts = 1; next }
        $0 == "\"$@\"" { in_opts = 0; next }
        in_opts { line = $0; sub(/ \\$/, "", line); sub("^" q, "", line); sub(q "$", "", line); gsub(q "\\\\" q q, q, line); print line }
    ' "$1"
}
wanted() {   # [<script>] [<options>]: the PECL extensions they turn on, in the order of PECL_ALL
    : > "$tmpd/opts"
    if [ $# -gt 0 ] && [ -f "$1" ] && head -n 1 "$1" | grep -q '^#!'; then script_options "$1" > "$tmpd/opts"; shift; fi
    for a in "$@"; do printf '%s\n' "$a" >> "$tmpd/opts"; done
    : > "$tmpd/on"
    while IFS= read -r o; do
        r="$(pecl_opt_name "$o")"
        [ -n "$r" ] || continue
        n="${r#?}"
        grep -vx "$n" "$tmpd/on" > "$tmpd/on.n"; mv "$tmpd/on.n" "$tmpd/on"
        case "$r" in +*) echo "$n" >> "$tmpd/on" ;; esac
    done < "$tmpd/opts"
    for n in $PECL_ALL; do grep -qx "$n" "$tmpd/on" && printf '%s ' "$n"; done
}

dl() {   # url file
    if command -v fetch > /dev/null 2>&1; then fetch -q -o "$2" "$1"
    else curl -fsSL -o "$2" "$1"; fi
}
sha256_of() { sha256 -q "$1" 2> /dev/null || sha256sum "$1" | cut -d ' ' -f 1; }
size_of() { wc -c < "$1" | tr -d ' '; }
mkval() {   # Makefile.pecl name: the value of its first line name=value
    awk -v k="$2" 'index($0, k "=") == 1 { v = substr($0, length(k) + 2); sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v); print v; exit }' "$1"
}

tree_version() {   # X.Y of the PHP source tree here
    [ -f main/php_version.h ] || { echo "$me: not a PHP source tree (no main/php_version.h): run it inside the tree" >&2; exit 2; }
    sed -n 's/^#define PHP_VERSION "\([0-9]*\.[0-9]*\).*/\1/p' main/php_version.h
}

ports_tree() {   # the tree of azsupport/ports to read: PECL_PORTS, else its archive of GitHub
    if [ -n "${PECL_PORTS:-}" ]; then
        [ -d "$PECL_PORTS/Mk" ] || fail "PECL_PORTS=$PECL_PORTS is not a checkout of azsupport/ports"
        echo "$PECL_PORTS"; return 0
    fi
    ref="${PECL_PORTS_REF:-main}"
    u="https://codeload.github.com/azsupport/ports/tar.gz/$ref"
    f="$work/azsupport-ports-$(printf '%s' "$ref" | tr '/' '-').tar.gz"
    say "fetching the ports $u" >&2
    dl "$u" "$f.part" || fail "cannot fetch $u (the ports, where the PECL extensions are)"
    mv "$f.part" "$f"
    d="$work/ports"
    rm -rf "$d"; mkdir -p "$d"
    tar -xzf "$f" -C "$d" --strip-components 1 || fail "cannot unpack $f"
    echo "$d"
}

port_of() {   # tree xy name: the directory of the port with the Makefile.pecl of the extension
    for mk in "$1"/*/php"$2"-*/Makefile.pecl; do
        [ -f "$mk" ] || continue
        [ "$(mkval "$mk" AZSUPPORT_PECL_NAME)" = "$3" ] && { dirname "$mk"; return 0; }
    done
    return 1
}

# the extension of a port: "name version account project tag file sha256 size"
port_facts() {
    mk="$1/Makefile.pecl"
    file="$(sed -n 's/^SHA256 (\(.*\)) = .*/\1/p' "$1/distinfo" | head -n 1)"
    sum="$(sed -n 's/^SHA256 (.*) = \(.*\)/\1/p' "$1/distinfo" | head -n 1)"
    size="$(sed -n 's/^SIZE (.*) = \(.*\)/\1/p' "$1/distinfo" | head -n 1)"
    echo "$(mkval "$mk" AZSUPPORT_PECL_NAME) $(mkval "$mk" DISTVERSION) $(mkval "$mk" GH_ACCOUNT) $(mkval "$mk" GH_PROJECT) $(mkval "$mk" GH_TAGNAME) $file $sum $size"
}

# fetch_names <name>...: those without an ext/<name> into ext/, from the ports
fetch_names() {
    xy="$(tree_version)"; short="$(echo "$xy" | tr -d .)"
    todo=""
    for n in "$@"; do
        if [ -f "ext/$n/config.m4" ] || [ -f "ext/$n/config0.m4" ] || [ -f "ext/$n/config9.m4" ]; then
            if [ -f "ext/$n/.azsupport-pecl" ]; then say "$n: ext/$n is there already ($(cat "ext/$n/.azsupport-pecl"))"
            else say "$n: ext/$n is part of PHP $xy itself"; fi
        else
            todo="$todo $n"
        fi
    done
    [ -n "$todo" ] || return 0
    tree="$(ports_tree)" || exit 1
    for n in $todo; do
        p="$(port_of "$tree" "$short" "$n")" ||
            fail "$n: azsupport/ports has no port of it for PHP $xy (no */php$short-*/Makefile.pecl with AZSUPPORT_PECL_NAME=$n at ${PECL_PORTS:-${PECL_PORTS_REF:-main}})"
        set -- $(port_facts "$p")
        [ $# -eq 8 ] || fail "$n: ${p#"$tree"/}: no version, archive or sum in its Makefile.pecl and distinfo"
        ver="$2"; acct="$3"; proj="$4"; tag="$5"; file="$6"; want="$7"; wsize="$8"
        u="https://codeload.github.com/$acct/$proj/tar.gz/$tag"
        say "$n $ver: ${p#"$tree"/}, $u"
        if [ -n "${PECL_DISTFILES:-}" ] && [ -f "$PECL_DISTFILES/$file" ] &&
            [ "$(sha256_of "$PECL_DISTFILES/$file")" = "$want" ]; then
            cp "$PECL_DISTFILES/$file" "$work/$file.part" || fail "$n: cannot copy $PECL_DISTFILES/$file"
            say "$n: $file of $PECL_DISTFILES"
        else
            dl "$u" "$work/$file.part" || fail "$n: cannot fetch $u"
        fi
        got="$(sha256_of "$work/$file.part")"; gsize="$(size_of "$work/$file.part")"
        [ "$got" = "$want" ] && [ "$gsize" = "$wsize" ] ||
            fail "$n: $file: SHA-256 $got, $gsize bytes; the distinfo of ${p#"$tree"/} has $want, $wsize bytes"
        mv "$work/$file.part" "$work/$file"
        x="$work/x-$n"
        rm -rf "$x"; mkdir -p "$x"
        tar -xzf "$work/$file" -C "$x" || fail "$n: cannot unpack $file"
        top="$(ls "$x")"
        [ -n "$top" ] && [ -d "$x/$top" ] || fail "$n: $file has no directory at its top"
        mv "$x/$top" "ext/$n" || fail "$n: cannot move it to ext/$n"
        for pf in "$p"/files/patch-*; do
            [ -f "$pf" ] || continue
            patch -p0 -N -s -f -d "ext/$n" -i "$pf" > "$work/patch-$n.log" 2>&1 ||
                { cat "$work/patch-$n.log" >&2; fail "$n: ${pf#"$tree"/} does not apply to ext/$n"; }
            say "$n: applied ${pf#"$tree"/}"
        done
        find "ext/$n" \( -name '*.orig' -o -name '*.rej' \) -exec rm -f {} + 2> /dev/null
        echo "$n $ver $file sha256 $want, ${p#"$tree"/}, azsupport/ports ${PECL_PORTS_REF:-main}" > "ext/$n/.azsupport-pecl"
    done
}

# knows <name>: ./configure has the option of the extension (its config.m4 was there at
# the last buildconf)
knows() { [ -f configure ] && grep -q -E -- "--(enable|with)-$1([^a-z0-9_-]|\$)" configure; }

prepare() {
    names="$(wanted "$@")"
    [ -n "$names" ] || { say "no PECL extension in the options: nothing to fetch (cc and make are enough)"; return 0; }
    fetch_names $names
    stale=""
    for n in $names; do knows "$n" || stale="$stale $n"; done
    [ -n "$stale" ] || { say "configure has the PECL extensions already:$( for n in $names; do printf ' %s' "$n"; done)"; return 0; }
    # PHP 5.6: autoconf 2.69 (the package autoconf269 of the repository azsupport, else autoconf2.69
    # of FreeBSD: the same programs autoconf2.69, autoheader2.69..., taken by DEFAULT_AUTOCONF of
    # the autoconf wrapper and PHP_AUTOCONF of build/build2.mk); autoconf 2.73 makes a configure
    # that stops with a syntax error, 2.71 (makedist.sh on Ubuntu) a good one
    acenv=""
    if [ "$(tree_version)" = 5.6 ]; then
        if command -v autoconf2.69 > /dev/null 2>&1; then
            acenv="DEFAULT_AUTOCONF=2.69 PHP_AUTOCONF=autoconf2.69 PHP_AUTOHEADER=autoheader2.69"
            acp="$(pkg which -q "$(command -v autoconf2.69)" 2> /dev/null)"
            case "$acp" in
                autoconf2.69-*) say "autoconf 2.69 of $acp of FreeBSD: autoconf269 of the repository azsupport is to take its place once it is published there (pkg install autoconf269)" ;;
            esac
        else
            acv="$(autoconf --version 2> /dev/null | sed -n '1s/.* //p')"
            case "$acv" in
                2.69|2.70|2.71) ;;
                *) if [ -n "$(pkg rquery '%n' autoconf269 2> /dev/null)" ]; then ach="pkg install autoconf269 (the repository azsupport)"
                   else ach="pkg install autoconf2.69 (FreeBSD: autoconf269 of the repository azsupport is not published yet)"; fi
                   fail "PECL$stale: PHP 5.6 needs autoconf 2.69 to make configure again (${acv:+autoconf $acv makes one that does not run}): $ach, then run this again" ;;
            esac
        fi
    fi
    command -v autoconf > /dev/null 2>&1 ||
        fail "PECL$stale: ./buildconf has to make configure again with them, which needs autoconf: pkg install autoconf (then run this again)"
    say "./buildconf --force: configure again with$stale (log: $work/buildconf.log)"
    # PHP 5.6 (make -f build/build.mk) makes configure again only when an m4 file is newer than
    # it, and the files of an archive keep the time of its release: without one it is made
    rm -f "$work/configure.before"
    [ -f configure ] && mv configure "$work/configure.before"
    # shellcheck disable=SC2086
    if ! env $acenv ./buildconf --force > "$work/buildconf.log" 2>&1; then
        [ -f configure ] || [ ! -f "$work/configure.before" ] || mv "$work/configure.before" configure
        tail -n 20 "$work/buildconf.log" >&2; fail "./buildconf --force failed (configure is the one of before)"
    fi
    if [ ! -x configure ]; then
        [ -f "$work/configure.before" ] && mv "$work/configure.before" configure
        fail "./buildconf made no configure (configure is the one of before)"
    fi
    for n in $stale; do knows "$n" || fail "$n: ./buildconf made a configure without the option of ext/$n"; done
    say "ready: configure made again with$stale"
}

check() {
    names="$(wanted "$@")"
    [ -n "$names" ] || return 0
    [ -f main/internal_functions.c ] || fail "no main/internal_functions.c: run it after ./configure"
    bad=""
    for n in $names; do
        if grep -q "phpext_${n}_ptr" main/internal_functions.c; then continue; fi
        if [ -f Makefile ] && grep -q "modules/$n\.la" Makefile; then continue; fi
        bad="$bad $n"
    done
    [ -z "$bad" ] || fail "configure did not build in the PECL extension(s)$bad that the options ask for: see config.log (ext/<name>; sh pecl.sh prepare ... before ./configure)"
    say "configure builds in the PECL extensions:$( for n in $names; do printf ' %s' "$n"; done)"
}

check_php() {
    php="$1"; shift
    [ -x "$php" ] || fail "no PHP binary $php"
    names="$(wanted "$@")"
    [ -n "$names" ] || return 0
    "$php" -n -m 2> /dev/null | tr 'A-Z' 'a-z' > "$tmpd/m"
    bad=""
    for n in $names; do grep -qx "$n" "$tmpd/m" || bad="$bad $n"; done
    [ -z "$bad" ] || fail "$php -n -m lacks the PECL extension(s)$bad that the options ask for"
    say "$php has the PECL extensions:$( for n in $names; do printf ' %s' "$n"; done)"
}

list() {
    xy="${1:-$(tree_version)}"; short="$(echo "$xy" | tr -d .)"
    tree="$(ports_tree)" || exit 1
    found=0
    for mk in "$tree"/*/php"$short"-*/Makefile.pecl; do
        [ -f "$mk" ] || continue
        p="$(dirname "$mk")"
        set -- $(port_facts "$p")
        printf '%-11s %-9s %-34s %s %s\n' "$1" "$2" "${p#"$tree"/}" "https://codeload.github.com/$3/$4/tar.gz/$5" "$7"
        for pf in "$p"/files/patch-*; do [ -f "$pf" ] && printf '%-11s %-9s   patch %s\n' "" "" "${pf#"$tree"/}"; done
        found=1
    done
    [ "$found" = 1 ] || fail "azsupport/ports has no PECL extension for PHP $xy"
}

# guard <configure>: the guard after its first line (#!); the names and the option of each
# (--enable- or --with-) as PECL_ALL and pecl_opt_name have them, no option spelled out (knows()
# reads configure for those)
guard() {
    f="$1"
    [ -f "$f" ] && head -n 1 "$f" | grep -q '^#!' || { echo "$me: $f is not a configure script" >&2; exit 2; }
    grep -q '^# azsupport/php-src: the PECL guard' "$f" && { say "$f has the guard already"; return 0; }
    en="" wi=""
    for n in $PECL_ALL; do
        case "$(pecl_opt_name "--enable-$n")" in +*) en="$en $n" ;; *) wi="$wi $n" ;; esac
    done
    {   head -n 1 "$f"
        cat << EOF
# azsupport/php-src: the PECL guard. No PECL extension is in this tarball, and this configure
# was made without them: each is a port of its own in https://github.com/azsupport/ports. The
# option of one that this configure does not know stops it, not a warning of an unknown option
# and a PHP without it: tools/pecl.sh of azsupport/php-src puts them into ext/ and makes
# configure again, without this guard (sh pecl.sh prepare <options>; autoconf is needed then),
# or install the package of the extension.
for azs_o
do
  case \$azs_o in
  --enable-*=no|--with-*=no) continue ;;
  --enable-*) azs_k=enable; azs_l="${en# }" ;;
  --with-*) azs_k=with; azs_l="${wi# }" ;;
  *) continue ;;
  esac
  azs_n=\`expr "x\$azs_o" : "x--\$azs_k-\([^=]*\)"\`
  for azs_x in \$azs_l
  do
    if test "x\$azs_n" = "x\$azs_x" && ! grep -q -E -- "--\$azs_k-\$azs_n([^a-z0-9_-]|\\\$)" "\$0"; then
      echo "configure: error: \$azs_o: the PECL extension \$azs_n is not in this tarball and this configure (a port of its own in azsupport/ports): sh pecl.sh prepare \$azs_o (tools/pecl.sh of azsupport/php-src, with autoconf), then ./configure again; or install the package of the extension" >&2
      exit 1
    fi
  done
done
EOF
        tail -n +2 "$f"
    } > "$f.guard" && cat "$f.guard" > "$f" && rm -f "$f.guard" || { echo "$me: cannot write $f" >&2; exit 2; }
    say "$f: the guard of the PECL options:$en$wi"
}

[ $# -ge 1 ] || usage
cmd="$1"; shift
# guard: the release tarball, no work directory
if [ "$cmd" = guard ]; then [ $# -eq 1 ] || usage; guard "$1"; exit $?; fi
work="${PECL_WORK:-$(pwd)/.pecl}"
mkdir -p "$work" 2> /dev/null || { echo "$me: cannot create $work" >&2; exit 2; }
tmpd="$(mktemp -d "${TMPDIR:-/tmp}/pecl.XXXXXX")" || exit 2
trap 'rm -rf "$tmpd"' EXIT
case "$cmd" in
    prepare) prepare "$@" ;;
    check) check "$@" ;;
    check-php) [ $# -ge 1 ] || usage; check_php "$@" ;;
    fetch) [ $# -ge 1 ] || usage; fetch_names "$@" ;;
    list) list "$@" ;;
    *) usage ;;
esac
