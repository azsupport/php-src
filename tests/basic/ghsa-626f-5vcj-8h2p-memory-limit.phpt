--TEST--
GHSA-626f-5vcj-8h2p: the uploaded files and the spill file of the request body are removed when the memory limit ends the process
--SKIPIF--
<?php
if (substr(PHP_OS, 0, 3) == 'WIN') {
    die('skip not for Windows');
}
if (!function_exists('proc_open')) {
    die('skip proc_open() is not available');
}
$cgi = getenv('TEST_PHP_CGI_EXECUTABLE');
if (!$cgi || !is_executable($cgi)) {
    die('skip php-cgi is not available');
}
?>
--FILE--
<?php
$cgi = getenv('TEST_PHP_CGI_EXECUTABLE');
$dir = __DIR__ . '/ghsa-626f-5vcj-8h2p-memory-limit';
@mkdir($dir);
$script = $dir . '/oom.php';
file_put_contents($script, '<?php $a = array(); while (true) { $a[] = str_repeat("x", 1048576); }');

function run_cgi($cgi, $dir, $script, $type, $body)
{
    /* the request of the CGI in the environment php-cgi inherits */
    $env = array(
        'REDIRECT_STATUS' => '1',
        'GATEWAY_INTERFACE' => 'CGI/1.1',
        'REQUEST_METHOD' => 'POST',
        'SCRIPT_FILENAME' => $script,
        'PATH_TRANSLATED' => $script,
        'CONTENT_TYPE' => $type,
        'CONTENT_LENGTH' => (string) strlen($body),
    );
    foreach ($env as $k => $v) {
        putenv("$k=$v");
    }
    $cmd = escapeshellarg($cgi) . ' -n -d memory_limit=16M -d upload_tmp_dir=' . escapeshellarg($dir)
        . ' -d sys_temp_dir=' . escapeshellarg($dir) . ' -d display_errors=0 -d log_errors=0';
    $p = proc_open($cmd, array(0 => array('pipe', 'r'), 1 => array('pipe', 'w'), 2 => array('pipe', 'w')), $pipes, $dir);
    fwrite($pipes[0], $body);
    fclose($pipes[0]);
    stream_get_contents($pipes[1]);
    $err = stream_get_contents($pipes[2]);
    fclose($pipes[1]);
    fclose($pipes[2]);
    $rc = proc_close($p);
    echo "exit status: $rc, ", strpos($err, 'Allowed memory size') !== false ? "memory limit" : "no memory limit: $err", "\n";
    $left = array_values(array_diff(scandir($dir), array('.', '..', 'oom.php')));
    echo "left in the directory: ", count($left) ? implode(' ', $left) : 'nothing', "\n";
}

$boundary = 'ghsa626f';
$body = "--$boundary\r\n"
    . "Content-Disposition: form-data; name=\"f\"; filename=\"a.txt\"\r\n"
    . "Content-Type: text/plain\r\n\r\n"
    . str_repeat('a', 4096) . "\r\n"
    . "--$boundary--\r\n";
echo "an uploaded file:\n";
run_cgi($cgi, $dir, $script, "multipart/form-data; boundary=$boundary", $body);

echo "a request body that spills to a file:\n";
run_cgi($cgi, $dir, $script, 'application/octet-stream', str_repeat('b', 65536));
?>
--CLEAN--
<?php
$dir = __DIR__ . '/ghsa-626f-5vcj-8h2p-memory-limit';
foreach ((array) @scandir($dir) as $f) {
    if ($f !== '.' && $f !== '..') {
        @unlink("$dir/$f");
    }
}
@rmdir($dir);
?>
--EXPECT--
an uploaded file:
exit status: 1, memory limit
left in the directory: nothing
a request body that spills to a file:
exit status: 1, memory limit
left in the directory: nothing
