<?php
declare(strict_types=1);

require dirname(__DIR__) . '/app/bootstrap.php';
use Filmcase\{Database, Omdb, CinemaFeed, Http};

$db = new Database(['dsn' => 'sqlite::memory:']);
$db->migrate();
$cinemaFeed = new CinemaFeed($db, new Omdb($db, new Http()));

// 1. Test boxOffice structure
$bo = $cinemaFeed->boxOffice();
if (!isset($bo['ok']) || !isset($bo['items']) || !is_array($bo['items'])) {
    throw new RuntimeException("FAIL: boxOffice must return ok and items array");
}
echo "PASS: CinemaFeed::boxOffice returned " . count($bo['items']) . " items\n";

// 2. Test calendar structure
$cal = $cinemaFeed->calendar();
if (!isset($cal['ok']) || !isset($cal['groups']) || !is_array($cal['groups'])) {
    throw new RuntimeException("FAIL: calendar must return ok and groups array");
}
echo "PASS: CinemaFeed::calendar returned " . count($cal['groups']) . " date groups\n";

// 3. Test news structure
$news = $cinemaFeed->news();
if (!isset($news['ok']) || !isset($news['items']) || !is_array($news['items'])) {
    throw new RuntimeException("FAIL: news must return ok and items array");
}
echo "PASS: CinemaFeed::news returned " . count($news['items']) . " news items\n";

// 4. Test caching
$cachedBo = $db->run('SELECT payload FROM cache WHERE cache_key=?', ['cinema:boxoffice'])->fetch();
if (!$cachedBo) {
    throw new RuntimeException("FAIL: boxOffice payload was not cached");
}
echo "PASS: CinemaFeed caches boxOffice payload in database\n";

$cachedCal = $db->run('SELECT payload FROM cache WHERE cache_key=?', ['cinema:calendar'])->fetch();
if (!$cachedCal) {
    throw new RuntimeException("FAIL: calendar payload was not cached");
}
echo "PASS: CinemaFeed caches calendar payload in database\n";

$cachedNews = $db->run('SELECT payload FROM cache WHERE cache_key LIKE "cinema:news%"')->fetch();
if (!$cachedNews) {
    throw new RuntimeException("FAIL: news payload was not cached");
}
echo "PASS: CinemaFeed caches news payload in database\n";

echo "\nAll CinemaFeed unit tests passed successfully!\n";
