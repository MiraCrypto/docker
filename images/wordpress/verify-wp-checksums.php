<?php
declare(strict_types=1);

/**
 * Verifies an extracted WordPress core directory against official MD5 checksums
 * published by api.wordpress.org. Aborts non-zero on any missing, modified, or
 * unexpected file outside wp-content/.
 */

if ($argc !== 3) {
    fwrite(STDERR, "Usage: verify-wp-checksums.php <version> <wp_dir>\n");
    exit(2);
}

$version = $argv[1];
$wpDir = rtrim($argv[2], '/');

if (!is_dir($wpDir)) {
    fwrite(STDERR, "WordPress directory does not exist: {$wpDir}\n");
    exit(2);
}

$url = sprintf(
    'https://api.wordpress.org/core/checksums/1.0/?version=%s&locale=en_US',
    rawurlencode($version)
);

$context = stream_context_create([
    'http' => [
        'timeout' => 30,
        'user_agent' => 'wordpress-image-builder/1.0',
    ],
]);

$raw = file_get_contents($url, false, $context);
if ($raw === false) {
    fwrite(STDERR, "Failed to fetch checksums from {$url}\n");
    exit(1);
}

$decoded = json_decode($raw, true);
if (!is_array($decoded) || !isset($decoded['checksums']) || !is_array($decoded['checksums'])) {
    fwrite(STDERR, "Invalid checksums JSON payload from {$url}\n");
    exit(1);
}

$expected = [];
foreach ($decoded['checksums'] as $relPath => $md5) {
    if (strpos($relPath, 'wp-content/') === 0) {
        continue;
    }
    $expected[$relPath] = (string) $md5;
}

if ($expected === []) {
    fwrite(STDERR, "Empty core checksum list for version {$version}\n");
    exit(1);
}

$actual = [];
$iterator = new RecursiveIteratorIterator(
    new RecursiveDirectoryIterator($wpDir, FilesystemIterator::SKIP_DOTS)
);

foreach ($iterator as $fileInfo) {
    /** @var SplFileInfo $fileInfo */
    if (!$fileInfo->isFile()) {
        continue;
    }
    $fullPath = $fileInfo->getPathname();
    $relPath = ltrim(substr($fullPath, strlen($wpDir)), '/');
    if (strpos($relPath, 'wp-content/') === 0) {
        continue;
    }
    $actual[$relPath] = md5_file($fullPath);
}

$errors = 0;

foreach ($expected as $relPath => $expectedMd5) {
    if (!isset($actual[$relPath])) {
        fwrite(STDERR, "MISSING core file: {$relPath}\n");
        $errors++;
        continue;
    }
    if ($actual[$relPath] !== $expectedMd5) {
        fwrite(STDERR, "CHECKSUM MISMATCH: {$relPath} (expected {$expectedMd5}, got {$actual[$relPath]})\n");
        $errors++;
    }
}

foreach ($actual as $relPath => $_) {
    if (!isset($expected[$relPath])) {
        fwrite(STDERR, "UNEXPECTED core file: {$relPath}\n");
        $errors++;
    }
}

if ($errors > 0) {
    fwrite(STDERR, "WordPress {$version} checksum verification FAILED with {$errors} error(s).\n");
    exit(1);
}

$verifiedCount = count($expected);
fwrite(STDOUT, "Verified {$verifiedCount} official WordPress {$version} core files successfully.\n");
