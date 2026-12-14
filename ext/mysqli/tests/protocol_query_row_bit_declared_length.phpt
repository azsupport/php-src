--TEST--
MySQL protocol - text row with a BIT value longer than the declared length of the field (its text is written after the row in PHP 5)
--SKIPIF--
<?php require_once('skipif.inc'); ?>
--FILE--
<?php
require_once 'fake_server.inc';

$servername = "127.0.0.1";
$username = "root";
$password = "";

$process = run_fake_server_in_background('query_response_row_bit_over_declared');
$process->wait();

$conn = new mysqli($servername, $username, $password, "", 33305);

echo "[*] Query the fake server...\n";
$sql = "SELECT strval, bitval FROM data";

$result = $conn->query($sql);

if ($result->num_rows > 0) {
    while ($row = $result->fetch_assoc()) {
        var_dump($row['bitval']);
    }
}
$conn->close();

$process->terminate(true);

print "done!";
?>
--EXPECTF--
[*] Server started
[*] Connection established
[*] Sending - Server Greeting: 580000000a352e352e352d31302e352e31382d4d6172696144420003000000473e3f6047257c6700fef7080200ff81150000000000000f0000006c6b55463f49335f686c6431006d7973716c5f6e61746976655f70617373776f7264
[*] Received: %x
[*] Sending - Server OK: 0700000200000002000000
[*] Query the fake server...
[*] Received: %x
[*] Sending - Malicious Query Response for data bitval field [BIT longer than declared]: 01000001023200000203646566087068705f74657374046461746104646174610673747276616c0673747276616c0ce000c8000000fd01100000003200000303646566087068705f74657374046461746104646174610662697476616c0662697476616c0c3f000100000010211000000005000004fe000022000e0000050474657374087fffffffffffffff05000006fe00002200

Warning: mysqli_result::fetch_assoc(): Malformed server packet. BIT field value longer than the declared field length in %s on line %d

Warning: mysqli_result::%s(): Error while reading a row in %s on line %d
[*] Received: %x
[*] Server finished
done!%A
