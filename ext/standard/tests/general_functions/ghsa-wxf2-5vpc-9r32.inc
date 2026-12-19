<?php
/* Inputs that hide shell syntax in valid GBK characters */
function ghsa_wxf2_inputs()
{
    return array(
        "a\x81|printf INJECTED",
        "a\x81`printf INJECTED`",
        "a\x95\x5c;printf INJECTED",
        "a\x95\x5c\xb5\x7c",
        /* The same inside quoted strings */
        "'a\x81|printf INJECTED'",
        "\"a\x81`printf INJECTED`\x95\x5c\"",
    );
}

/* Print the escaped command and each argument the shell passed to printf */
function ghsa_wxf2_run($exec)
{
    foreach (ghsa_wxf2_inputs() as $input) {
        $escaped = escapeshellcmd($input);
        echo bin2hex($input), " -> ", bin2hex($escaped), "\n";
        $out = (string) call_user_func($exec, "printf '[%s]' " . $escaped);
        echo "  args: ", preg_replace_callback('/\[([^]]*)\]/', function ($m) { return '[' . bin2hex($m[1]) . ']'; }, $out), "\n";
    }
}

/* bash, which decodes the command in the locale of LC_ALL; PHP 5.6 has no proc_open() of an argument array, so
 * the command goes to bash through the environment */
function ghsa_wxf2_bash()
{
    foreach (array('/bin/bash', '/usr/local/bin/bash') as $bash) {
        if (is_executable($bash)) {
            return $bash;
        }
    }
    return null;
}

function ghsa_wxf2_bash_run($cmd, $locale, &$status = null)
{
    $proc = proc_open('exec "$GHSA_BASH" -c "$GHSA_CMD"', array(1 => array('pipe', 'w')), $pipes, null,
        array('LC_ALL' => $locale, 'GHSA_BASH' => ghsa_wxf2_bash(), 'GHSA_CMD' => $cmd));
    $out = stream_get_contents($pipes[1]);
    fclose($pipes[1]);
    $status = proc_close($proc);
    return $out;
}
