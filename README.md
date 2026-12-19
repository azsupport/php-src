<!-- freebsd-notes:start -->
> [!IMPORTANT]
> **This is `azsupport/php-src`, branch `freebsd/7.4`: not an official PHP release.**
>
> PHP 7.4 is end-of-life upstream. This branch is its last official release ([php/php-src](https://github.com/php/php-src), tag `php-7.4.33`) with the security fixes that came after it, as patches of this fork, each with its origin: the commits of php-src, adapted where the old code needs it, and the fixes of the branches that went on with PHP 7.4, Remi Collet's community security backports ([remicollet/php-src-security `PHP-7.4-security-backports`](https://github.com/remicollet/php-src-security/tree/PHP-7.4-security-backports)) among them; plus a few FreeBSD ports patches, for building PHP 7.4 by hand on FreeBSD.
>
> | | |
> |---|---|
> | Upstream | [php/php-src `php-7.4.33`](https://github.com/php/php-src/tree/php-7.4.33) @ `dca8d5565b94` |
> | PHP version | 7.4.33 (`phpversion()` unchanged); `php -v` adds `(fork: 261219-fbsd-dca8d556)` |
> | FreeBSD patches | from freebsd-ports `lang/php74` @ `036685c034ba`: applied and not applied, below |
> | Ready-to-build tarball | [freebsd-7.4-latest](https://github.com/azsupport/php-src/releases/tag/freebsd-7.4-latest): `configure` and parsers are pre-generated, no autoconf/bison/re2c needed |
> | Updated | 19.12.2026 (UTC), automatically by [tools/sync.sh](https://github.com/azsupport/php-src/blob/HEAD/tools/sync.sh) |
>
> **FreeBSD ports patches** from freebsd-ports [`lang/php74` @ `036685c034ba`](https://github.com/freebsd/freebsd-ports/tree/036685c034ba/lang/php74/files):
>
> **Applied** (commit "Apply curated FreeBSD ports patches"):
>
> - `patch-build_Makefile.global` (`build/Makefile.global`): 'make test' does not stop when the egrep that copies the loaded php.ini and the scanned .ini files into tmp-php.ini finds nothing (an empty php.ini, a scan directory without .ini files): BSD make runs the recipe with sh -e.
> - `patch-sapi_apache2handler_config.m4` (`sapi/apache2handler/config.m4`): 'make install' installs the module without editing httpd.conf (no apxs -a).
> - `patch-sapi_fpm_config.m4` (`sapi/fpm/config.m4`): Report the listen queue via SO_LISTENQLEN; FreeBSD's struct tcp_info lacks the Linux fields.
> - `patch-sapi_fpm_www.conf.in` (`sapi/fpm/www.conf.in`): Document that IPv4-mapped addresses are disabled by default on FreeBSD.
>
> **Not applied:**
>
> - `patch-configure.ac`: three hunks are the ports build layout, which makes php_config.h include ext/php_config.h that only the port's Makefile creates (a hand build fails without it), drops the configure pthreads check and sets the ports' PEAR include_path, and two do not matter here: the nanosleep hunk (libc before librt) would only drop a NEEDED librt.so.1 (librt is part of the base system), and php-src has no include/ for the header hunk to leave out. The port has no ifunc hunk; the fork takes that of lang/php83 (compat-freebsd-ifunc.patch; aZ, 09.11.2026), so configure checks the ifunc and target attributes on FreeBSD too
> - `patch-ext_mysqli_mysqli__api.c`, `patch-ext_mysqli_mysqli__nonapi.c`, `patch-ext_mysqli_mysqli__prop.c`, `patch-ext_mysqli_php__mysqli__structs.h`: ports split packaging of ext/mysqli (built alone with phpize, where the ext/mysqlnd headers are missing); not needed when building from the full source tree
> - `patch-ext_pcre_pcre2lib_sljit_sljitConfigInternal.h`: PowerPC 32-bit, for the copy of PCRE2 that upstream bundles; this fork bundles PCRE2 10.49 instead (freebsd/pcre.conf), whose sljit already leaves out __builtin___clear_cache on every PowerPC (SLJIT_CONFIG_PPC, 32 and 64 bit), so its change is there already
> - `php-fpm.in`: the rc.d script of the port, not a source patch; your own rc.d scripts stay in use
>
> **Build compatibility patches by azsupport** (commit "Apply build compatibility patches"):
>
> - `compat-apache-module-name.patch`: make install puts the Apache module into the modules directory of Apache as libphp74.so instead of libphp7.so (every branch of this fork: libphpXY.so), so that the builds of several PHP versions do not overwrite each other. httpd.conf is not changed: the install names the LoadModule line it needs. (azsupport)
> - `compat-c99.patch`: Fix configure test programs that clang 16 and newer (FreeBSD 14/15 base: clang 19) and gcc 14 and newer reject for their implicit int return type or an implicit function declaration, so they failed silently: whether write(2) to stdout works (the CLI then wrote through stdio instead of write(2)), the run check of PHP_CHECK_FUNC_LIB (functions found only in a separate library), the reentrant time function type, and the GNU libiconv check of iconv (printf without <stdio.h>: a GCC build took libiconv for an unknown iconv, dropped -liconv from the later checks and lost errno support, ICONV_SUPPORTS_ERRNO 0). The sources need no change for those compilers. (azsupport; configure results checked against a run with those errors turned into warnings: identical main/php_config.h)
> - `compat-curl-openssl3.patch`: ext/curl configure: libcurl built with OpenSSL 3 is no longer taken for an old OpenSSL (the check knew only "OpenSSL/1.1"), which defined HAVE_CURL_OLD_OPENSSL, required openssl.pc and linked curl.so with libssl and libcrypto for nothing (the locking callbacks are for ZTS builds of OpenSSL before 1.1). The check program of php-src 8.3 and later, with <stdio.h> for its sscanf. (php-src b222c020bf (GH-13262, 14.02.2024): the check program only)
> - `compat-freebsd-ifunc.patch`: configure checks the ifunc and target function attributes on FreeBSD too, as the official port of PHP 8.3 does, so that PHP picks its SIMD code by the CPU at run time. Upstream 7.4 skips both checks on FreeBSD (PHP bug #77284, FreeBSD 11), and that code ran only where the -march of the build had the instructions. Its SIMD code (base64 with SSSE3 and AVX2, the string functions with SSE4.2) is all in x86-64-v3, so a v3 build is the same; with x86-64-v2 base64 gets AVX2 where the CPU has it. (freebsd-ports lang/php83/files/patch-configure.ac @ eb0100f974b6, its ifunc hunk only, the same change; lang/php74 has no such hunk, the fork takes that of 8.3 (aZ, 09.11.2026))
> - `compat-openssl3.patch`: Build and run against OpenSSL 3 (FreeBSD 14/15 base): guard OPENSSL_SSLV23_PADDING (gone in OpenSSL 3), with --with-openssl-legacy-provider (the option of PHP 8.4, off by default) load the legacy provider for RC4 (the default of openssl_seal()), Blowfish, DES, RC2, CAST5 and MD4, and return only the public part from openssl_csr_get_public_key(). No change with OpenSSL 1.1. (azsupport; padding guard and CSR public key extraction as in php-src PHP-8.1 ext/openssl/openssl.c, provider loading per OSSL_PROVIDER_load(3), its configure option as in php-src PHP-8.4 (GH-13951); tested against OpenSSL 3.5.6)
>
> **PECL extensions**: not in this tree; each is a port of its own in [azsupport/ports](https://github.com/azsupport/ports) (`<category>/phpXY-<name>`: its version, archive and patches), and [`tools/pecl.sh`](https://github.com/azsupport/php-src/blob/HEAD/tools/pecl.sh) puts those the configure options ask for into `ext/` (then `./buildconf --force`, which needs autoconf).
>
> **Bundled curl** (commit "Bundle curl"), used only with `--with-curl=bundled`:
>
> - curl 8.24.0 ([release tarball](https://github.com/curl/curl/releases/download/curl-8_24_0/curl-8.24.0.tar.xz), SHA-256 `fc2186817a3966cc`) in `ext/curl/libcurl`; patch `curl-8.24.0.patch` (freebsd-ports): FreeBSD ports patch of the curl configure: accept -D in CFLAGS and -l in LDFLAGS, keep the -O flags of CFLAGS (PR 150854, 177401, 180944), and the libraries it needs in `ext/curl/deps`: c-ares 1.34.9, nghttp2 1.71.0, brotli 1.2.1, zstd 1.6.0, libidn2 2.3.8, libpsl 0.23.3, libssh2 1.11.1, with the public suffix list of 30.11.2026 (their upstream release files, [`freebsd/curl-deps.conf`](https://github.com/azsupport/php-src/blob/HEAD/freebsd/curl-deps.conf)). `--with-curl=bundled` builds all of it into PHP, static, with the OpenSSL of the build (3.0 or later, so not FreeBSD 13.x base): no package needed. c-ares resolves names (a lookup that runs into the timeout ends at once); left out: IMAP, POP3, SMTP, WebSocket, NTLM, DICT, Gopher, IPFS, MQTT, RTSP, Telnet, TFTP, LDAP, GSSAPI; SCP and SFTP with libssh2. Plain `--with-curl` still takes the libcurl of the system.
>
> **Bundled PCRE** (commit "Bundle PCRE"):
>
> - PCRE2 10.49 ([release tarball](https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.49/pcre2-10.49.tar.bz2), SHA-256 `53c156e1ba416a20`, the same as in freebsd-ports `devel/pcre2`) in `ext/pcre/pcre2lib` instead of the copy upstream bundles; every function of it is renamed to `php_pcre*` (`main/php_compat.h`), so a PCRE library that another module loads into the same process (the libpcre2 of Apache) stays separate; `tests-7.4.patch`: ext/pcre tests that print messages of the library: the wording of PCRE2 10.37+ ("atomic assertion expected", the offset after the character) as well as the old one, as php-src has them since 8.1 and 8.3. `--with-external-pcre` still takes the library of the system.
>
> **Build options of this fork** (commit "Add the build options of this fork"), off unless given to configure:
>
> - `--enable-opcache-static`: OPcache built into PHP instead of opcache.so, as PHP 8.5 always does: the module registers the zend_extension in its MINIT, and the startup of the zend_extension registers the INI entries after its globals, in the order opcache.so has. No zend_extension line is needed; zend_extension=opcache.so is skipped quietly, also when an old opcache.so is still in extension_dir. With OPcache built in, opcache.huge_code_pages (where the code of it is compiled at all: not with --disable-huge-code-pages) is ignored with one warning at startup (ini_get and phpinfo still show the configured value), since the move of php-src before 8.5 would remap the remapping code too and crash. Without the option opcache.so is built as before.
> - `--disable-extension-loading`: PHP loads no extensions at run time: extension= and zend_extension= lines, dl() and php -z are refused with a warning that names the file, a line for an extension that is built in (extension=mysqli) is skipped quietly, phpinfo() shows "Dynamic Library Support: disabled", and configure stops when an extension would be built as .so (OPcache: --enable-opcache-static). Without the option nothing changes.
> - `PHP_BUILD_PROVIDER=<text> in the environment of configure`: configure takes PHP_BUILD_PROVIDER from its environment, as PHP 8.1 and later do, and phpinfo() shows it in the row "Build Provider" under "Build Date"; in the HTML of phpinfo() each https:// address in it is a link. Without the variable nothing changes.
>
> The upstream `.github/` CI configuration is removed so that php-src CI does not
> run in this fork. Provided as is, without warranty, by [aZBSD.com](https://azbsd.com) and [aZsupport.com](https://azsupport.com).

> [!NOTE]
> **Security fixes after the release** (commit "Backport security fixes"): PHP 7.4 is end-of-life upstream, and these are the fixes that came after `php-7.4.33`, 105 patches `freebsd/patches/7.4/backport-NNN-*.patch` from php-src and the branches that went on with PHP 7.4, Remi Collet's community security backports ([remicollet/php-src-security `PHP-7.4-security-backports`](https://github.com/remicollet/php-src-security/tree/PHP-7.4-security-backports)) among them, each with its origin:
>
> - `001`: bug #81740 (CVE-2022-31631): PDO::quote() may return unquoted string (php-src commit 921b6813da3237a83e908998483f46ae3d8bacba (Christoph M. Becker, 18.12.2022, PHP-8.0))
> - `002`: bug #81744 (CVE-2023-0567): Crypt: Fix validation of malformed BCrypt hashes (php-src commit c840f71524067aa474c00c3eacfb83bd860bfc8a (Tim Düsterhus, 12.02.2023, PHP-8.0))
> - `003`: bug #81744 (CVE-2023-0567): Crypt: Fix possible buffer overread in php_crypt() (php-src commit a92acbad873a05470af1a47cb785a18eadd827b5 (Tim Düsterhus, 12.02.2023, PHP-8.0))
> - `004`: bug #81746 (CVE-2023-0568): Fix array overrun when appending slash to paths (php-src commit ec10b28d64decbc54aa1e585dce580f0bd7a5953 (Niels Dossche, 12.02.2023, PHP-8.0))
> - `005`: Fix repeated warning for file uploads limit exceeding (php-src commit e45850c195dcd5534394cf357a3f776d4916b655 (Jakub Zelenka, 14.02.2023, PHP-8.0))
> - `006`: GHSA-54hq-v5wp-fqgv (CVE-2023-0662): Introduce max_multipart_body_parts INI (php-src commit 716de0cff539f46294ef70fe75d548cd66766370 (Jakub Zelenka, 14.02.2023, PHP-8.0))
> - `007`: GHSA-76gg-c692-v2mw (CVE-2023-3247): SOAP HTTP Digest authentication: the random bytes of the client nonce checked, and 16 of them instead of 8; with the build fix of GH-11382 (the header of bin2hex()) (php-src commits 05724482637904235b95082d06e0dc01965c73d0 (Remi Collet, 06.06.2023, PHP-8.0), ac4254ad764c70cb1f05c9270d8d12689fc3aeb6 (Niels Dossche, 06.06.2023, PHP-8.0), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (0cfca9aa13))
> - `008`: GHSA-jqcx-ccgc-xwhv (CVE-2023-3824): Fix buffer mismanagement in phar_dir_read() (php-src commit 80316123f3e9dcce8ac419bd9dd43546e2ccb5ef (Niels Dossche, 31.07.2023, PHP-8.0))
> - `009`: GHSA-3qrf-m4j2-pcrr (CVE-2023-3823): Sanitize libxml2 globals before parsing (php-src commit c283c3ab0ba45d21b2b8745c1f9c7cbfe771c975 (Niels Dossche, 31.07.2023, PHP-8.0); and remicollet/php-src-security PHP-7.4-security-backports commit 24e669e790 (Remi Collet, 01.08.2023))
> - `010`: Windows build: the libzip_a.lib of VS16, built with zip_algorithm_xz, needs the lzma symbols (remicollet/php-src-security PHP-7.4-security-backports commit d8de754b37 (Jan Ehrhardt, 03.12.2023))
> - `011`: GHSA-wpj3-hf5j-x4v4 (CVE-2024-2756, a bypass of the partial fix of CVE-2022-31629): __Host-/__Secure- cookie bypass due to partial CVE-2022-31629 fix (php-src commit 093c08af25fb323efa0c8e6154aa9fdeae3d3b53 (Niels Dossche, 09.04.2024, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (a6c1c62a25))
> - `012`: GHSA-q6x7-frmf-grcw (published as GHSA-h746-cjrr-wfmr, CVE-2024-3096): password_verify can erroneously return true (php-src commit 0ba5229a3f7572846e91c8f5382e87785f543826 (Jakub Zelenka, 09.04.2024, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (4a7ceb9d64))
> - `013`: GHSA-pc52-254m-w9w7 (CVE-2024-1874): proc_open() on Windows: the arguments of a .bat or .cmd command escaped for cmd.exe (command injection) (php-src commit e3c784f2bfb6029b49d27783b2efc87ee6923f79 (Jakub Zelenka, 09.04.2024, PHP-8.1), adapted to PHP 7.4 by Jan Ehrhardt in remicollet/php-src-security PHP-7.4-security-backports (408692d76c))
> - `014`: GHSA-w8qr-v226-r27w (CVE-2024-5458): FILTER_VALIDATE_URL: a URL with an IPv6 host was accepted before the rest of it was checked (filter bypass) (php-src commit 7e0e3cc820c493301409a0ce2b6ef95e0ab06b0c (Niels Dossche, 05.06.2024, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (08be64e401))
> - `015`: GHSA-9fcc-425m-g385 (CVE-2024-5585, a bypass of CVE-2024-1874): proc_open() on Windows: a command name with trailing spaces got around the escaping for cmd.exe; its tests marked XFAIL for 7.4 in the branch of Remi Collet; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit 4b15f5d4ec750b31ec8911f5eb0915a45f96feca (Niels Dossche, 05.06.2024, PHP-8.1), adapted to PHP 7.4 by Jan Ehrhardt in remicollet/php-src-security PHP-7.4-security-backports (6576038384); and remicollet/php-src-security PHP-7.4-security-backports commit d27a66a9cb (Jan Ehrhardt, 09.06.2024))
> - `016`: GHSA-3qgc-jrrr-25jv (CVE-2024-4577, a bypass of CVE-2012-1823): PHP-CGI on Windows: command line options injected through the best-fit mapping of non-ASCII characters of the query string (php-src commit 938267314835de3c2ed1a3da4f2959f1d2709468 (Niels Dossche, 05.06.2024, PHP-8.1))
> - `017`: GHSA-9pqp-7h25-4f32 (CVE-2024-8925): multipart/form-data: a boundary longer than the read buffer split the request wrongly (data integrity); boundaries limited as RFC 1521 allows; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commits 4bcc7d5778e70858b4c54c07d21f40ffb09979e2 (Jakub Zelenka, 23.09.2024, PHP-8.1), d65a1e6f9171e01ca81adc8d9dd1daf3125efc36 (Arnaud Le Blanc, 23.09.2024, PHP-8.1); and remicollet/php-src-security PHP-7.4-security-backports commit 29065f33f3 (Remi Collet, 26.09.2024))
> - `018`: GHSA-p99j-rfp4-xqvq (CVE-2024-8926, a bypass of CVE-2024-4577): PHP-CGI on Windows: no command line options from the query string when PHP runs as CGI (php-src commit 4b9cd27ff5c0177dcb160caeae1ea79e761ada58 (Niels Dossche, 23.09.2024, PHP-8.1))
> - `019`: GHSA-94p6-54jq-9mwp (CVE-2024-8927): PHP-CGI: cgi.force_redirect bypassed through an environment variable of another name; behind Apache only REDIRECT_STATUS counts (php-src commit c1c14c8a0f1067baac1b22474df19266afe21a4d (Niels Dossche, 23.09.2024, PHP-8.1))
> - `020`: GHSA-865w-9rf3-2wh5 (CVE-2024-9026): FPM: Logs from childrens may be altered; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit 4580b8b3e1495df45a894ab928b23067159eedb8 (Jakub Zelenka, 23.09.2024, PHP-8.1); and remicollet/php-src-security PHP-7.4-security-backports commit bc574c2565 (Remi Collet, 26.09.2024))
> - `021`: GHSA-5hqh-c84r-qjcv (CVE-2024-11236): Integer overflow in the dblib quoter causing OOB writes (php-src commits 69c5f68fdc3deed9ebce2cc44b4bf5e0c47cd28f (Niels Dossche, 17.11.2024, PHP-8.1), d9baa9fed8c3ba692a36b388c0c7762e5102e2e0 (Niels Dossche, 17.11.2024, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (97546df8d6, 0530cbfe5c))
> - `022`: GHSA-c5f2-jwm7-mmq2 (CVE-2024-11234): Stream HTTP fulluri CRLF injection (php-src commit 426a6d4539ebee34879ac5de857036bb6ff0e732 (Jakub Zelenka, 17.11.2024, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (494de65139))
> - `023`: GHSA-g665-fm4p-vhff (CVE-2024-8932): OOB access in ldap_escape; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit f9ecf90070a11dad09ca7671a712f81cc2a7d52f (Niels Dossche, 17.11.2024, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (50e9e72530); and remicollet/php-src-security PHP-7.4-security-backports commit 458a1fd247 (Jamal Tantaoui, 25.10.2026))
> - `024`: GHSA-r977-prxv-hc43 (CVE-2024-11233): the convert.quoted-printable-decode filter read one byte past its buffer (the bound is checked first now) (php-src commit 81030c9bbb5cd2e740b8398bb7212df9709f0274 (Niels Dossche, 17.11.2024, PHP-8.1))
> - `025`: GHSA-4w77-75f9-2c8w: the built-in web server of the CLI: the content type of a request without one left at that of the previous request (use after free in sapi_read_post_data) (php-src commit 7dd336ae838bbf2c62dc47e3c900d657d3534c02 (Niels Dossche, 18.11.2024, PHP-8.1))
> - `026`: GHSA-h35g-vwh6-m678 (CVE-2024-8929): Mysqlnd - various heap buffer over-reads; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commits 2f5aa9f9d150ca56e356f3ca9acf9d530108cb08 (Jakub Zelenka, 17.11.2024, PHP-8.1), 32f905f1d689aaa8eacd6331a18c0dd45972c3c1 (Jakub Zelenka, 18.11.2024, PHP-8.1), 51f5539914ae62ef8568ea1ed302dceda897c439 (Jakub Zelenka, 24.11.2024, PHP-8.1), eb951b3d11109aa16982a2132f8d1fd5129edc9e (Jakub Zelenka, 24.11.2024, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (e8bc357123); and remicollet/php-src-security PHP-7.4-security-backports commit 016ffd6131 (Remi Collet, 27.11.2024))
> - `027`: GH-12046: Avoid using uninitialised struct (php-src commit 7e7817bc2f82570bbc510a2bf5e4e0ec09dbc774 (Mikhail Galanin, 25.11.2023, PHP-8.1))
> - `028`: GHSA-v8xr-gpvj-cx9g (CVE-2025-1217): the http:// stream wrapper took folded lines of a response header (a line that starts with a space or a tab) for headers of their own (php-src commit d20b4c97a9f883b62b65b82d939c5af9a2028ef1 (Jakub Zelenka, 11.03.2025, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (bf4a8df2b3))
> - `029`: GHSA-pcmh-g36c-qc44 (CVE-2025-1734): the http:// stream wrapper took response header lines without a colon for headers (php-src commit 0548c4c1756724a89ef8310709419b08aadb2b3b (Jakub Zelenka, 11.03.2025, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (0b965cf85f))
> - `030`: GHSA-52jp-hrpf-2jff (CVE-2025-1861): the http:// stream wrapper cut the Location header of a redirect at 1024 bytes (php-src commit ac1a054bb3eb5994a199e8b18cca28cbabf5943e (Jakub Zelenka, 11.03.2025, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (5418040dca))
> - `031`: GHSA-hgf5-96fm-v528 (CVE-2025-1736): the http:// stream wrapper: the check of the user headers for CRLF (the Authorization header from the URL left out) (php-src commit 41d49abbd99dab06cdae4834db664435f8177174 (Jakub Zelenka, 11.03.2025, PHP-8.1))
> - `032`: GH-11160: Few tests failed building with new libxml 2.11.0 (php-src commit 7c0dfc5cf58d3c445b935fa14ea8f5f13568c419 (Niels Dossche, 06.05.2023, PHP-8.1))
> - `033`: the build with libxml2 2.12 and later (its changed API; php-src 0a39890c) (php-src commit fa6a0f80f644932506666beb7c85e4041c4a4646 (Niels Dossche, 12.10.2024, PHP-8.1))
> - `034`: GH-14816: the fixes of php-src for libxml2 2.13.2 (php-src commit bb46b4b799b583528025a775af45308133bfd4c1 (Niels Dossche, 12.10.2024, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (aa8817ab42))
> - `035`: GHSA-p3x9-6h7p-cgfc (CVE-2025-1219): Libxml streams wrong `content-type` on redirect (php-src commit b6004a043c16b211d462218fbb3f72db68ec2b18 (Tim Düsterhus, 11.03.2025, PHP-8.1))
> - `036`: GHSA-wg4p-4hqh-c3g9: xml_parse_into_struct(): XML_OPTION_SKIP_TAGSTART longer than the name of a tag read past its end (php-src commit 0e715e71d945b68f8ccedd62c5960df747af6625 (Niels Dossche, 11.03.2025, PHP-8.1))
> - `037`: GH-12702: Libxml2 2.12.0 issue building from src (php-src commit 6a76e5d0a2dcf46b4ab74cc3ffcbfeb860c4fdb3 (Niels Dossche, 22.11.2023, PHP-8.1))
> - `038`: GHSA-453j-q27h-5p8x (CVE-2025-6491): SOAP: a QName longer than 2 GB left a node without a name with libxml2 before 2.13 (NULL pointer dereference) (php-src commit 9cb3d8d200f0c822b17bda35a2a67a97b039d3e1 (Ahmed Lekssays, 24.06.2025, PHP-8.1))
> - `039`: GHSA-3cr5-j632-f35r (CVE-2025-1220): Null byte in hostnames (php-src commit cac8f7f1cf4939f55f06b68120040f057682d89c (Jakub Zelenka, 23.06.2025, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (d407d8a873))
> - `040`: GHSA-hrwm-9436-5mv3 (CVE-2025-1735): Pgsql escaping no error checks (php-src commit 9376aeef9f8ff81f2705b8016237ec3e30bdee44 (Jakub Zelenka, 23.06.2025, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (df2ecf3425); and remicollet/php-src-security PHP-7.4-security-backports commit 68c07d5a90 (Jamal Tantaoui, 25.10.2026))
> - `041`: GH-20584 (GHSA-3237-qqm7-mfv7, CVE-2025-14177): Information Leak of Memory (php-src commit c5f28c7cf0a052f48e47877c7aa5c5bcc54f1cfc (Niels Dossche, 16.12.2025, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (6cf0fb3c48))
> - `042`: GHSA-8xr5-qppj-gvwj (CVE-2025-14180): its test only (the code of 7.4 is not affected) (php-src commit 727a4ddc39ca9b78131e06b5537fe8b6c3dd6fe7 (Jakub Zelenka, 16.12.2025, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (cfa5b78b80))
> - `043`: GHSA-h96m-rvf9-jgm2 (CVE-2025-14178): array_merge() and array_merge_recursive(): the number of the elements of all arrays counted in 64 bits and kept below HT_MAX_SIZE (integer overflow, heap buffer overflow) (php-src commit 8b801151bd54b36aae4593ed6cfc096e8122b415 (Niels Dossche, 16.12.2025, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (84b83e2979))
> - `044`: GHSA-www2-q4fc-65wf: ip2long(), long2ip(), getservbyname(), getservbyport(), getprotobyname(), gethostbyname(), gethostbynamel(), checkdnsrr(), getmxrr() and dns_get_record() refuse names with a NUL byte, which cut them short (php-src commit ed70b1ea43a9b7ffa2f53b3e5d6ba403f37ae81c (Niels Dossche, 16.12.2025, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (3e9d47f6cc))
> - `045`: GHSA-85c2-q967-79q5 (CVE-2026-6722): [soap] Fix stale SOAP_GLOBAL(ref_map) pointer with Apache Map (php-src commit aee3b3ac9b816b0def1c462695b483b49a83148e (Ilija Tovilo, 06.05.2026, PHP-8.2))
> - `046`: GHSA-m33r-qmcv-p97q (CVE-2026-7261): [soap] Fix use-after-free after header parsing failure with SOAP_PERSISTENCE_SESSION (php-src commit db2a7f9348fd5dda5fd162061786a664c417bf5b (Ilija Tovilo, 06.05.2026, PHP-8.2))
> - `047`: GHSA-hmxp-6pc4-f3vv (CVE-2026-7262): [soap] Fix broken Apache map value NULL check (php-src commit 79551ab8b1a97760c739e372f9bc359619f3554d (Ilija Tovilo, 06.05.2026, PHP-8.2))
> - `048`: GHSA-7qg2-v9fj-4mwv (CVE-2026-6735): [fpm] XSS within status endpoint (php-src commit 99a5ad7441de9914246c7863adb6997396008b9d (Jakub Zelenka, 06.05.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (aeaf48ca0b))
> - `049`: GHSA-wm6j-2649-pv75 (CVE-2026-7259): its test only (the code of 7.4 is not affected) (php-src commit 79a054eae016c56409432e69aebc8ca908a88838 (vi3tL0u1s, 06.05.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (270ef4b743))
> - `050`: GHSA-96wq-48vp-hh57 (CVE-2026-7568): [metaphone] Fix signed integer overflow of char array offset (php-src commits 47def8ce1db1fdbffcfc1f5bb11877a0e22d4b32 (Tim Düsterhus, 06.05.2026, PHP-8.2), fee84dd8c7699e4e7f9b2e864a393ee5a372f974 (Ilija Tovilo, 06.05.2026, PHP-8.2))
> - `051`: GHSA-m8rr-4c36-8gq4 (CVE-2026-7258): Consistently pass unsigned char to ctype.h functions (php-src commit a38418777f65780d9d622197677e90567690fc07 (Ilija Tovilo, 06.05.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet and Jamal Tantaoui in remicollet/php-src-security PHP-7.4-security-backports (b44c4c80d8, 2c4b0c49d0))
> - `052`: GH-22186: ext/openssl: openssl_encrypt() zend mm heap overflow on AES-WRAP-PAD mode (php-src commit cbc0489126a7682796aad1e5fb4e51de74af162c (David Carlier, 30.06.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (e058b01e1b))
> - `053`: CVE-2026-9672: the GIF LZW decoder of the bundled libgd (the libgd patch for CVE-2026-9672) (php-src commit fcd691b377d02285740744bee17c0f298be227d5 (Ilija Tovilo, 28.07.2026, PHP-8.2))
> - `054`: GHSA-7qpv-r5mr-78m4 (CVE-2026-17543): Fix SQL injection in ext-pgsql via E'...' backslash breakout (php-src commit ab048bd83b578119cf81b456526d50498421d617 (Ilija Tovilo, 28.07.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (6a80d9d36a))
> - `055`: GHSA-vc5h-9ppw-p5f3 (CVE-2026-7260): phar: a tar archive with circular symbolic links crashed; left out: circular_symlinks.tar, circular_symlinks_long.tar, circular_symlinks_rho.tar, binary, which a patch cannot carry, and the test that needs it (ghsa-vc5h-9ppw-p5f3-symlink-circular.phpt) (php-src commit 2e0fa0a44441d74bf8cc4e1ce1c8af9cd4209f52 (Jakub Zelenka, 28.07.2026, PHP-8.2))
> - `056`: GH-22643: Fix leak on double DatePeriod::__construct() call (php-src commit 2d86f8cf489ea5410edd19d301c1aefe330599ab (Ilija Tovilo, 15.07.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (bbb027263b); and remicollet/php-src-security PHP-7.4-security-backports commit 575c10c4e0 (Jamal Tantaoui, 25.10.2026))
> - `057`: GHSA-88hq-2827-7pg6 (CVE-2026-92842): Fix heap-buffer-overflow in convert stream filters with NUL in line-break-chars (php-src commit b4e3397ec8f4f647e6e019dbf79870fc2f14ba78 (geeknik, 18.09.2026, PHP-8.2))
> - `058`: GHSA-62xp-839h-2637 (CVE-2026-91768): FastCGI allowed_clients compared only 96 bits of IPv6 addresses; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit dcdfcf86fcf7f42fa98dd3d000f310ebdad41965 (Alexandre Daubois, 18.09.2026, PHP-8.2); and remicollet/php-src-security PHP-7.4-security-backports commit 56e86d7d7b (Remi Collet, 02.10.2026))
> - `059`: GHSA-vvx9-73fr-5jjx (CVE-2026-91769): Do not fall back to CN if the cert has a service ID (php-src commit 0bb308eb4cf699e707efbcf97ffb70e46a176be7 (Jakub Zelenka, 18.09.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (da1db02333))
> - `060`: GHSA-xr7j-rvgx-xq5p (CVE-2026-91767): OOB read in php_openssl_matches_wildcard_name() (php-src commit 78cc82b37a340840c6fbff676f513eb4e3d96533 (Jakub Zelenka, 18.09.2026, PHP-8.2))
> - `061`: GHSA-r6x9-5r99-36j7 (CVE-2025-1218): Various packet overreads in mysqlnd wireprotocol, the part of the fix that applies to 7.4; the tests of the rest marked XFAIL in the branch of Remi Collet; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit 114dbb74368e6a6cd6e48ddb4a76dbe8728b84e2 (Jakub Zelenka, 18.09.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (2af14de0f2); and remicollet/php-src-security PHP-7.4-security-backports commits 157ce359aa (Remi Collet, 02.10.2026), cfbfb61cdc (Remi Collet, 06.10.2026))
> - `062`: GH-11274: POST/PATCH request via file_get_contents + stream_context_create switches to GET after a HTTP 308 redirect (php-src commit 1ede3137c9abe19da1fafef66d8e4038c63516b4 (Niels Dossche, 19.05.2023, PHP-8.1), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (c812ca1d4d))
> - `063`: GHSA-fpwc-w8rq-cr92 (CVE-2026-91766): Strip credentials from user headers on cross-origin redirects; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit 5af9465ca890be679033d5fb0dc89b6ea071326b (Alexandre Daubois, 18.09.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (dc1f36a75a); and remicollet/php-src-security PHP-7.4-security-backports commit 0c4f7d1271 (Remi Collet, 06.10.2026))
> - `064`: GHSA-rgrp-mwpx-f6rm (CVE-2026-91765): Unbounded recursion in ext/soap XML parsing and decoding (php-src commit 3655b79c7bfa90db004d75a3b282ed0f538f4836 (Alexandre Daubois, 18.09.2026, PHP-8.2))
> - `065`: GHSA-cj93-vc83-wgqv (CVE-2025-14181): SOAP client: the sizes of a chunked HTTP response and of the location of a redirect computed without integer overflow and bounded (heap buffer overflow); its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commits 3aedde06bc329f139de811dc66244ec26c96820c (Jakub Zelenka, 18.09.2026, PHP-8.2), b11bd1d9390bb203684e3d4aa5e1104ea842de6f (Nora Dossche, 18.09.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (9b8abad487, 0c5cff7d2a); and remicollet/php-src-security PHP-7.4-security-backports commit 33ebdf84d4 (Ondřej Surý, 21.10.2026))
> - `066`: GHSA-j3wh-g957-2m85 (CVE-2026-6103): Phar tar entry injection (php-src commit 0994e2e887cd993866b5e4d7dba2fade5caeefec (Jakub Zelenka, 18.09.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (f3432d2d2a))
> - `067`: GHSA-9f67-6fw4-hpfp (CVE-2026-17545): Windows: the reserved device names (CON, NUL, COM1, ...) refused as a component of a path in file system functions (php-src commit f785c3f6ce2917c20529c12da80e20f9e1c5e493 (Shivam Mathur, 18.09.2026, PHP-8.2))
> - `068`: GHSA-ch8v-r6jh-4vvr: Encode 0xFF in FILTER_SANITIZE_ENCODED (php-src commit 7ac9700d0d46a7b96e72e330efd295a3332124b0 (Ilia Alshanetsky, 18.09.2026, PHP-8.2))
> - `069`: GH-23467 (GHSA-7875-c8px-7q5f, CVE-2026-93682): [http] Fix out-of-bounds read on empty Location header (php-src commits 547566f17a12b4900efb69a7cf8cd325d00613a2 (Ilia Alshanetsky, 18.09.2026, PHP-8.2), 64664758cd8ee5928acf25b3f9ae11c7571c1b39 (Jordi Kroon, 18.09.2026, PHP-8.2))
> - `070`: GHSA-w8hw-w9fx-j79w, GHSA-6wmf-4rv5-p3rp (CVE-2026-109618, CVE-2026-109619): Avoid state corruption via bailout; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit 712e60f9edfd03f0960fc4fc3c2c375f42b90aa2 (Arnaud Le Blanc, 18.10.2026, PHP-7.4-CVE-2026-109618-109619), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (802c210753); and remicollet/php-src-security PHP-7.4-security-backports commit 6aa086f68b (Remi Collet, 29.10.2026))
> - `071`: GH-12705: Segmentation fault in fpm_status_export_to_zval (php-src commit df259f88daaf7df5673fd78a0a1b76a1d831d0a2 (Patrick Prasse, 01.12.2023, PHP-8.1))
> - `072`: GH-23497: mysqlnd: the message of an OK packet read past the body of the packet; rejected now (php-src commit 9e5cf96095ca54543c68787092cc28fcc4bc534d (Ilia Alshanetsky, 30.08.2026, PHP-8.4), adapted to PHP 7.4 by Ondřej Surý in remicollet/php-src-security PHP-7.4-security-backports (169e52d0e8))
> - `073`: GHSA-q23r-hr55-xmpg (CVE-2026-15353): Out-of-bounds read on empty SOAP-ENC:arraySize; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit 382d24948058d1d586ea48c549a65eb41ac531c6 (Alexandre Daubois, 19.11.2026, PHP-8.2); and remicollet/php-src-security PHP-7.4-security-backports commit aacb70d3b3 (Ondřej Surý, 17.11.2026))
> - `074`: GHSA-68fq-fh7h-f8gr (CVE-2026-128090): Refuse keyless phar signature when .pubkey exists (php-src commit db90b7ba0db7f6568c61c4eb1c4c22968bfab575 (Alexandre Daubois, 19.11.2026, PHP-8.2), adapted to PHP 7.4 by Ondřej Surý in remicollet/php-src-security PHP-7.4-security-backports (f41d31eeb9))
> - `075`: GHSA-5j3f-64r7-f564 (CVE-2026-129538): PATH_INFO underflow in CGI init_request_info() (php-src commit 1e109bfbd2f80367882f9866dbc6aa8088f0551f (Jakub Zelenka, 19.11.2026, PHP-8.2))
> - `076`: GHSA-3mg3-cr28-46gc (CVE-2026-129292): FPM XSS within status endpoint via user and script; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit 37abd0a7f7b444ad8f9fb1b5c7993488b1cf5fb3 (Jakub Zelenka, 19.11.2026, PHP-8.2), adapted to PHP 7.4 by Ondřej Surý in remicollet/php-src-security PHP-7.4-security-backports (00922d4f01); and remicollet/php-src-security PHP-7.4-security-backports commit cbc13b6b6b (Ondřej Surý, 17.11.2026))
> - `077`: GHSA-qc49-hpvq-g2w6 (CVE-2026-129289): Drain unread request bodies; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit c7a30157f6593f6e97fa2ebcec2df9ba2c2c4bff (Jakub Zelenka, 19.11.2026, PHP-8.2); and remicollet/php-src-security PHP-7.4-security-backports commit fa73cac885 (Ondřej Surý, 17.11.2026))
> - `078`: GHSA-4646-p932-gw34 (CVE-2026-129506): Keep SOAP DTD alive during cleanup (php-src commit 13a0f8c8c1634d80de1a42016390b1bc3bd6e470 (Jakub Zelenka, 19.11.2026, PHP-8.2))
> - `079`: GHSA-gr4f-wgx5-jpfv (CVE-2026-129496): DATEG(tzcache) use-after-free; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit cb20015e045508ed6642ab7d72858270f9224d64 (Ilija Tovilo, 19.11.2026, PHP-8.2); and remicollet/php-src-security PHP-7.4-security-backports commit 3005adec15 (Ondřej Surý, 17.11.2026))
> - `080`: GHSA-fm2m-fjf5-v3cp (CVE-2026-126714): RCE via corrupted session file (php-src commit e2d3cee9ad4b0b739f4a8ebe6a69c938399b7da6 (Ilija Tovilo, 19.11.2026, PHP-8.2))
> - `081`: GHSA-658j-r8rw-q6mx (CVE-2026-115560): session.upload_progress.enabled is off by default (php-src commit 548bd27949b00bfe01ff38d692dae99cf904b281 (Arnaud Le Blanc, 19.11.2026, PHP-8.2), adapted to PHP 7.4 by Ondřej Surý in remicollet/php-src-security PHP-7.4-security-backports (9035a0672e))
> - `082`: GHSA-f6gg-rchx-xw8j (CVE-2026-128064): Mixed case HTTPS and FTPS (php-src commit 9c0b44ffd6631cea9906db32deca945bcbc93361 (Jakub Zelenka, 19.11.2026, PHP-8.2))
> - `083`: GHSA-mmf9-xm3v-hg2x (CVE-2026-127960): Quadratic folded header concatenation (php-src commit 7b2a39410308db2c5db21cfe51920a54d2682324 (Jakub Zelenka, 19.11.2026, PHP-8.2), adapted to PHP 7.4 by Ondřej Surý in remicollet/php-src-security PHP-7.4-security-backports (ed1de09f6b))
> - `084`: GHSA-jm4m-qfqx-967m, GH-24046 (CVE-2026-129291): FPM worker stdio pipe fd closed twice; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit 13c4db2987098737278ef78849bb791866021c3c (Ian P. Christian, 19.11.2026, PHP-8.2); and remicollet/php-src-security PHP-7.4-security-backports commits 91fa0816e3 (Ondřej Surý, 17.11.2026), c58ddc8d16 (Ondřej Surý, 17.11.2026))
> - `085`: the tests of the PHP security release of 19.11.2026 made to run on the old branch: SKIPIF instead of --EXTENSIONS--, the http ServerClientTestCase.inc (remicollet/php-src-security PHP-7.4-security-backports commit 138cbb49a8 (Ondřej Surý, 17.11.2026))
> - `086`: GH-25628, GH-25605: ext/soap: fix DTD node being matched as an element; its tests adapted to PHP 7.4 in the branch of Remi Collet (php-src commit 7d0baa8ae035620eee1b1f6187b3668cbfa3ac62 (Jakub Zelenka, 30.11.2026, PHP-8.2); and remicollet/php-src-security PHP-7.4-security-backports commit 02026e9fbd (Remi Collet, 04.12.2026))
> - `087`: the SOAP tests of 2026 with a SKIPIF section for the extension (remicollet/php-src-security PHP-7.4-security-backports commit c9410b00d4 (Remi Collet, 04.12.2026))
> - `088`: GH-25743: php.ini-development and php.ini-production: session.upload_progress.enabled is Off by default since the fix of GHSA-658j-r8rw-q6mx, and the comments of the templates say so (the session settings can not change at runtime while it is On) (php-src commit f3e0496e5afa6887cad28a65fc5ba66f2742dcbd (Kamil Tekiela, 26.11.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (421500e867))
> - `089`: GHSA-r6x9-5r99-36j7 (CVE-2025-1218): the tests of the fix: no race between the fake MySQL server and the client at the end of a test (tests only) (php-src commit 42f792f4f0f7e2b1e8f080e18074e9445378300b (Ilija Tovilo, 30.11.2026, PHP-8.2))
> - `090`: GH-25747: the tests of GHSA-r6x9-5r99-36j7 with the changes of their review: the scenarios of the fake MySQL server and the tests (tests only) (php-src commit 0f34db4b32a0b274a3f0f51f5d9b669ed8aec856 (Ilija Tovilo, 30.11.2026, PHP-8.2))
> - `091`: GHSA-626f-5vcj-8h2p (CVE-2024-8928): Request temp files left on disk when the request ends abnormally (php-src commit 6f0dc94024190d69b7281c4f0d6b1891c7547a61 (Alexandre Daubois, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (aae977ed00))
> - `092`: GHSA-8w5p-3fr7-83xp, GHSA-m3cg-vcm6-v2vc (CVE-2026-128988, CVE-2026-150185): escapeshellcmd(), escapeshellarg(), exec() and proc_open() with a legacy multibyte charset: a byte that ends a multibyte character can no longer slip past the escaping (command injection), and no multibyte state stays from one call to the next (a hang under ZTS) (php-src commit 7c60ed3bb20058b5e88c2d2401ef97d4da2de538 (Jakub Zelenka, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet and Jamal Tantaoui in remicollet/php-src-security PHP-7.4-security-backports (7792f46bc7, acc72f72a4))
> - `093`: GHSA-jh9v-8282-q3w8 (CVE-2026-151112): Truncate Firebird BLOBs to the bytes actually read; left out: ghsa-jh9v-8282-q3w8-001.data, ghsa-jh9v-8282-q3w8-002.data, binary, which a patch cannot carry, and the test that needs it (ghsa-jh9v-8282-q3w8-001.phpt, ghsa-jh9v-8282-q3w8-002.phpt) (php-src commit 46042d444e760438a5c2f5a1051ea1ef47d30ae5 (Alexandre Daubois, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet and Ondřej Surý in remicollet/php-src-security PHP-7.4-security-backports (b5e0f0ef82, d9c4d374ac))
> - `094`: GHSA-q8fm-p8fx-h6r6 (CVE-2026-150387): FPM XSS in status.html via innerHTML (php-src commit 14891217566016b4a52ab15eda602ee18c013610 (Jakub Zelenka, 17.12.2026, PHP-8.2))
> - `095`: GHSA-m3cq-rxj5-32q9 (CVE-2026-151055): Reject self-referential schema attribute ref fix-up (php-src commit 12f967b634d4d17afe2d2d95f2d7e6a12f49a4d0 (Alexandre Daubois, 17.12.2026, PHP-8.2))
> - `096`: GH-23600: SOAP: a schema group or attributeGroup that refers to itself is rejected in the fix-up (an unbounded recursion) (php-src commit e7087be1c367c2d5cffa9477557cd63e1e893fc1 (Ilia Alshanetsky, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (a0f26d72e9))
> - `097`: GHSA-2j6r-mvv5-p6pf (CVE-2026-151056): Unbounded recursion in ext/soap schema group and attributeGroup fix-up (php-src commit 76dfbba2f65cad98ee6d71c788d64f49d1a53d32 (Alexandre Daubois, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (43bf6bdf84))
> - `098`: the test framework of apache2handler (the tests run a real Apache with the module), which the tests of GHSA-6mvj-rw88-vq2q and GHSA-q3c8-9r63-7m6r use (tests only) (php-src commit a6c12ee56389099ba1439d81564f8cee8b51e2c8 (Jakub Zelenka, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (fe134c983d); and remicollet/php-src-security PHP-7.4-security-backports commit cdb9eda202 (Ondřej Surý, 15.12.2026))
> - `099`: GHSA-6mvj-rw88-vq2q (CVE-2026-151113): Defer Apache ErrorDocument reentry (php-src commit 4d95c49ba648dcf4277ec772173cddad7e66d9f1 (Jakub Zelenka, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (50a0592d9f))
> - `100`: GHSA-q3c8-9r63-7m6r (CVE-2026-150630): Stop Apache request after include bailout (php-src commit cebb1f92c0fd9cff782dc09bbed7a29b3b62fe48 (Jakub Zelenka, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (fceb60cf45))
> - `101`: GHSA-8mvj-9vcm-2r68 (CVE-2026-150728): Validate the session ID before building a files handler path (php-src commit 8d80d694ebabd677e3fe66cf14626931e5901751 (Alexandre Daubois, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (baea8de750))
> - `102`: GHSA-2pc2-jj6q-5rph (CVE-2026-151070): SQL injection with gb18030 in mysqlnd escaping (php-src commit af41f331a239ea5db1c2a2c0de2a37c876e81103 (武田 憲太郎, 17.12.2026, PHP-8.2))
> - `103`: GHSA-588p-2r25-9crr (CVE-2026-151083): Heap over-reads in mysqlnd packet parsers (php-src commit b2563a1de2c0fccaefa057180ab0646017af4215 (Kamil Tekiela, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (3162a166d6))
> - `104`: GHSA-846w-7xwm-8x7c (CVE-2026-150690), GH-24319: OPcache, an entry of the shared hash is published and made indirect atomically, so that a worker no longer sees one half written (a type confusion that crashes workers) (php-src commit d3068baa9a0aadd0f58c5b467bb3df33e3a54b66 (Levi Morrison, 17.12.2026, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (d1993a1ccc))
> - `105`: GH-14499: rfc1867: SG(rfc1867_uploaded_files) is NULL after it is freed, so that the cleanup of GHSA-626f-5vcj-8h2p does not free it twice (php-src commit c47d357db57d312b12b5a1645b61bab848163b82 (Kévin Dunglas, 10.06.2024, PHP-8.2), adapted to PHP 7.4 by Remi Collet in remicollet/php-src-security PHP-7.4-security-backports (fdd93f2a1e))
>
> **Further security fixes** (the same commit), from php-src, the distributions and azsupport, each with its origin:
>
> - mysqlnd, the greeting of the server: the 0x0 after the 12 bytes of the second part of the scramble has to be in the packet too. The fix of php-src for GHSA-588p-2r25-9crr (CVE-2026-151083) checks the 12 bytes, which ends the over-read; a greeting that ends right after them, without the 0x0, it takes for one of a 4.1 to 5.1 server and goes on. MySQL and MariaDB always end the scramble with 0x0, so here such a greeting fails as too short, as the bound of php-src pull request 26018 has it. Two tests for the fake MySQL server, their scenarios in ext/mysqli/tests/fake_server.inc: a greeting that ends inside the 12 bytes and one without the 0x0 after them (azsupport: over the fix of php-src b7fee457cb1d1faa5eaf301f0ba3120ac010ebdb (Kamil Tekiela, 06.11.2026, PHP-8.2, in PHP 8.2.37, 8.3.38, 8.4.29, 8.5.14 and 8.6.1 of 17.12.2026; here: the patch backport-103-ghsa-588p-2r25-9crr-mysqlnd.patch of the series of this branch, Remi Collet's backport of it to 7.4 (3162a166d647)), which checks the 12 bytes: our bound counts the 0x0 after them too (our check of PHP 5.6, backport-mysqlnd-overread.patch, 22.10.2026 to 04.12.2026, with its test and scenario; the bound of php-src pull request 26018, Ian Mattas, 02.12.2026, open, not merged); made again over it on 19.12.2026 and checked with patch -F0 on PHP 7.4.33 with the series of this branch up to backport-105)
> - OpenSSL 3 (that of the base system of FreeBSD 15) takes a TLS peer that closes the connection without close_notify for an attack on the end of the data: "SSL: ... unexpected eof while reading", a warning and a failed read in https://, ssl://, tls:// streams and SoapClient, where OpenSSL 1.1.1 gave the end of the data (bug #79589, GH-8369; many servers close so); SSL_OP_IGNORE_UNEXPECTED_EOF keeps the behaviour of OpenSSL 1.1.1, as PHP 8.1 and later do (php-src commit 74f75db0c3665677ec006cd379fd561feacffdc6 (Jakub Zelenka, 15.05.2022, PHP 8.1.7), as Ondřej Surý carries it for 7.4 (php7.4 7.4.33-31, debian/patches/0051-Fix-bug-79589-ssl3_read_n-unexpected-eof-while-readi.patch), with its test (the SKIPIF of 7.4; an online test, skipped with SKIP_ONLINE_TESTS))
> - ext/xml with libxml2 2.13 and later (that of azsupport is 2.15): _get_entity() of compat.c waited for parser states that libxml2 2.13 no longer sets, so the entities in attribute and entity values went to the default handler as text, data that is not in the document (<a hint="x&apos;y"> gave an extra ' to the character data handler; GH-14834, PEAR could not read its package.xml): only in the content of elements now (php-src commit 67259e451d5d58b4842776c5696a66d74e157609 (Niels Dossche, 05.07.2024, PHP 8.2.22), as pkgsrc carries it for lang/php74 and lang/php81 (patches/patch-ext_xml_compat.c) and MacPorts for php74, with its test (the SKIPIF of 7.4))
> - php_zip_pcre() (addPattern()) freed only the current name when a path was too long and returned, leaking the rest of the list (PHP 8.4.23, not in this branch); 0 for false (7.4 has no stdbool); its tests taken (php-src commit c4d4ceab2dc60f14322016bdc20a8fb9bd5d5a17 (ndossche, 06.06.2026, PHP 8.4.23))
> - getFromName() and getFromIndex() did not close the entry when zip_fread() failed or read nothing (PHP 8.4.23, not in this branch); its tests taken (php-src commit 17f67529fd797da80176fbf5a591e89bf974434b (ndossche, 06.06.2026, PHP 8.4.23))
> - GH-21705: getFromIndex() with ZipArchive::FL_UNCHANGED stated the current entry instead of the original, so it read the wrong length of a changed entry (PHP 8.4.24, not in this branch); brought onto php_zip_get_from() of 7.4 by hand; its tests taken (php-src commit bc3a7c7b175eccba23d215054ad871c0a8208c26 (Weilin Du, 03.07.2026, PHP 8.4.24))
> - GH-22649: setting the inherited comment of an entry again after the entry was overwritten used a comment libzip had freed (a use-after-free in PHP_ZIP_SET_FILE_COMMENT) (PHP 8.4.24, not in this branch); zend_bool and 1 (7.4 has no stdbool); its test with locateName() for the lastId of PHP 8; its tests taken (php-src commit ebed41a03b8b1f9135874d9aac1320d17eb37e95 (Weilin Du, 10.07.2026, PHP 8.4.24))
> - GH-23240: extractTo() took a failed read (the CRC error of a corrupted entry) for success and wrote the corrupt data, and getFromName() and getFromIndex() never read up to the CRC check and returned such data silently; read errors fail with a warning now (PHP 8.4.26, not in this branch); the n of php_zip_get_from() is an int here: zip_int64_t now; its tests taken (php-src commit 2a2b337392a1e8d522026b3441360692db373192 (David Carlier, 13.08.2026, PHP 8.4.26))
> - getNameIndex() cast the index to int, so an index past 2^32 wrapped and named another entry (PHP 8.4.26, not in this branch); its tests taken (php-src commit 473a7e04515f19612ade59e489671e5d49a0fab4 (David Carlier, 29.08.2026, PHP 8.4.26))
> - GH-23511: fstat() of a zip:// stream succeeded with an empty stat when the archive could not be opened (PHP 8.4.26, not in this branch); its tests taken (php-src commit 614afe7b09fd37c57f71a02fecfac33191ea141a (David Carlier, 29.08.2026, PHP 8.4.26))
> - extractTo() with an array of names that is not a list skipped the names whose key was not an index below the count (PHP 8.4.27, not in this branch); the switch of extractTo() of 7.4, php_zip_extract_file() has no index argument; its tests taken (php-src commit 214ed7eb93c181cc6f53dc3a4de2d72a38776b5a (David Carlier, 10.09.2026, PHP 8.4.27))
> - GH-21698: addGlob() did not free the glob() result when no file matched or open_basedir refused the match (PHP 8.4.21, not in this branch); with the array_init() of the no-match return here; its test expects NULL, which addGlob() returns here when open_basedir refuses the match; its tests taken (php-src commit 391ec277d5497dc0a801fd193905d021f1fb34a0 (David Carlier, 10.04.2026, PHP 8.4.21))
> - GHSA-3mg3-cr28-46gc (CVE-2026-129292, the PHP security release of 19.11.2026): FPM XSS within status endpoint via user and script; the fix of this branch (00922d4f01) escapes the request method, the URI, the query string, the user and the script for the HTML and XML pages only; for 7.4 these five fields escaped for the JSON page too, by an escaper of its own that writes them as php_json_encode_string() of 8.x does with PHP_JSON_INVALID_UTF8_IGNORE (the json of 7.4 can be a module of its own, which FPM cannot call; 20.11.2026); its tests not taken (php-src commit 1ecb92f2cdeb235bb10d6c220c9be4a13f527243 (Jakub Zelenka, 26.10.2026, PHP 8.2.36): its escaping of the JSON page)
> - GHSA-658j-r8rw-q6mx (CVE-2026-115560, the PHP security release of 19.11.2026): the session settings not to be changed at run time while session.upload_progress.enabled is on (an Error, as PHP 8.2 and later), the part of the fix Remi Collet's backport leaves out ("Default change only"; his commit of the default off and the reset in GINIT is upstream of this branch) (php-src commit 3f70f66611583bca4ec18385f7f407e2808fa61f (Arnaud Le Blanc, 09.11.2026, PHP 8.2.36): its SESSION_CHECK_UPLOAD_PROGRESS_STATE and the INI handlers it guards; on the decision of aZ, 19.11.2026)

The original PHP README follows.
<!-- freebsd-notes:end -->

<div align="center">
    <a href="https://php.net">
        <img
            alt="PHP"
            src="https://www.php.net/images/logos/new-php-logo.svg"
            width="150">
    </a>
</div>

# The PHP Interpreter

PHP is a popular general-purpose scripting language that is especially suited to
web development. Fast, flexible and pragmatic, PHP powers everything from your
blog to the most popular websites in the world. PHP is distributed under the PHP
License v3.01.

[![Build status](https://travis-ci.org/php/php-src.svg?branch=master)](https://travis-ci.org/php/php-src)
[![Build status](https://ci.appveyor.com/api/projects/status/meyur6fviaxgdwdy?svg=true)](https://ci.appveyor.com/project/php/php-src)
[![Build Status](https://dev.azure.com/phpazuredevops/php/_apis/build/status/php.php-src?branchName=PHP-7.4)](https://dev.azure.com/phpazuredevops/php/_build/latest?definitionId=1&branchName=PHP-7.4)

## Documentation

The PHP manual is available at [php.net/docs](https://php.net/docs).

## Installation

### Prebuilt packages and binaries

Prebuilt packages and binaries can be used to get up and running fast with PHP.

For Windows, the PHP binaries can be obtained from
[windows.php.net](https://windows.php.net). After extracting the archive the
`*.exe` files are ready to use.

For other systems, see the [installation chapter](https://php.net/install).

### Building PHP source code

*For Windows, see [Build your own PHP on Windows](https://wiki.php.net/internals/windows/stepbystepbuild_sdk_2).*

PHP uses autotools on Unix systems to configure the build:

    ./buildconf
    ./configure [options]

*See `./configure -h` for configuration options.*

    make [options]

*See `make -h` for make options.*

The `-j` option shall set the maximum number of jobs `make` can use for the
build:

    make -j4

Shall run `make` with a maximum of 4 concurrent jobs: Generally the maximum
number of jobs should not exceed the number of cores available.

## Testing PHP source code

PHP ships with an extensive test suite, the command `make test` is used after
successful compilation of the sources to run this test suite.

It is possible to run tests using multiple cores by setting `-jN` in
`TEST_PHP_ARGS`:

    make TEST_PHP_ARGS=-j4 test

Shall run `make test` with a maximum of 4 concurrent jobs: Generally the maximum
number of jobs should not exceed the number of cores available.

The [qa.php.net](https://qa.php.net) site provides more detailed info about
testing and quality assurance.

## Installing PHP built from source

After a successful build (and test), PHP may be installed with:

    make install

Depending on your permissions and prefix, `make install` may need super user
permissions.

## PHP extensions

Extensions provide additional functionality on top of PHP. PHP consists of many
essential bundled extensions. Additional extensions can be found in the PHP
Extension Community Library - [PECL](https://pecl.php.net).

## Contributing

The PHP source code is located in the Git repository at
[git.php.net](https://git.php.net). Contributions are most welcome by forking
the [GitHub mirror repository](https://github.com/php/php-src) and sending a
pull request.

Discussions are done on GitHub, but depending on the topic can also be relayed
to the official PHP developer mailing list internals@lists.php.net.

New features require an RFC and must be accepted by the developers. See
[Request for comments - RFC](https://wiki.php.net/rfc) and
[Voting on PHP features](https://wiki.php.net/rfc/voting) for more information
on the process.

Bug fixes **do not** require an RFC but require a bug tracker ticket. Open a
ticket at [bugs.php.net](https://bugs.php.net) and reference the bug id using
`#NNNNNN`.

    Fix #55371: get_magic_quotes_gpc() throws deprecation warning

    After removing magic quotes, the get_magic_quotes_gpc function caused a
    deprecated warning. get_magic_quotes_gpc can be used to detect the
    magic_quotes behavior and therefore should not raise a warning at any time.
    The patch removes this warning.

Pull requests are not merged directly on GitHub. All PRs will be pulled and
pushed through [git.php.net](https://git.php.net). See
[Git workflow](https://wiki.php.net/vcs/gitworkflow) for more details.

### Guidelines for contributors

See further documents in the repository for more information on how to
contribute:

- [Contributing to PHP](/CONTRIBUTING.md)
- [PHP coding standards](/CODING_STANDARDS.md)
- [Mailinglist rules](/docs/mailinglist-rules.md)
- [PHP release process](/docs/release-process.md)

## Credits

For the list of people who've put work into PHP, please see the
[PHP credits page](https://php.net/credits.php).
