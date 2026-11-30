<?php
require_once __DIR__ . '/../app/bootstrap.php';
use function Filmcase\secureUrl;

session_start();
$_SESSION['admin'] = 1;
$_SESSION['csrf'] = 'test-token-12345';

// 1. Test secureUrl with upload paths
$testUploadPath = 'uploads/covers/test_cover.webp';
if (secureUrl($testUploadPath) !== $testUploadPath) {
    throw new Exception("secureUrl failed for relative upload path");
}
if (secureUrl('/' . $testUploadPath) !== $testUploadPath) {
    throw new Exception("secureUrl failed for leading slash upload path");
}

echo "PASS: secureUrl handles local uploads correctly\n";
