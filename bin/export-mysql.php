<?php
declare(strict_types=1);

require dirname(__DIR__) . '/app/bootstrap.php';
use Filmcase\Database;

if (PHP_SAPI !== 'cli') { exit(1); }

$db = new Database();
$outPath = dirname(__DIR__) . '/dist/filmcase-migrated.sql';
$outDir = dirname($outPath);
if (!is_dir($outDir)) { mkdir($outDir, 0755, true); }

$fp = fopen($outPath, 'w');
if (!$fp) { fwrite(STDERR, "Cannot write to $outPath\n"); exit(1); }

fwrite($fp, "-- Filmcase Complete Production MySQL Export\n");
fwrite($fp, "-- Generated at: " . gmdate(DATE_ATOM) . "\n");
fwrite($fp, "SET NAMES utf8mb4;\nSET FOREIGN_KEY_CHECKS = 0;\n\n");

$tables = ['settings', 'admins', 'titles', 'title_aliases', 'sources', 'media', 'jobs', 'sync_runs'];

foreach ($tables as $tbl) {
    echo "Exporting table $tbl...\n";
    fwrite($fp, "-- ----------------------------\n-- Table: $tbl\n-- ----------------------------\n");
    $stmt = $db->run("SELECT * FROM $tbl");
    $rowCount = 0;
    while ($row = $stmt->fetch(\PDO::FETCH_ASSOC)) {
        $keys = array_keys($row);
        $escaped = array_map(function($v) use ($db) {
            if ($v === null) return 'NULL';
            if (is_int($v) || is_float($v)) return (string)$v;
            return "'" . addslashes((string)$v) . "'";
        }, array_values($row));
        
        $sql = "INSERT INTO `$tbl` (`" . implode('`,`', $keys) . "`) VALUES (" . implode(',', $escaped) . ");\n";
        fwrite($fp, $sql);
        $rowCount++;
        if ($rowCount % 10000 === 0) {
            echo "  $tbl: $rowCount rows exported...\n";
        }
    }
    echo "  Finished $tbl with $rowCount rows.\n";
    fwrite($fp, "\n");
}

fwrite($fp, "SET FOREIGN_KEY_CHECKS = 1;\n");
fclose($fp);

$sizeMb = round(filesize($outPath) / (1024 * 1024), 2);
echo "Full MySQL dump generated at dist/filmcase-migrated.sql ($sizeMb MB)\n";
