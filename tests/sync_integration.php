<?php
declare(strict_types=1);
/**
 * Sync codes must be long and server-issued, and both sync routes must be
 * rate limited per IP without touching the admin login limit.
 * Runs against an isolated temporary install served by the PHP built-in server.
 */
$checks = 0;
function check(bool $condition, string $label): void {
    global $checks;
    $checks++;
    if (!$condition) throw new RuntimeException('FAIL: ' . $label);
    echo "PASS: $label\n";
}

$source = dirname(__DIR__);
$root = sys_get_temp_dir() . '/filmcase-sync-' . bin2hex(random_bytes(6));
foreach (['app', 'public'] as $folder) {
    $target = $root . '/' . $folder;
    mkdir($target, 0777, true);
    $srcDir = rtrim($source . '/' . $folder, '/\\');
    $iterator = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($srcDir, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::SELF_FIRST);
    foreach ($iterator as $item) {
        $subPath = ltrim(substr($item->getPathname(), strlen($srcDir)), '/\\');
        $destination = $target . '/' . $subPath;
        if ($item->isDir()) {
            if (!is_dir($destination)) mkdir($destination, 0777, true);
        } else {
            $dir = dirname($destination);
            if (!is_dir($dir)) mkdir($dir, 0777, true);
            copy($item->getPathname(), $destination);
        }
    }
}
mkdir($root . '/storage', 0777, true);
$database = $root . '/storage/sync-test.sqlite';
file_put_contents($root . '/config.local.php', "<?php return ['dsn' => " . var_export('sqlite:' . $database, true) . ", 'app_url' => 'http://127.0.0.1'];\n");

require $root . '/app/bootstrap.php';
(new Filmcase\Database())->migrate();

$probe = stream_socket_server('tcp://127.0.0.1:0');
$port = (int)substr(strrchr(stream_socket_get_name($probe, false), ':'), 1);
fclose($probe);
$serverLog = $root . '/server.log';
$server = proc_open(
    [PHP_BINARY, '-d', 'session.save_path=' . $root . '/storage', '-S', '127.0.0.1:' . $port, '-t', 'public'],
    [1 => ['file', $serverLog, 'a'], 2 => ['file', $serverLog, 'a']],
    $pipes,
    $root
);

function http(string $url, string $method = 'GET', ?array $body = null, array $headers = []): array {
    $context = stream_context_create(['http' => [
        'method' => $method,
        'header' => implode("\r\n", $headers),
        'content' => $body === null ? '' : json_encode($body),
        'ignore_errors' => true,
        'timeout' => 10,
    ]]);
    $raw = @file_get_contents($url, false, $context);
    $status = 0;
    $setCookie = '';
    foreach ($http_response_header ?? [] as $line) {
        if (preg_match('#^HTTP/\S+ (\d+)#', $line, $match)) $status = (int)$match[1];
        if (stripos($line, 'Set-Cookie:') === 0) $setCookie = trim(substr($line, 11));
    }
    return [$status, json_decode((string)$raw, true), $setCookie];
}

try {
    $base = 'http://127.0.0.1:' . $port . '/api.php?route=';
    $status = 0;
    for ($attempt = 0; $attempt < 60; $attempt++) {
        try {
            [$status] = http($base . 'session');
            if ($status === 200) break;
        } catch (Throwable) {}
        usleep(50000);
    }
    if ($status !== 200 && is_file($serverLog)) {
        echo "Server log on failure:\n" . file_get_contents($serverLog) . "\n";
    }
    check($status === 200, 'temporary server answers the session route');

    $cookie = '';
    $csrf = '';
    [$status, $session, $setCookie] = http($base . 'session');
    check($status === 200 && $session['admin'] === false, 'anonymous session starts signed out');
    preg_match('/PHPSESSID=[^;]+/', $setCookie, $match);
    $cookie = $match[0] ?? '';
    $csrf = (string)$session['csrf'];
    $common = ['Content-Type: application/json', 'Cookie: ' . $cookie, 'X-CSRF-Token: ' . $csrf];
    $post = static fn(string $route, array $body): array => http($base . $route, 'POST', $body, $common);

    check(http($base . 'sync-save', 'POST', ['data' => ['saved' => [1]]], ['Content-Type: application/json']) [0] === 403, 'sync-save still requires the session CSRF token');

    [$status, $first] = $post('sync-save', ['data' => ['saved' => [1, 2], 'history' => []]]);
    check($status === 200 && preg_match('/^[A-HJ-NP-Z2-9]{12}$/', (string)($first['code'] ?? '')) === 1, 'sync-save issues a 12 character unambiguous code');
    $code = (string)$first['code'];
    check(preg_match('/[IO01]/', $code) === 0, 'issued code never contains ambiguous characters I O 0 1');

    [$status, $second] = $post('sync-save', ['code' => 'ABCDEFGHJKLM', 'data' => ['saved' => [3]]]);
    check($status === 200 && ($second['code'] ?? '') !== 'ABCDEFGHJKLM', 'a client supplied code cannot be chosen or overwritten');

    [$status, $loaded] = http($base . 'sync-load&code=' . $code, 'GET', null, ['Cookie: ' . $cookie]);
    check($status === 200 && $loaded['data'] === ['saved' => [1, 2], 'history' => []], 'sync-load round-trips the saved payload');
    [$status] = http($base . 'sync-load&code=' . strtolower($code), 'GET', null, ['Cookie: ' . $cookie]);
    check($status === 200, 'sync codes are case insensitive');
    [$status] = http($base . 'sync-load&code=ABC123', 'GET', null, ['Cookie: ' . $cookie]);
    check($status === 422, 'a short legacy code is rejected before any lookup');

    for ($i = 0; $i < 17; $i++) {
        [$status] = http($base . 'sync-load&code=' . $second['code'], 'GET', null, ['Cookie: ' . $cookie]);
    }
    check($status === 200, 'twenty sync-load requests inside the window are allowed');
    [$status, $limited] = http($base . 'sync-load&code=' . $second['code'], 'GET', null, ['Cookie: ' . $cookie]);
    check($status === 429 && isset($limited['error']), 'the twenty-first sync-load in ten minutes is throttled');

    [$status] = http($base . 'login', 'POST', ['email' => 'admin@example.test', 'password' => 'wrong'], $common);
    check($status === 401, 'sync throttling never consumes the admin login limit');

    for ($i = 0; $i < 8; $i++) [$status] = $post('sync-save', ['data' => ['i' => $i]]);
    check($status === 200, 'ten sync codes per hour are allowed');
    [$status, $denied] = $post('sync-save', ['data' => ['i' => 99]]);
    check($status === 429 && isset($denied['error']), 'the eleventh sync code in an hour is throttled');

    [$status] = http($base . 'login', 'POST', ['email' => 'admin@example.test', 'password' => 'wrong'], $common);
    check($status === 401, 'a failed login still answers normally while sync is throttled');
    [$status] = $post('sync-save', ['data' => ['i' => 100]]);
    check($status === 429, 'login traffic cannot reset the sync save quota');

    [$status] = $post('rate-title', ['title_id' => 1, 'rating' => 5]);
    check($status === 404, 'the removed rate-title route no longer exists');
    [$status] = $post('track-event', ['title_id' => 1, 'type' => 'play']);
    check($status === 404, 'the removed track-event route no longer exists');

    $rows = (int)(new Filmcase\Database())->run("SELECT COUNT(*) FROM cache WHERE cache_key LIKE 'sync:%'")->fetchColumn();
    check($rows === 10, 'only accepted sync saves are stored');

    echo "\n$checks sync checks passed.\n";
} finally {
    proc_terminate($server);
    proc_close($server);
    foreach (glob($root . '/storage/*') ?: [] as $file) @unlink($file);
    @unlink($root . '/config.local.php');
    foreach (['app', 'public'] as $folder) {
        $iterator = new RecursiveIteratorIterator(new RecursiveDirectoryIterator($root . '/' . $folder, FilesystemIterator::SKIP_DOTS), RecursiveIteratorIterator::CHILD_FIRST);
        foreach ($iterator as $item) $item->isDir() ? @rmdir($item->getPathname()) : @unlink($item->getPathname());
        @rmdir($root . '/' . $folder);
    }
    @rmdir($root . '/storage');
    @rmdir($root);
}
