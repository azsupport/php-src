--TEST--
GHSA-8w5p-3fr7-83xp (digit after UTF-8 cannot start a GB18030 character that takes shell syntax)
--SKIPIF--
<?php
if (substr(PHP_OS, 0, 3) == 'WIN') die('skip not for Windows');
if (!setlocale(LC_CTYPE, 'C.UTF-8', 'C.utf8')) die('skip C.UTF-8 locale not available');
if (!setlocale(LC_CTYPE, 'zh_CN.GB18030', 'zh_CN.gb18030')) die('skip zh_CN.GB18030 locale not available');
require __DIR__ . '/ghsa-wxf2-5vpc-9r32.inc';
if (!ghsa_wxf2_bash()) die('skip bash not available');
?>
--FILE--
<?php
require __DIR__ . '/ghsa-wxf2-5vpc-9r32.inc';

$locale = setlocale(LC_CTYPE, 'zh_CN.GB18030', 'zh_CN.gb18030');
setlocale(LC_CTYPE, 'C.UTF-8', 'C.utf8');

/* The backslash would be the third byte of a four byte character (U+4E01) */
$escaped = escapeshellcmd("a\xe4\xb8\x810&printf INJECTED");
echo $escaped, "\n", ghsa_wxf2_bash_run("printf '[%s]' " . $escaped, $locale), "\n";

/* The closing quote would be the third byte of a four byte character (U+672C) */
$escaped = escapeshellarg("a\xe6\x9c\xac1") . ' ' . escapeshellarg(';printf INJECTED;');
echo $escaped, "\n", ghsa_wxf2_bash_run("printf '[%s]' " . $escaped, $locale), "\n";

/* The space would be the third byte of a four byte character (U+529F) */
$escaped = escapeshellcmd("\xe5\x8a\x9f9 *");
echo $escaped, "\n", ghsa_wxf2_bash_run("printf '[%s]' " . $escaped, $locale), "\n";

/* The opening quote would be the third byte of a four byte character (U+672C) */
$escaped = escapeshellcmd("\xe6\x9c\xac0'x' y");
echo $escaped, "\n", ghsa_wxf2_bash_run("printf '[%s]' " . $escaped, $locale), "\n";
?>
--EXPECT--
a丁''0\&printf INJECTED
[a丁0&printf][INJECTED]
'a本''1' ';printf INJECTED;'
[a本1][;printf INJECTED;]
功''9 \*
[功9][*]
本''0'x' y
[本0x][y]
