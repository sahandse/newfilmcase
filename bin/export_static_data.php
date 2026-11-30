<?php
require_once __DIR__ . '/../app/bootstrap.php';

$db = new \Filmcase\Database();
$catalog = new \Filmcase\Catalog($db);
$browse = new \Filmcase\Browse($catalog);
$cf = new \Filmcase\CinemaFeed($db);

@mkdir(__DIR__ . '/../data', 0777, true);
@mkdir(__DIR__ . '/../public/data', 0777, true);

$home = [
    'latest' => $catalog->list('', '', 1, false, ['limit' => 12])['items'],
    'movies' => $catalog->list('movie', '', 1, false, ['limit' => 12])['items'],
    'series' => $catalog->list('series', '', 1, false, ['limit' => 12])['items'],
    'dubbed' => $catalog->list('', '', 1, false, ['language' => 'dubbed', 'sort' => 'updated', 'limit' => 12])['items'],
    'episodes' => $catalog->list('episode', '', 1, false, ['sort' => 'updated', 'limit' => 12])['items']
];
$facets = $browse->facets();
$cat = $catalog->list('', '', 1, false, ['limit' => 36]);
$box = $cf->boxOffice(false);
$cal = $cf->calendar(false);
$news = $cf->news('all', false);

// Title details cache for initial top items
$titles = [];
foreach (array_merge($home['latest'], $home['movies'], $home['series']) as $item) {
    if (!isset($titles[$item['id']])) {
        $detail = $catalog->detail($item['id']);
        if ($detail) {
            $titles[$item['id']] = $detail;
        }
    }
}

file_put_contents(__DIR__ . '/../data/home.json', json_encode($home, JSON_UNESCAPED_UNICODE));
file_put_contents(__DIR__ . '/../data/facets.json', json_encode($facets, JSON_UNESCAPED_UNICODE));
file_put_contents(__DIR__ . '/../data/catalog.json', json_encode($cat, JSON_UNESCAPED_UNICODE));
file_put_contents(__DIR__ . '/../data/boxoffice.json', json_encode($box, JSON_UNESCAPED_UNICODE));
file_put_contents(__DIR__ . '/../data/calendar.json', json_encode($cal, JSON_UNESCAPED_UNICODE));
file_put_contents(__DIR__ . '/../data/news.json', json_encode($news, JSON_UNESCAPED_UNICODE));
file_put_contents(__DIR__ . '/../data/titles.json', json_encode($titles, JSON_UNESCAPED_UNICODE));

foreach (['home', 'facets', 'catalog', 'boxoffice', 'calendar', 'news', 'titles'] as $k) {
    copy(__DIR__ . "/../data/$k.json", __DIR__ . "/../public/data/$k.json");
}

echo "EXPORT_SUCCESS\n";
