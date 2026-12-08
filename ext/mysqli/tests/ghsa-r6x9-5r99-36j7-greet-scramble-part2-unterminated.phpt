--TEST--
GHSA-r6x9-5r99-36j7 (Various packet overreads in mysqlnd_writeprotocol.c - greet packet without the 0x0 after the second part of the scramble)
--EXTENSIONS--
mysqli
--FILE--
<?php
require_once 'fake_server.inc';

$servername = "127.0.0.1";
$username = "root";
$password = "";

$process = run_fake_server_in_background('greet_scramble_part2_unterminated');
$process->wait();

try {
    $conn = new mysqli( $servername, $username, $password, "", 33305 );
} catch (Exception $e) {
    echo $e->getMessage() . PHP_EOL;
}

$process->terminate();

print "done!";
?>
--EXPECTF--
[*] Server started
[*] Connection established
[*] Sending - Malicious Server Greeting [second scramble part unterminated]: 420000000a352e352e352d31302e352e31382d4d6172696144420003000000473e3f6047257c6700fef7080200ff81150000000000000f0000006c6b55463f49335f686c6431

Warning: mysqli::__construct(): Premature end of data (mysqlnd_wireprotocol.c:%d) in %s on line %d

Warning: mysqli::__construct(): GREET packet shorter than expected in %s on line %d

Warning: mysqli::__construct(): Error while reading greeting packet. PID=%d in %s on line %d

Warning: mysqli::__construct(): [2002]  (trying to connect via (null)) in %s

Warning: mysqli::__construct(): (HY000/2002):  in %s
done!
