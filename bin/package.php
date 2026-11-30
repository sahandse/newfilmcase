<?php
declare(strict_types=1);

$root = dirname(__DIR__);
$outDir = $root . '/dist';
if (!is_dir($outDir)) {
    mkdir($outDir, 0755, true);
}
$zipFile = $outDir . '/Filmcase-Release.zip';
if (file_exists($zipFile)) {
    unlink($zipFile);
}

$zip = new ZipArchive();
if ($zip->open($zipFile, ZipArchive::CREATE | ZipArchive::OVERWRITE) !== true) {
    fwrite(STDERR, "Cannot create zip archive: $zipFile\n");
    exit(1);
}

$baseFiles = [
    'README.md',
    'THIRD_PARTY_NOTICES.md',
    'config.example.php',
    'bin/console.php'
];

foreach ($baseFiles as $f) {
    $p = $root . '/' . $f;
    if (file_exists($p)) {
        $zip->addFile($p, 'filmcase/' . $f);
    }
}

$dirs = ['app', 'public'];
foreach ($dirs as $dir) {
    $iterator = new RecursiveIteratorIterator(
        new RecursiveDirectoryIterator($root . '/' . $dir, RecursiveDirectoryIterator::SKIP_DOTS),
        RecursiveIteratorIterator::LEAVES_ONLY
    );
    foreach ($iterator as $file) {
        if ($file->isFile()) {
            $path = $file->getRealPath();
            $rel = substr($path, strlen($root) + 1);
            $rel = str_replace('\\', '/', $rel);
            $zip->addFile($path, 'filmcase/' . $rel);
        }
    }
}

$zip->addFromString('filmcase/storage/.gitkeep', '');
$zip->close();

$size = round(filesize($zipFile) / (1024 * 1024), 2);
echo "Package created successfully: dist/Filmcase-Release.zip ($size MB)\n";
