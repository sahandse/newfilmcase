<?php
declare(strict_types=1);
require_once __DIR__ . '/_bootstrap.php';
header('Content-Type: application/xml; charset=utf-8');
header('Cache-Control: public, max-age=3600');

$db = new \Filmcase\Database();
$appUrl = rtrim((string)\Filmcase\config()['app_url'], '/');
$titles = $db->run('SELECT id, kind, updated_at FROM titles WHERE published=1 AND parent_id IS NULL ORDER BY id DESC')->fetchAll();

echo '<?xml version="1.0" encoding="UTF-8"?>' . "\n";
echo '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' . "\n";

$pages = [
    ['loc' => $appUrl . '/#home', 'priority' => '1.0', 'changefreq' => 'daily'],
    ['loc' => $appUrl . '/#movies', 'priority' => '0.9', 'changefreq' => 'daily'],
    ['loc' => $appUrl . '/#series', 'priority' => '0.9', 'changefreq' => 'daily'],
];

foreach ($pages as $p) {
    echo "  <url>\n";
    echo "    <loc>" . htmlspecialchars($p['loc'], ENT_XML1, 'UTF-8') . "</loc>\n";
    echo "    <changefreq>" . $p['changefreq'] . "</changefreq>\n";
    echo "    <priority>" . $p['priority'] . "</priority>\n";
    echo "  </url>\n";
}

foreach ($titles as $t) {
    $date = !empty($t['updated_at']) ? substr((string)$t['updated_at'], 0, 10) : gmdate('Y-m-d');
    echo "  <url>\n";
    echo "    <loc>" . htmlspecialchars($appUrl . '/?title=' . $t['id'] . '#title/' . $t['id'], ENT_XML1, 'UTF-8') . "</loc>\n";
    echo "    <lastmod>" . $date . "</lastmod>\n";
    echo "    <changefreq>weekly</changefreq>\n";
    echo "    <priority>0.8</priority>\n";
    echo "  </url>\n";
}

echo '</urlset>';
